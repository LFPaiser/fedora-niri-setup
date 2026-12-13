# Tasks: kitty-hide-pointer-typing

## 1. Config
- [x] 1.1 `dotfiles/config/kitty/kitty.conf:17`: `mouse_hide_wait 0` → `mouse_hide_wait -1`

## 2. Verify
- [x] 2.1 `kitty +runpy 'from kitty.config import load_config; print(load_config("dotfiles/config/kitty/kitty.conf").mouse_hide_wait)'` shows `hide_wait=-1.0`
- [ ] 2.2 Run the Orca gate (`orca-lc gate`)
- [ ] 2.3 Leave the on-screen check (typing in kitty hides the pointer, moving the mouse shows it) to the user; note it in the report
