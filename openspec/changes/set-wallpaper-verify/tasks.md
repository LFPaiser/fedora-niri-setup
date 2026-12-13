# Tasks: set-wallpaper-verify

## 1. Script
- [x] 1.1 Rewrite `dotfiles/local-bin/set-wallpaper` as in design.md (PATH, pre-check, Waypaper, post-check against `realpath`), header comment updated; still `#!/bin/sh`, executable bit unchanged
- [x] 1.2 `shellcheck -S warning dotfiles/local-bin/set-wallpaper` is clean

## 2. Test
- [x] 2.1 `orca-lc test-lock on`; add executable `tests/set-wallpaper.sh` with the cases in design.md; reason in the commit body; `orca-lc test-lock off`
- [x] 2.2 `tests/set-wallpaper.sh` exits 0; temporarily break the post-check, see the "image not applied" case fail, revert

## 3. Verify
- [x] 3.1 On the VM (deploy the script to `~/.local/bin`): stop awww-daemon, run `set-wallpaper` on an image, see the critical notification and an unchanged `waypaper/config.ini`; restart the daemon, set an image, see "Wallpaper alterado"; restore the previous wallpaper
- [ ] 3.2 Run the Orca gate (`orca-lc gate`)
