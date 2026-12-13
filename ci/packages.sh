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

# Read every file: one entry per non-blank line once '#' comments are cut,
# RPM macros expanded as system.sh expands them (rpm -E).
# One entry per index: its name, its kind (pkg or group), and "<file>:<line>".
names=() kinds=() wheres=()
nfiles=0
for path in "$pkgdir"/*.txt; do
    [ -f "$path" ] || continue
    nfiles=$((nfiles + 1))
    file=${path##*/}
    n=0
    while IFS= read -r line || [ -n "$line" ]; do
        n=$((n + 1))
        line=${line%%#*}
        read -r -a words <<<"$line"
        [ ${#words[@]} -eq 0 ] && continue
        case "$file" in
            *-swaps.txt)
                [ ${#words[@]} -eq 2 ] || die "$pkgdir/$file:$n: expected 'from to'"
                name=${words[1]} ;;
            *)
                [ ${#words[@]} -eq 1 ] || die "$pkgdir/$file:$n: expected one name per line"
                name=${words[0]} ;;
        esac
        if [[ $name == *%* ]]; then
            name=$(rpm -E "$name") || die "$pkgdir/$file:$n: rpm -E failed"
        fi
        kind=pkg; [ "$file" = groups.txt ] && kind=group
        names+=("$name"); kinds+=("$kind"); wheres+=("$file:$n")
    done < "$path" || die "reading $path failed"
done
[ "$nfiles" -gt 0 ] || die "no $pkgdir/*.txt files"

pkg_names=() group_ids=()
for i in "${!names[@]}"; do
    if [ "${kinds[$i]}" = group ]; then group_ids+=("${names[$i]}"); else pkg_names+=("${names[$i]}"); fi
done

# found[<name>] (packages) or found[group:<id>] is set for every entry that resolves.
declare -A found=()

# Packages, first in one batch by exact name (a package always provides its
# own name), then one --whatprovides query for each name left (wget,
# zlib-devel: names only some other package provides).
if [ ${#pkg_names[@]} -gt 0 ]; then
    out=$(dnf -q repoquery --queryformat '%{name}\n' -- "${pkg_names[@]}") ||
        die "dnf repoquery failed"
    while IFS= read -r name; do [ -n "$name" ] && found[$name]=1; done <<<"$out"
    for name in "${pkg_names[@]}"; do
        [ -n "${found[$name]:-}" ] && continue
        out=$(dnf -q repoquery --queryformat '%{name}\n' --whatprovides "$name") ||
            die "dnf repoquery --whatprovides $name failed"
        [ -n "$out" ] && found[$name]=1
    done
fi

# Groups, in one batch: dnf prints an "Id : <id>" line for each group it finds.
if [ ${#group_ids[@]} -gt 0 ]; then
    out=$(dnf -q group info -- "${group_ids[@]}") || die "dnf group info failed"
    while read -r key _ id _; do
        [ "$key" = Id ] && [ -n "$id" ] && found["group:$id"]=1
    done <<<"$out"
fi

misses=()
report() {   # report <file:line> <name>
    local msg="$2 does not resolve on Fedora $version"
    echo "$pkgdir/$1: $msg"
    [ "${GITHUB_ACTIONS:-}" = true ] && echo "::error file=$pkgdir/${1%%:*},line=${1##*:}::$msg"
    misses+=("$1"$'\t'"$2")
}
for i in "${!names[@]}"; do
    key=${names[$i]}; [ "${kinds[$i]}" = group ] && key=group:$key
    [ -n "${found[$key]:-}" ] || report "${wheres[$i]}" "${names[$i]}"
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
