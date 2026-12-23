# Tasks: user-sh-drop-xdg-mime

## 1. Change
- [x] 1.1 In `scripts/user.sh`, step "Nemo as the default file manager": remove the `xdg-mime default nemo.desktop inode/directory application/x-gnome-saved-search` line and add the comment `# the inode/directory association is in mimeapps.list (installed above)`; the rest of the step is unchanged

## 2. Verification
- [x] 2.1 `orca-lc gate` passes
- [x] 2.2 Static: `grep -n 'xdg-mime default' scripts/user.sh` finds nothing; `dotfiles/config/mimeapps.list` still holds `inode/directory=nemo.desktop` and `application/x-gnome-saved-search=nemo.desktop` under `[Default Applications]`
- [x] 2.3 Scratch check: copy `dotfiles/config/mimeapps.list` into a scratchpad directory; `XDG_CONFIG_HOME=<dir> xdg-mime query default inode/directory` prints `nemo.desktop`
- [ ] 2.4 Manual, for the user (not required for merge): after a real `scripts/user.sh` run, `cmp dotfiles/config/mimeapps.list ~/.config/mimeapps.list` succeeds and no new `mimeapps.list.bak-*` appears on a second run
