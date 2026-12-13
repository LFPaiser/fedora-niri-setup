# kitty: hide the pointer while typing, like Ghostty

Ticket: FDRN-188 (GitHub issue #188)

## Why

`dotfiles/config/kitty/kitty.conf` is the fallback terminal and is meant to
behave like Ghostty, which sets `mouse-hide-while-typing = true`
(`dotfiles/config/ghostty/config.ghostty:17`). kitty has
`mouse_hide_wait 0` (`kitty.conf:17`), which never hides the pointer. kitty
0.47.1 (`kitty/options/definition.py`): "Set to zero to disable mouse cursor
hiding. Set to a negative value to hide the mouse cursor immediately when
typing text."

## What Changes

- `dotfiles/config/kitty/kitty.conf:17`: `mouse_hide_wait 0` becomes
  `mouse_hide_wait -1`. kitty's unhide defaults (show again at once on mouse
  movement) stay, which matches Ghostty.

## Capabilities

### New Capabilities

- `terminal-pointer`: kitty hides the pointer while typing, as Ghostty does.

### Modified Capabilities

None.

## Impact

- Changed: `dotfiles/config/kitty/kitty.conf`.
- New: `openspec/changes/kitty-hide-pointer-typing/`.
- Installed machines get the change the next time `scripts/user.sh` copies
  `dotfiles/config` into `~/.config`.
