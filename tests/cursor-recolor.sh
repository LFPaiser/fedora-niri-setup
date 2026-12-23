#!/usr/bin/env bash
# Stubbed check of scripts/cursor-recolor.py's atomic build: offline, no root.
# A tiny source theme (one valid Xcursor file, a symlink alias, index.theme and
# cursor.theme) is built in a temp dir; the script runs with python3 -I against
# targets in the same temp dir.
# Run: tests/cursor-recolor.sh   (exit 0 when every check passes)
set -uo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
script=$repo/scripts/cursor-recolor.py
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fails=0 checks=0 name=""

ok() { checks=$((checks + 1)); if "$@"; then :; else fails=$((fails + 1)); echo "FAIL [$name]: $*"; fi; }
recolor() { python3 -I "$script" "$@" > "$t/out" 2>&1; }
refused() { ! recolor "$@"; }
differs() { ! cmp -s "$1" "$2"; }
lacks() { ! grep -q "$1" "$2"; }
# file list (path, type, link target, mode) plus every file's sha256
snapshot() {
    (cd "$1" && find . -printf '%P %y %l %m\n' | sort &&
        find . -type f -print0 | sort -z | xargs -0 -r sha256sum)
}
no_leftovers() { [ ! -e "$1.tmp" ] && [ ! -L "$1.tmp" ] && [ ! -e "$1.old" ] && [ ! -L "$1.old" ]; }
# the stamp line is a contract with cursor-recolor.py's STAMP (openspec/changes/cursor-recolor-atomic/design.md)
stamp() { grep -qxF "# cursor-recolor: $2" "$1/index.theme"; }

# make_theme DIR [truncated]: a 2x2 Xcursor 'default' with one saturated pixel; with
# 'truncated', its table of contents points past the end of the file
make_theme() {
    mkdir -p "$1/cursors"
    python3 -I -c '
import struct, sys
path, trunc = sys.argv[1], sys.argv[2] == "truncated"
px = bytes([0, 0, 255, 255]) + bytes([255, 255, 255, 255]) * 3   # B G R A
image = struct.pack("<9I", 36, 0xfffd0002, 24, 1, 2, 2, 0, 0, 0) + px
head = b"Xcur" + struct.pack("<3I", 16, 0x10000, 1) + struct.pack("<3I", 0xfffd0002, 24, 28)
open(path, "wb").write(head if trunc else head + image)
' "$1/cursors/default" "${2:-}"
    ln -s default "$1/cursors/left_ptr"
    printf '[Icon Theme]\nName=Src\n' > "$1/index.theme"
    printf '[Icon Theme]\nInherits=Src\n' > "$1/cursor.theme"
}
make_theme "$t/src"
make_theme "$t/bad" truncated

name="first build: recoloured, aliases, stamp, no cursor.theme, no leftovers"
d=$t/icons/Theme
ok recolor "$t/src" "$d" Theme D08A30 a560c0
ok [ -L "$d/cursors/left_ptr" ]
ok [ "$(readlink "$d/cursors/top_left_arrow")" = default ]
ok test -f "$d/cursors/default"
ok differs "$t/src/cursors/default" "$d/cursors/default"
ok stamp "$d" "d08a30 a560c0"
ok grep -qx "Inherits=Adwaita" "$d/index.theme"
ok test ! -e "$d/cursor.theme"
ok no_leftovers "$d"

name="rebuild over a complete theme: new colours stamped, no leftovers"
ok recolor "$t/src" "$d" Theme 30a0d0
ok stamp "$d" "30a0d0"
ok lacks d08a30 "$d/index.theme"
ok no_leftovers "$d"

name="truncated Xcursor in SRC: non-zero, DST byte identical, no leftovers"
snapshot "$d" > "$t/before"
ok refused "$t/bad" "$d" Theme d08a30
snapshot "$d" > "$t/after"
ok cmp -s "$t/before" "$t/after"
ok no_leftovers "$d"

name="leftover DST.tmp and DST.old from a killed run: cleaned"
mkdir -p "$d.tmp/cursors" "$d.old/junk"
touch "$d.tmp/cursors/half"
ok recolor "$t/src" "$d" Theme d08a30 a560c0
ok no_leftovers "$d"
ok stamp "$d" "d08a30 a560c0"

name="leftover DST.old that cannot be removed, DST missing: non-zero, no DST created"
# a read-only subdirectory makes the cleanup of DST.old fail half-way; root ignores
# the mode, so the case needs a normal user
if [ "$(id -u)" -ne 0 ]; then
    o=$t/icons/Orphan
    mkdir -p "$o.old/cursors" "$o.old/locked"
    touch "$o.old/cursors/half" "$o.old/locked/file"
    chmod 555 "$o.old/locked"
    ok refused "$t/src" "$o" Orphan d08a30
    ok test ! -e "$o"
    ok test ! -L "$o"
    chmod -R u+w "$o.old" "$o" 2> /dev/null   # so the EXIT trap can remove them
else
    echo "skip [$name]: running as root"
fi

name="DST without cursors/: refused, untouched"
n=$t/icons/NotTheme
mkdir -p "$n/sub" && echo keep > "$n/index.theme" && echo keep > "$n/sub/file"
snapshot "$n" > "$t/before"
ok refused "$t/src" "$n" NotTheme d08a30
snapshot "$n" > "$t/after"
ok cmp -s "$t/before" "$t/after"
ok no_leftovers "$n"

name="DST with cursors/ but no index.theme: refused, untouched"
n=$t/icons/NoIndex
mkdir -p "$n/cursors" && echo keep > "$n/cursors/file"
snapshot "$n" > "$t/before"
ok refused "$t/src" "$n" NoIndex d08a30
snapshot "$n" > "$t/after"
ok cmp -s "$t/before" "$t/after"
ok no_leftovers "$n"

name="DST a plain file: refused, untouched"
f=$t/icons/File
echo keep > "$f"
cp "$f" "$t/file-before"
ok refused "$t/src" "$f" File d08a30
ok test -f "$f"
ok cmp -s "$t/file-before" "$f"
ok no_leftovers "$f"

name="DST a symlink to a theme: refused, link and target untouched"
l=$t/icons/Link
ln -s "$d" "$l"
snapshot "$d" > "$t/before"
ok refused "$t/src" "$l" Link d08a30
ok [ "$(readlink "$l")" = "$d" ]
snapshot "$d" > "$t/after"
ok cmp -s "$t/before" "$t/after"
ok no_leftovers "$l"

name="bad colour: refused, nothing created"
for c in zzzzzz +1+2+3 '#d08a30' d08a3; do
    ok refused "$t/src" "$t/icons/New" New d08a30 "$c"
done
ok test ! -e "$t/icons/New"
ok no_leftovers "$t/icons/New"

name="SRC without cursors/: refused, nothing created"
mkdir -p "$t/empty"
ok refused "$t/empty" "$t/icons/New" New d08a30
ok test ! -e "$t/icons/New"

name="script passes shellcheck -S error"
if command -v shellcheck > /dev/null; then
    ok shellcheck -S error "$0"
else
    echo "skip [$name]: shellcheck not installed"
fi

echo "$((checks - fails))/$checks checks passed"
[ "$fails" -eq 0 ]
