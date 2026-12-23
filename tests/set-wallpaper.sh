#!/usr/bin/env bash
# Stubbed check of dotfiles/local-bin/set-wallpaper: nothing touches the real
# wallpaper. HOME is a temp tree whose .local/bin holds stubs for waypaper,
# awww and notify-send (the script puts ~/.local/bin first on PATH).
# Run: tests/set-wallpaper.sh   (exit 0 when every check passes)
set -uo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
script=$repo/dotfiles/local-bin/set-wallpaper
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fails=0 checks=0

bin=$t/home/.local/bin
mkdir -p "$bin" "$t/pics"
# awww: one file per output under $STUB_OUT holds the path it displays.
# query exits 1 (no socket) when STUB_DAEMON is unset or $STUB_OUT.down
# exists; img sets every output to the file's canonical path, or only the
# first when STUB_APPLY=first.
cat > "$bin/awww" <<'STUB'
#!/usr/bin/env bash
shopt -s nullglob
echo "awww $*" >> "$STUB_LOG"
[ -n "${STUB_DAEMON:-}" ] && [ ! -e "$STUB_OUT.down" ] || { echo "Socket file not found" >&2; exit 1; }
case "$1" in
    query)
        for o in "$STUB_OUT"/*; do
            printf ': %s: 1920x1080, scale: 1, currently displaying: image: %s\n' "${o##*/}" "$(< "$o")"
        done ;;
    img)
        p=$(realpath -- "$2")
        for o in "$STUB_OUT"/*; do
            echo "$p" > "$o"
            [ "${STUB_APPLY:-}" != first ] || break
        done ;;
esac
STUB
# waypaper: logs its call; asks the awww stub to apply the image unless
# STUB_APPLY=none (awww rejected it); STUB_APPLY=kill stops the daemon and
# STUB_APPLY=empty leaves it with no outputs. Always exits 0, as Waypaper 2.9 does.
cat > "$bin/waypaper" <<'STUB'
#!/usr/bin/env bash
echo "waypaper $*" >> "$STUB_LOG"
case "${STUB_APPLY:-}" in
    none) ;;
    kill) touch "$STUB_OUT.down" ;;
    empty) rm -f "$STUB_OUT"/* ;;
    *) awww img "$2" 2>/dev/null ;;
esac
exit 0
STUB
cat > "$bin/notify-send" <<'STUB'
#!/usr/bin/env bash
u=normal
while [ $# -gt 0 ]; do
    case "$1" in
        -u) u=$2; shift 2 ;;
        -a|-i) shift 2 ;;
        *) break ;;
    esac
done
echo "notify $u|$1|${2:-}" >> "$STUB_LOG"
STUB
chmod +x "$bin/"*
touch "$t/pics/new.png" "$t/pics/old.png"
ln -s new.png "$t/pics/link.png"
new=$(realpath "$t/pics/new.png")

export HOME="$t/home" STUB_LOG="$t/log" STUB_OUT="$t/out"
# fresh: two outputs showing old.png, daemon up, no stub log
fresh() {
    rm -rf "$t/out" "$t/out.down" "$t/log"; mkdir -p "$t/out"
    for o in DP-1 HDMI-A-1; do realpath "$t/pics/old.png" > "$t/out/$o"; done
    export STUB_DAEMON=1; unset STUB_APPLY
}
# run [args...]: runs the script from $run_dir (default: here), sets rc
run() { (cd "${run_dir:-.}" && sh "$script" "$@") >/dev/null 2>&1; rc=$?; }
check() { # check <label> <condition...>
    local label=$1; shift; checks=$((checks + 1))
    if "$@"; then :; else echo "FAIL: $label"; fails=$((fails + 1)); fi
}
logged() { grep -qF -- "$1" "$t/log" 2>/dev/null; }
not_logged() { ! logged "$1"; }

# applied: every output shows the image, normal notification, exit 0
fresh; run "$t/pics/new.png"
check "applied: exit 0" [ "$rc" = 0 ]
check "applied: waypaper called" logged "waypaper --wallpaper $t/pics/new.png"
check "applied: normal notification" logged "notify normal|Wallpaper alterado|new.png"
check "applied: no critical notification" not_logged "notify critical|"

# daemon down: critical, exit 1, waypaper not called
fresh; unset STUB_DAEMON; run "$t/pics/new.png"
check "daemon down: exit 1" [ "$rc" = 1 ]
check "daemon down: waypaper not called" not_logged "waypaper"
check "daemon down: critical notification" logged "notify critical|Wallpaper não alterado|"
check "daemon down: no normal notification" not_logged "notify normal|"

# image not applied: awww kept the old image, critical, exit 1
fresh; export STUB_APPLY=none; run "$t/pics/new.png"
check "not applied: exit 1" [ "$rc" = 1 ]
check "not applied: waypaper called" logged "waypaper --wallpaper"
check "not applied: critical notification" logged "notify critical|Wallpaper não alterado|"
check "not applied: no normal notification" not_logged "notify normal|"

# applied on one output only: still a failure
fresh; export STUB_APPLY=first; run "$t/pics/new.png"
check "one output: exit 1" [ "$rc" = 1 ]
check "one output: critical notification" logged "notify critical|Wallpaper não alterado|"

# daemon stops while Waypaper runs: query fails afterwards, critical, exit 1
fresh; export STUB_APPLY=kill; run "$t/pics/new.png"
check "daemon stopped: exit 1" [ "$rc" = 1 ]
check "daemon stopped: waypaper called" logged "waypaper --wallpaper"
check "daemon stopped: critical notification" logged "notify critical|Wallpaper não alterado|awww-daemon parou"
check "daemon stopped: no normal notification" not_logged "notify normal|"

# query lists no output after Waypaper: critical, exit 1
fresh; export STUB_APPLY=empty; run "$t/pics/new.png"
check "no outputs: exit 1" [ "$rc" = 1 ]
check "no outputs: critical notification" logged "notify critical|Wallpaper não alterado|awww não listou"
check "no outputs: no normal notification" not_logged "notify normal|"

# symlinked and relative paths: compared by canonical path, applied
fresh; run "$t/pics/link.png"
check "symlink: exit 0" [ "$rc" = 0 ]
check "symlink: outputs show the target" grep -qxF "$new" "$t/out/DP-1"
check "symlink: normal notification" logged "notify normal|Wallpaper alterado|link.png"
fresh; run_dir="$t/pics/.." run ./pics/../pics/new.png
check "relative: exit 0" [ "$rc" = 0 ]
check "relative: normal notification" logged "notify normal|Wallpaper alterado|new.png"

# markup in the file name: bodies are escaped, waypaper gets the raw path
odd="$t/pics/a & b <c>.png"; touch "$odd"
fresh; run "$odd"
check "markup: exit 0" [ "$rc" = 0 ]
check "markup: waypaper gets the raw path" logged "waypaper --wallpaper $odd"
check "markup: escaped name in normal notification" logged "notify normal|Wallpaper alterado|a &amp; b &lt;c&gt;.png"
fresh; export STUB_APPLY=none; run "$odd"
check "markup not applied: exit 1" [ "$rc" = 1 ]
check "markup not applied: escaped name in critical notification" logged "notify critical|Wallpaper não alterado|awww não mostra a &amp; b &lt;c&gt;.png"
check "markup not applied: no raw name in notification" not_logged "|awww não mostra a & b"

# missing file: exit 1, nothing called
fresh; run "$t/pics/missing.png"
check "missing: exit 1" [ "$rc" = 1 ]
check "missing: waypaper not called" not_logged "waypaper"
check "missing: no notification" not_logged "notify"

echo "$((checks - fails))/$checks checks passed"
[ "$fails" = 0 ]
