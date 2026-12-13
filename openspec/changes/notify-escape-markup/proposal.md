# Escape Pango markup in notification bodies built from file names

Ticket: FDRN-159 (GitHub issue #159)

## Why

mako and swaync render notification bodies as Pango markup. A file name with
`&`, `<` or `>` (e.g. `Tom & Jerry.png`) is invalid markup, and the body shows
up empty or garbled. `copy-path` and `set-wallpaper` put the file name or path
they get straight into the body.

## What Changes

- `dotfiles/local-bin/copy-path`: a small `esc()` function (sed: `&` → `&amp;`,
  `<` → `&lt;`, `>` → `&gt;`) applied to the single-path body. The clipboard
  still gets the raw paths. The `N caminhos` body has no file name and stays
  as it is.
- `dotfiles/local-bin/set-wallpaper`: the same `esc()`, applied to the basename
  in both the success body and the failure body.

## Capabilities

### New Capabilities

- `local-bin-notifications`: notifications from the `local-bin` scripts show
  file names exactly as they are.

### Modified Capabilities

None.

## Impact

- Two scripts in `dotfiles/local-bin/`, a few lines each. No new installed
  file, no new dependency (sed is already there).
- Out of scope: `record` (it builds its file name itself from a date, so the
  name never holds markup characters) and `calc` (its body is a calculation
  result, not a file name).
