# Design: kitty-hide-pointer-typing

## Context

Ghostty is the main terminal and kitty the fallback (Super+Alt+Enter);
kitty.conf's header says it keeps Ghostty's look and split keys. Ghostty has
`mouse-hide-while-typing = true`: the pointer hides on a key press and shows
again when the mouse moves. kitty has `mouse_hide_wait 0`.

Evidence (kitty 0.47.1, the installed version):

- `/usr/lib64/kitty/kitty/options/definition.py`, `mouse_hide_wait`: zero
  disables hiding; a negative value hides the pointer at once when typing;
  by default the pointer shows again on any later mouse event.
- `kitty +runpy` loading the current `kitty.conf` gives
  `MouseHideWait(hide_wait=0.0, show_wait=0.0, show_threshold=40, scroll_show=True)`.

## Goals / Non-Goals

Goals: typing in kitty hides the pointer, and moving the mouse shows it
again, as in Ghostty.

Non-Goals: changing Ghostty, kitty's unhide options, or the
idle-timeout hiding Ghostty does not do either.

## Decisions

- Value is `-1`, the single-value form, as the issue proposes; the unhide
  fields keep kitty's defaults (show at once on mouse activity), which
  match Ghostty. — propose (delegated: user away)
- No comment added next to the line; the file header already says kitty
  follows Ghostty, and the option name says what it does. — propose
  (delegated: user away)
- New capability `terminal-pointer` with one requirement, since
  `openspec/specs` holds no terminal capability yet. — propose (delegated:
  user away)
- Verification: parse the config with kitty itself (`kitty +runpy` with
  `load_config`) and expect `hide_wait=-1.0`; the on-screen check (type,
  pointer hides) is left to the user since it needs a session with a
  display. No test is added: `tests/` covers setup scripts, not dotfile
  values. — propose (delegated: user away)

## Risks / Trade-offs

- kitty's own docs say hiding is disabled by default on macOS; this repo
  targets Fedora, so that does not apply.
