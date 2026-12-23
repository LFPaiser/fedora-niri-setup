#!/usr/bin/env bash
# Check that every entry in scripts/packages/ resolves on the Fedora this runs
# on, with the repos scripts/system.sh enables. system.sh installs with
# --skip-unavailable, so a renamed or dropped package would otherwise be
# skipped without a word.
#
#   ci/packages.sh [--setup-repos]
#
#   --setup-repos   enable system.sh's repos first (RPM Fusion free and nonfree,
#                   the scottames/ghostty COPR, VS Code); needs root. Without it
#                   the repos already configured are used.
#
# Local run: podman run --rm -v "$PWD":/src:Z -w /src fedora:44 ci/packages.sh --setup-repos
#
# A package name resolves when `dnf repoquery --whatprovides` finds it, a
# groups.txt id when `dnf group info` does, and a *-swaps.txt "from to" line
# when its "to" name resolves. Each miss prints as
#   scripts/packages/<file>:<line>: <name> does not resolve on Fedora <version>
# plus a ::error annotation when GITHUB_ACTIONS=true. With PACKAGES_MISSES set,
# the misses are also written there, one "<file>:<line>\t<name>" per line.
#
# Exit: 0 every entry resolves, 1 misses, 2 repo setup, metadata or read error.
set -uo pipefail   # no -e: every step that can fail is guarded with || exit 2

die() { echo "ci/packages.sh: $*" >&2; exit 2; }

setup=false
for arg in "$@"; do
    case "$arg" in
        --setup-repos) setup=true ;;
        *) die "unknown argument: $arg (usage: ci/packages.sh [--setup-repos])" ;;
    esac
done

cd "$(dirname "$0")/.." || die "cannot cd to the repository root"
pkgdir=scripts/packages
[ -d "$pkgdir" ] || die "$pkgdir not found"
# shellcheck source=scripts/packages/read.sh
. "$pkgdir/read.sh" || die "cannot read $pkgdir/read.sh"

fedora=$(rpm -E %fedora) || die "rpm -E %fedora failed"
if grep -qi rawhide /etc/os-release; then version=rawhide; else version=$fedora; fi

if $setup; then
    [ "$(id -u)" -eq 0 ] || die "--setup-repos needs root"
    rel=$fedora; [ "$version" = rawhide ] && rel=rawhide
    dnf -y install dnf5-plugins || die "installing dnf5-plugins failed"
    if ! rpm -q rpmfusion-free-release >/dev/null; then
        dnf -y install \
            "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$rel.noarch.rpm" \
            "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$rel.noarch.rpm" ||
            die "installing the RPM Fusion release packages failed"
    fi
    dnf -y copr enable scottames/ghostty || die "enabling the scottames/ghostty COPR failed"
    if [ ! -f /etc/yum.repos.d/vscode.repo ]; then
        rpm --import https://packages.microsoft.com/keys/microsoft.asc || die "importing the VS Code key failed"
        cat > /etc/yum.repos.d/vscode.repo <<'EOF' || die "writing vscode.repo failed"
[code]
name=Visual Studio Code
baseurl=https://packages.microsoft.com/yumrepos/vscode
enabled=1
autorefresh=1
type=rpm-md
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
EOF
    fi
fi
dnf -q makecache || die "loading repo metadata failed"

# Read every file with pkg_read, the reader system.sh uses: one entry per
# non-blank line once '#' comments are cut, RPM macros expanded.
# Each entry is a name and its "<file>:<line>", at the same index of names
# and wheres; its name also goes to group_ids (groups.txt) or pkg_names
# (every other file), for the batch queries below.
names=() wheres=() pkg_names=() group_ids=()
nfiles=0
for path in "$pkgdir"/*.txt; do
    [ -f "$path" ] || continue
    nfiles=$((nfiles + 1))
    file=${path##*/}
    groups=false; [ "$file" = groups.txt ] && groups=true
    out=$(pkg_read "$path") || die "reading $path failed"
    while IFS=$'\t' read -r n entry; do
        [ -n "$n" ] || continue
        name=${entry##* }   # a swap line's "to" name; any other line is one name
        names+=("$name"); wheres+=("$file:$n")
        if $groups; then group_ids+=("$name"); else pkg_names+=("$name"); fi
    done <<<"$out"
done
[ "$nfiles" -gt 0 ] || die "no $pkgdir/*.txt files"

# pkg_found[<name>] and group_found[<id>] are set for each name that resolves.
declare -A pkg_found=() group_found=()

# Packages, first in one batch by exact name (a package always provides its
# own name), then one --whatprovides query for each name left (wget,
# zlib-devel: names only some other package provides).
if [ ${#pkg_names[@]} -gt 0 ]; then
    out=$(dnf -q repoquery --queryformat '%{name}\n' -- "${pkg_names[@]}") ||
        die "dnf repoquery failed"
    while IFS= read -r name; do [ -n "$name" ] && pkg_found[$name]=1; done <<<"$out"
    for name in "${pkg_names[@]}"; do
        [ -n "${pkg_found[$name]:-}" ] && continue
        out=$(dnf -q repoquery --queryformat '%{name}\n' --whatprovides "$name") ||
            die "dnf repoquery --whatprovides $name failed"
        [ -n "$out" ] && pkg_found[$name]=1
    done
fi

# Groups, in one batch: dnf prints an "Id : <id>" line for each group it finds.
# dnf5 on Fedora 44 exits 0 when an id is unknown and prints nothing for it.
# Should a dnf exit non-zero instead, the batch's status says nothing about
# which id failed, so each id not found yet is asked on its own; a failure
# there is that id's miss (metadata already loaded above).
group_ids_found() {   # group_ids_found <id>...: mark each id dnf group info prints
    local out key id
    out=$(dnf -q group info -- "$@") || return 1
    while read -r key _ id _; do
        [ "$key" = Id ] && [ -n "$id" ] && group_found[$id]=1
    done <<<"$out"
    return 0
}
if [ ${#group_ids[@]} -gt 0 ] && ! group_ids_found "${group_ids[@]}"; then
    for id in "${group_ids[@]}"; do
        [ -n "${group_found[$id]:-}" ] || group_ids_found "$id" || true
    done
fi

misses=()
report() {   # report <file:line> <name>
    local msg="$2 does not resolve on Fedora $version"
    echo "$pkgdir/$1: $msg"
    [ "${GITHUB_ACTIONS:-}" = true ] && echo "::error file=$pkgdir/${1%%:*},line=${1##*:}::$msg"
    misses+=("$1"$'\t'"$2")
}
for i in "${!names[@]}"; do
    name=${names[$i]} where=${wheres[$i]}
    if [ "${where%%:*}" = groups.txt ]; then found=${group_found[$name]:-}; else found=${pkg_found[$name]:-}; fi
    [ -n "$found" ] || report "$where" "$name"
done

if [ -n "${PACKAGES_MISSES:-}" ]; then
    { [ ${#misses[@]} -eq 0 ] || printf '%s\n' "${misses[@]}"; } > "$PACKAGES_MISSES" ||
        die "writing $PACKAGES_MISSES failed"
fi

total=${#names[@]}
if [ ${#misses[@]} -gt 0 ]; then
    echo "${#misses[@]} of $total entries do not resolve on Fedora $version"
    exit 1
fi
echo "all $total entries resolve on Fedora $version"
