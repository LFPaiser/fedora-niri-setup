# set-wallpaper: report a failed change

Ticket: FDRN-158 (GitHub issue #158)

## Why

`dotfiles/local-bin/set-wallpaper` (the Nemo action "Definir como wallpaper")
picks its notification from Waypaper's exit status. Waypaper 2.9 runs the
backend in a thread, ignores `awww img`'s exit status and always exits 0
(`waypaper/__main__.py:127-140`, `changer.py` `change_with_awww`). So the
user sees "Wallpaper alterado" even when awww-daemon is down or the image is
one awww cannot decode, and the critical branch never fires.

## What Changes

- `set-wallpaper` asks awww itself:
  - **Before** Waypaper: `awww query` must succeed. If it fails (no daemon),
    the script sends the critical "Wallpaper não alterado" notification and
    exits 1 without calling Waypaper, so Waypaper's config and the
    `.current` lock-screen link are left alone.
  - **After** Waypaper: every output listed by `awww query` must be
    displaying the image's canonical path (`realpath`). Otherwise the
    critical notification is sent and the script exits 1.
- The script puts `~/.local/bin` first on `PATH`, so its own `awww` calls and
  the `awww` that Waypaper runs both resolve when Nemo's environment lacks it.
- New stubbed test `tests/set-wallpaper.sh` (waypaper, awww, notify-send are
  stubs), covering success, daemon down, and an image awww did not apply.

## Capabilities

### New Capabilities

- `set-wallpaper`: what the "set as wallpaper" action reports and when.

### Modified Capabilities

None.

## Impact

- `dotfiles/local-bin/set-wallpaper` (about 15 lines), new
  `tests/set-wallpaper.sh`, this change's artifacts.
- No new package: `awww` and `realpath` (coreutils) are already installed.
- Out of scope: when awww rejects the image after Waypaper ran, Waypaper has
  already saved it to its config and re-pointed `.current`; rolling that
  back is a follow-up, not this change.
