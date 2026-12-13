# btop: manage update_ms so the sistema workspace stays quiet

Ticket: FDRN-191 (GitHub issue #191, including its merged duplicate
"sistema: start btop with a slower refresh so the hidden window costs less CPU")

## Why

`scripts/user.sh` (step "btop: Umbra theme", line 229) writes only
`color_theme` into `~/.config/btop/btop.conf`. The live file on the VM has
`update_ms = 300` (btop's default is 2000). btop runs all session long in the
"sistema" workspace (`dotfiles/local-bin/sistema:55`), and each refresh makes
its Ghostty window redraw; under software rendering that window averaged
22.8 % CPU, even while the workspace was not shown.

## What Changes

- `scripts/user.sh`, step "btop": besides `color_theme = "umbra"`, set
  `update_ms = 2000` in `btop.conf`. Each key is replaced when its line exists
  and appended when it does not; a missing file is created with both lines.
- The step's title and comment name the refresh rate too.
- `README.md`: the Shell row mentions btop's 2 s refresh.

Not changed: `dotfiles/local-bin/sistema` (btop still starts as `btop`, so it
reads the rate from `btop.conf`), the waybar `ghostty -e btop` launchers, and
`theme_background` (left for a separate decision; see design.md).

## Capabilities

### New Capabilities

- `btop-config`: which btop settings the setup owns in `btop.conf`.

### Modified Capabilities

None.

## Impact

- `scripts/user.sh`: the btop step only (a few lines).
- `README.md`: one table cell.
- Behaviour: every btop started after a re-run refreshes every 2 s instead of
  300 ms (btop's own default). A rate changed inside btop is saved by btop on
  exit and reset to 2000 by the next re-run, as `color_theme` already is.
- No package, dotfile or launcher change.
