# Tasks: cursor-recolor-atomic

## 1. cursor-recolor.py
- [x] 1.1 Validate arguments before any filesystem change: each colour `[0-9a-fA-F]{6}`, `SRC/cursors` a directory; else exit non-zero with a one-line message
- [x] 1.2 Normalise DST; if it exists it must be a real directory (not a symlink) with `cursors/` and `index.theme`, else exit non-zero naming DST and remove nothing
- [x] 1.3 Remove leftover `DST.tmp`/`DST.old`; build everything (copytree, recolour, aliases, `index.theme`, drop `cursor.theme`) in `DST.tmp`
- [x] 1.4 `index.theme` gets the stamp line `# cursor-recolor: <c1> [<c2>]` (lowercase)
- [x] 1.5 Swap: DST → `DST.old` (if DST exists), `DST.tmp` → DST, remove `DST.old`; the leftover cleanup of 1.3 runs before the `try`; the build of 1.3–1.4 and this swap run inside `try`/`except BaseException` that removes `DST.tmp`, restores `DST.old` to DST only when this run moved DST aside and DST is missing, and re-raises
- [x] 1.6 No `rmtree` on DST itself; docstring mentions the atomic build and the stamp

## 2. system.sh
- [x] 2.1 Name the colours and the directory once (`cursor_colours`, `cursor_dir`); rebuild unless `grep -qxF "# cursor-recolor: $cursor_colours" "$cursor_dir/index.theme"` succeeds (design.md)
- [x] 2.2 `chmod -R a+rX "$cursor_dir"` after the `if`, on every run

## 3. Check
- [x] 3.1 `orca-lc test-lock on`, add `tests/cursor-recolor.sh` (offline, no root, temp dir, exit 0 when all pass), `orca-lc test-lock off`; it covers: first build (aliases, stamp, no `cursor.theme`, no `.tmp`/`.old`); rebuild over a complete theme; truncated Xcursor in SRC → old DST byte-identical (compare `find … -printf` + `sha256sum`), non-zero exit, no `.tmp`/`.old`; leftover `.tmp`/`.old` cleaned; DST without `cursors/` → refused, untouched; DST a symlink → refused; bad colour → refused, nothing created; script passes `shellcheck -S error`
- [x] 3.2 README.md layout block: `tests/` line names `cursor-recolor.sh`
- [x] 3.3 `orca-lc gate` passes
- [ ] 3.4 Manual, for the user on a VM (not required for merge): kill `system.sh`'s recolour mid-run (`pkill -f cursor-recolor`), re-run system.sh, the theme is rebuilt with its stamp
