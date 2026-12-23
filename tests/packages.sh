#!/usr/bin/env bash
# Stubbed checks of the package lists' readers: nothing is installed or queried.
# - pkg_read (scripts/packages/read.sh) on scratch files: comments, blanks,
#   whitespace, macros, line numbers, swap pairs, and the lines it refuses.
# - system.sh's helpers (pkgs, pkg_names, install_list, swap_list), cut out of
#   the script, with dnf a stub that logs its arguments.
# - ci/packages.sh in a temp tree, with rpm and dnf stubs first in PATH that
#   know a fixed set of packages and groups.
# - ci/packages-report.sh on scratch result files, with a gh stub that lists
#   the open issues it is given and logs every write.
# Every file in scripts/packages/ is also read once, so a malformed line in
# the real lists fails here before CI.
# Run: tests/packages.sh   (exit 0 when every check passes)
set -uo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fails=0 checks=0 name=
ok() { checks=$((checks + 1)); if "$@"; then :; else fails=$((fails + 1)); echo "FAIL [$name]: $*"; fi; }
same() { [ "$1" = "$2" ] || { printf 'want: %q\ngot:  %q\n' "$2" "$1"; return 1; }; }

mkdir -p "$t/bin" "$t/tree/ci" "$t/tree/scripts/packages"
# rpm -E: %{fedora} and %fedora are 44; anything else passes through.
cat > "$t/bin/rpm" <<'STUB'
#!/usr/bin/env bash
[ "$1" = -E ] || exit 1
[ -z "${STUB_RPM_FAIL:-}" ] || exit 1
printf '%s\n' "$2" | sed -e 's/%{fedora}/44/g' -e 's/%fedora/44/g'
STUB
# dnf: knows the packages in $STUB_PKGS (repoquery by name), the provides in
# $STUB_PROVIDES (--whatprovides), and the groups in $STUB_GROUPS (group info
# prints "Id : <id>" for each). STUB_DNF_FAIL=makecache fails makecache;
# STUB_GROUP_STRICT exits 1 from group info when any id is unknown. Every
# call is logged to $STUB_LOG.
cat > "$t/bin/dnf" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$STUB_LOG"
args=(); for a; do case "$a" in -q|-y|--) ;; *) args+=("$a") ;; esac; done
set -- "${args[@]}"
case "$1" in
    makecache) [ "${STUB_DNF_FAIL:-}" != makecache ] ;;
    repoquery)
        shift 3   # repoquery --queryformat <format>
        if [ "$1" = --whatprovides ]; then
            for p in ${STUB_PROVIDES:-}; do [ "$p" = "$2" ] && echo "$p-provider"; done
        else
            for n; do for p in ${STUB_PKGS:-}; do [ "$p" = "$n" ] && echo "$n"; done; done
        fi
        exit 0 ;;
    group)
        shift 2; rc=0
        for id; do
            known=false; for g in ${STUB_GROUPS:-}; do [ "$g" = "$id" ] && known=true; done
            if $known; then printf 'Id                   : %s\nName                 : %s\n' "$id" "$id"; else rc=1; fi
        done
        [ -n "${STUB_GROUP_STRICT:-}" ] && exit "$rc"; exit 0 ;;
    *) exit 0 ;;
esac
STUB
chmod +x "$t/bin/"*
export PATH="$t/bin:$PATH" STUB_LOG="$t/log"

# shellcheck source=scripts/packages/read.sh
. "$repo/scripts/packages/read.sh"
d=$t/files; mkdir -p "$d"

name="pkg_read: comments, blanks and whitespace dropped, line numbers kept, macros expanded"
printf '# header\n\n  alpha  \nbeta # why\n\t\nf%%{fedora}-backgrounds-base\n' > "$d/list.txt"
ok same "$(pkg_read "$d/list.txt")" $'3\talpha\n4\tbeta\n6\tf44-backgrounds-base'

name="pkg_read: a swap file holds 'from to' pairs, spaces squeezed"
printf 'ffmpeg-free ffmpeg\n# none\n  a \t b  \n' > "$d/x-swaps.txt"
ok same "$(pkg_read "$d/x-swaps.txt")" $'1\tffmpeg-free ffmpeg\n3\ta b'

name="pkg_read: an empty or comment-only file has no entries"
printf '# nothing\n\n' > "$d/empty.txt"
ok same "$(pkg_read "$d/empty.txt")" ""

