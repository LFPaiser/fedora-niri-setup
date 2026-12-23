# Tasks: notify-escape-markup

## 1. Escape the bodies
- [x] 1.1 `dotfiles/local-bin/copy-path`: add `esc()` as in design.md; single-path body becomes `$(esc "$1")`; wl-copy line unchanged
- [x] 1.2 `dotfiles/local-bin/set-wallpaper`: add `esc()`; escape the basename in both notify-send bodies (success and failure)

## 2. Verify
- [x] 2.1 `esc 'a & b <c>.txt'` prints `a &amp; b &lt;c&gt;.txt` in sh
- [x] 2.2 Run `orca-lc gate`
- [x] 2.3 Leave the manual notification check (a Nemo copy-path of `a & b <c>.txt` shows the full path; `wl-paste` gives the raw path) for the user, and say so in the report

## 3. Review fixes
- [x] 3.1 `dotfiles/local-bin/set-wallpaper`: compute the escaped basename once into `name` and use it in both notify-send bodies (review suggestion, b8f79c7)
