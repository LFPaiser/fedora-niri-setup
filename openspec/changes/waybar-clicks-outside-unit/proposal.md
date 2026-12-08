# waybar: launch on-click apps outside waybar.service

Ticket: FDRN-082 (GitHub issue #82)

## Why

Waybar runs `on-click*` commands through `sh -c` as its own children, so
everything a click starts lives in the `waybar.service` cgroup.
`systemctl --user restart waybar` (README, `scripts/try`) or a crash under
`Restart=on-failure` kills all of it: the Ghostty running `sudo dnf upgrade`
(which can die mid-transaction), btop, pavucontrol, nmtui, the Blueman applet,
an in-progress `wf-recorder`, the `gtklock` started from the power menu, and
every app opened from the bar's launcher (fuzzel's children). Their stdout also
fills the waybar journal: this boot's `journalctl --user -u waybar` holds 30
Ghostty log lines.

## What Changes

- Every click that starts something outliving the click is run as
  `niri msg action spawn -- <cmd>`. niri puts it in its own
  `app-niri-<cmd>-<pid>.scope`, sends its stdout to `/dev/null`, and passes an
  activation token so the new window gets focus.
- Instant one-shot clicks (playerctl, wpctl, mic toggle, notification
  history/dnd/clear, weather `next`) stay as they are, inside the unit.
- A comment at the top of `modules.jsonc` states the rule for future modules.
- `scripts/blueman.sh` starts the applet with `niri msg action spawn --`
  instead of `setsid -f`, which never left the cgroup.

## Capabilities

### New Capabilities
- `waybar-click-launch`: apps and terminals launched from the bar survive a
  waybar restart and do not log to the waybar unit.

## Impact

- `dotfiles/config/waybar/modules.jsonc`, `dotfiles/config/waybar/scripts/blueman.sh`.
- Presets define no clicks of their own, so they inherit the change.
- `scripts/try`, the status `exec` scripts and `waybar.service` are unchanged.
- Requires running under niri (the repo's only session); no new packages.