name="pkg_read refuses two names on a list line, naming file and line"
printf 'one\ntwo three\n' > "$d/bad.txt"
ok same "$(pkg_read "$d/bad.txt" 2>&1 >/dev/null; echo "rc=$?")" "$d/bad.txt:2: expected one name per line"$'\nrc=1'

name="pkg_read refuses one or three words on a swap line"
printf 'a b c\n' > "$d/three-swaps.txt"; printf 'a\n' > "$d/one-swaps.txt"
ok same "$(pkg_read "$d/three-swaps.txt" 2>&1)" "$d/three-swaps.txt:1: expected 'from to'"
ok same "$(pkg_read "$d/one-swaps.txt" 2>&1)" "$d/one-swaps.txt:1: expected 'from to'"

name="pkg_read fails on a missing file and on rpm -E failing"
ok same "$(pkg_read "$d/none.txt" 2>&1; echo "rc=$?")" "missing package list: $d/none.txt"$'\nrc=1'
ok same "$(STUB_RPM_FAIL=1 pkg_read "$d/list.txt" 2>&1; echo "rc=$?")" "$d/list.txt: rpm -E failed"$'\nrc=1'

name="every file in scripts/packages/ reads without error"
for f in "$repo"/scripts/packages/*.txt; do ok pkg_read "$f" > /dev/null; done

# system.sh's helpers: from dnf_install's definition to the line before the
# first step, run with its own $here pointing at the temp tree.
helpers=$t/helpers.sh
sed -n '/^dnf_install() /,/^step "Fedora/p' "$repo/scripts/system.sh" | sed '$d' > "$helpers"
grep -q '^swap_list() ' "$helpers" || { echo "FAIL: system.sh helpers not found"; exit 1; }
cp "$repo/scripts/packages/read.sh" "$t/tree/scripts/packages/"
pk=$t/tree/scripts/packages
printf 'a # c\n\nb\n' > "$pk/one.txt"
printf 'f%%{fedora}-x\n' > "$pk/two.txt"
printf 'old new\n\nold2 new2\n' > "$pk/s-swaps.txt"
printf '# none\n' > "$pk/empty.txt"
printf 'a b\n' > "$pk/bad.txt"
sysrun() { : > "$STUB_LOG"; here=$t/tree bash -c 'set -euo pipefail; . "$0"; "$@"' "$helpers" "$@"; }

name="system.sh install_list: one dnf install with every file's names, in order"
ok sysrun install_list one.txt empty.txt two.txt
ok same "$(cat "$STUB_LOG")" "-y install --skip-unavailable a b f44-x"

name="system.sh swap_list: one dnf swap per pair, a failed swap is not fatal"
ok sysrun swap_list s-swaps.txt
ok same "$(cat "$STUB_LOG")" $'-y swap old new --allowerasing\n-y swap old2 new2 --allowerasing'

name="system.sh pkg_names fills the array its caller names"
# shellcheck disable=SC2016  # expanded by the helpers' shell, not here
ok same "$(sysrun eval 'pkg_names got one.txt two.txt; printf "%s|" "${got[@]}"')" "a|b|f44-x|"

name="system.sh stops on a malformed or missing list before calling dnf"
ok same "$(sysrun install_list one.txt bad.txt 2>&1; echo "rc=$?")" "$pk/bad.txt:1: expected one name per line"$'\nrc=1'
ok same "$(cat "$STUB_LOG")" ""
ok same "$(sysrun install_list none.txt 2>&1; echo "rc=$?")" "missing package list: $pk/none.txt"$'\nrc=1'

# ci/packages.sh in the temp tree, without --setup-repos.
cp "$repo/ci/packages.sh" "$t/tree/ci/"
rm -f "$pk"/*.txt
fresh_lists() {
    rm -f "$pk"/*.txt
    printf 'wget\nripgrep\n' > "$pk/terminal.txt"
    printf 'development-tools\n' > "$pk/groups.txt"
    printf 'ffmpeg-free ffmpeg\n' > "$pk/multimedia-swaps.txt"
    printf 'f%%{fedora}-backgrounds-base\n' > "$pk/desktop.txt"
}
check() { : > "$STUB_LOG"; rm -f "$t/misses"; PACKAGES_MISSES=$t/misses "$t/tree/ci/packages.sh" "$@" > "$t/out" 2>&1; echo "$?" > "$t/rc"; }
export STUB_PKGS="ripgrep ffmpeg f44-backgrounds-base" STUB_PROVIDES="wget" STUB_GROUPS="development-tools"
ver=$(grep -qi rawhide /etc/os-release && echo rawhide || rpm -E %fedora)

name="ci/packages.sh: every entry resolves (wget through a provide) -> exit 0, empty misses file"
fresh_lists; check
ok same "$(cat "$t/rc")" 0
ok same "$(tail -n1 "$t/out")" "all 5 entries resolve on Fedora $ver"
ok same "$(cat "$t/misses")" ""
ok grep -qx -- '-q repoquery --queryformat %{name}\\n --whatprovides wget' "$STUB_LOG"

name="ci/packages.sh: misses listed in file order with file:line, written to PACKAGES_MISSES -> exit 1"
fresh_lists; printf 'wget\n\nripgrepp\n' > "$pk/terminal.txt"; printf 'mesa x-freeworld\n' > "$pk/gpu-swaps.txt"
printf 'development-tools\nno-such-group\n' > "$pk/groups.txt"
check
ok same "$(cat "$t/rc")" 1
ok same "$(grep 'does not resolve' "$t/out")" "scripts/packages/gpu-swaps.txt:1: x-freeworld does not resolve on Fedora $ver
scripts/packages/groups.txt:2: no-such-group does not resolve on Fedora $ver
scripts/packages/terminal.txt:3: ripgrepp does not resolve on Fedora $ver"
ok same "$(cat "$t/misses")" $'gpu-swaps.txt:1\tx-freeworld\ngroups.txt:2\tno-such-group\nterminal.txt:3\tripgrepp'
ok same "$(tail -n1 "$t/out")" "3 of 7 entries do not resolve on Fedora $ver"

name="ci/packages.sh: GITHUB_ACTIONS=true adds an ::error annotation per miss"
GITHUB_ACTIONS=true check
ok grep -qx "::error file=scripts/packages/terminal.txt,line=3::ripgrepp does not resolve on Fedora $ver" "$t/out"

name="ci/packages.sh: a group info that exits 1 on an unknown id still names only that id"
STUB_GROUP_STRICT=1 check
ok same "$(cat "$t/rc")" 1
ok same "$(cat "$t/misses")" $'gpu-swaps.txt:1\tx-freeworld\ngroups.txt:2\tno-such-group\nterminal.txt:3\tripgrepp'

name="ci/packages.sh: a malformed line exits 2 and writes no misses file"
fresh_lists; printf 'a b\n' > "$pk/look.txt"; check
ok same "$(cat "$t/rc")" 2
ok grep -qF "scripts/packages/look.txt:1: expected one name per line" "$t/out"
ok test ! -e "$t/misses"

name="ci/packages.sh: metadata that does not load exits 2, no misses file, no name checked"
fresh_lists; STUB_DNF_FAIL=makecache check
ok same "$(cat "$t/rc")" 2
ok test ! -e "$t/misses"
ok same "$(grep -c repoquery "$STUB_LOG")" 0

name="ci/packages.sh: an unknown argument exits 2"
check --bogus
ok same "$(cat "$t/rc")" 2

# ci/packages-report.sh with a gh stub: `gh issue list` prints $STUB_GH_ISSUES
# (JSON); every other gh call is a write, logged one argument per line with an
# "@end" line after each call, to $STUB_LOG.
cat > "$t/bin/gh" <<'STUB'
#!/usr/bin/env bash
if [ "$1 $2" = "issue list" ]; then printf '%s\n' "${STUB_GH_ISSUES:-[]}"; exit 0; fi
{ printf '%s\n' "$@"; echo @end; } >> "$STUB_LOG"
STUB
chmod +x "$t/bin/gh"
cp "$repo/ci/packages-report.sh" "$t/tree/ci/"
res=$t/results
result() {   # result <version> <line>...: write that version's result file
    local v=$1; shift
    mkdir -p "$res/result-$v"; printf '%s\n' "$@" > "$res/result-$v/packages-result.txt"
}
report() { : > "$STUB_LOG"; RUN_URL=https://run/1 "$t/tree/ci/packages-report.sh" "$@" "$res" > "$t/out" 2>&1; echo "$?" > "$t/rc"; }
title44="ci: packages no longer resolve on Fedora 44"
titleraw="ci: packages no longer resolve on Fedora rawhide"

name="ci/packages-report.sh: misses and no open issue -> one issue per version, title, labels, priority by version"
rm -rf "$res"
result 44 misses $'gpu-nvidia.txt:4\tnvidia-vaapi-driver' $'gpu-amd-swaps.txt:2\tmesa-vdpau-drivers-freeworld'
result rawhide misses $'terminal.txt:3\tripgrepp'
STUB_GH_ISSUES='[{"number":7,"title":"something else"}]' report
ok same "$(cat "$t/rc")" 0
ok same "$(grep -c '^create$' "$STUB_LOG")" 2
# The two create calls, split at their "@end" lines.
awk -v n=1 '/^@end$/ {c++; next} c+1 == n' "$STUB_LOG" > "$t/c44"
awk -v n=2 '/^@end$/ {c++; next} c+1 == n' "$STUB_LOG" > "$t/craw"
ok same "$(sed -n '1,2p' "$t/c44" | paste -sd' ')" "issue create"
ok grep -qxF -- "$title44" "$t/c44"
ok same "$(grep -A1 -x -- --label "$t/c44" | grep -v -x -e --label -e -- | paste -sd' ')" "bug area:repo-ci priority:high"
ok grep -qxF -- "$titleraw" "$t/craw"
ok same "$(grep -A1 -x -- --label "$t/craw" | grep -v -x -e --label -e -- | paste -sd' ')" "bug area:repo-ci priority:medium"
ok grep -qxF 'Run: https://run/1' "$t/c44"
ok grep -qxF -- '- `scripts/packages/gpu-nvidia.txt:4` `nvidia-vaapi-driver`' "$t/c44"
ok grep -qxF -- '- `scripts/packages/gpu-amd-swaps.txt:2` `mesa-vdpau-drivers-freeworld`' "$t/c44"
ok grep -qxF -- '**Files:** `scripts/packages/gpu-amd-swaps.txt`, `scripts/packages/gpu-nvidia.txt`' "$t/c44"
ok grep -qxF -- '- `scripts/packages/terminal.txt:3` `ripgrepp`' "$t/craw"

name="ci/packages-report.sh: misses and an open issue -> a comment with the new evidence, no new issue"
rm -rf "$res"; result 44 misses $'terminal.txt:3\tripgrepp'
STUB_GH_ISSUES="[{\"number\":12,\"title\":\"$title44\"}]" report
ok same "$(cat "$t/rc")" 0
ok same "$(cat "$STUB_LOG")" "issue
comment
12
--body
**Evidence**
Run: https://run/1
- \`scripts/packages/terminal.txt:3\` \`ripgrepp\`
@end"

name="ci/packages-report.sh: pass and an open issue -> comment naming the run, then close"
rm -rf "$res"; result 44 pass
STUB_GH_ISSUES="[{\"number\":12,\"title\":\"$title44\"}]" report
ok same "$(cat "$t/rc")" 0
ok same "$(cat "$STUB_LOG")" "issue
comment
12
--body
Weekly run https://run/1 resolves every package on Fedora 44.
@end
issue
close
12
@end"

name="ci/packages-report.sh: pass and no open issue -> no gh write"
STUB_GH_ISSUES='[]' report
ok same "$(cat "$t/rc")" 0
ok same "$(cat "$STUB_LOG")" ""

name="ci/packages-report.sh: error, or no artifact at all -> no gh write"
rm -rf "$res"; result 44 error
STUB_GH_ISSUES="[{\"number\":12,\"title\":\"$title44\"}]" report
ok same "$(cat "$t/rc")" 0
ok same "$(cat "$STUB_LOG")" ""
ok grep -qxF "Fedora 44: error, nothing to report" "$t/out"
ok grep -qxF "Fedora rawhide: no result, nothing to report" "$t/out"
rm -rf "$res"; mkdir -p "$res"
STUB_GH_ISSUES="[{\"number\":12,\"title\":\"$title44\"}]" report
ok same "$(cat "$t/rc")" 0
ok same "$(cat "$STUB_LOG")" ""

name="ci/packages-report.sh --dry-run prints the writes instead of running them"
rm -rf "$res"; result 44 pass
STUB_GH_ISSUES="[{\"number\":12,\"title\":\"$title44\"}]" report --dry-run
ok same "$(cat "$STUB_LOG")" ""
ok grep -qxF "dry run: gh issue close 12" "$t/out"

echo "$checks checks, $fails failed"
[ "$fails" -eq 0 ]
