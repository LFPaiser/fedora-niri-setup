# Design: waybar-clicks-outside-unit

## Context

- All click handlers live in `dotfiles/config/waybar/modules.jsonc`; the four
  presets (`presets/*/config.jsonc`) define none.
- `waybar.service` is Fedora's unit (`/usr/lib/systemd/user/waybar.service`,
  `Restart=on-failure`, default `KillMode=control-group`).
- `systemd-cgls --user-unit waybar.service` today lists waybar plus its status
  `exec` scripts (mic.sh, notifications.sh, `pactl subscribe`, ...), and any
  click-launched process joins them.
- niri 26.04, when it spawns a command (keybinds, `spawn-at-startup`,
  `niri msg action spawn`), puts it in `app.slice/app-niri-<cmd>-<pid>.scope`
  and points its stdout at `/dev/null` (checked on the running session: the
  Ghostty started by niri has `fd/1 -> /dev/null`).

## Approach

### Mechanism

`niri msg action spawn -- <cmd> <args...>`. Waybar runs the `on-click` string
with `sh -c`, so that shell still does the word splitting, `~` expansion and
quoting, and niri receives a ready argv. The `sh -c '...'` updates entry
therefore keeps its quoting and only gains the prefix; `spawn-sh` is not
needed.

Rejected:
- `systemd-run --user --scope --collect`: the process runs in a new scope but
  keeps waybar's stdout stream, so it still logs to the waybar journal unless
  every entry adds a redirect. It also passes no activation token.
- A `KillMode=process` drop-in: children would survive the restart but stay in
  the cgroup and the journal, and the status `exec` scripts would leak on
  every restart.

### Which clicks

Wrapped (they start something that outlives the click):

| Line | Module / button | Command |
|---|---|---|
| 4 | launcher | `fuzzel` (apps opened from it are its children) |
| 50, 52 | cpu, memory | `ghostty -e btop` |
| 63 | pulseaudio left | `pavucontrol` |
| 66 | pulseaudio middle | `ghostty --title=Volume -e wiremix` |
| 80 | network left | `wifi-menu.sh` (fuzzel menu; may `exec nm-connection-editor`) |
| 81 | network right | `ghostty --title=Rede -e nmtui` |
| 98 | bluetooth left | `blueman-manager` |
| 100 | bluetooth right | `blueman.sh` (starts `blueman-applet`) |
| 134, 135 | record left/right | `~/.local/bin/record`, `record region` (start `wf-recorder`; region runs slurp) |
| 143 | mic right | `ghostty --title=Volume -e wiremix -v input` |
| 168 | power | `~/.local/bin/powermenu` (fuzzel; Lock runs `gtklock -d`) |
| 174 | weather left | `ghostty --title=Clima -e weather.sh full` |
| 184, 185 | updates left/right | Ghostty with `updates-pick.sh` / `sudo dnf upgrade` |
| 190 | github | `xdg-open https://github.com/notifications` |
| 195 | clipboard | `clipboard.sh pick` (fuzzel picker) |

Unchanged (instant one-shot, a restart cannot interrupt anything):
`playerctl play-pause` (36), `wpctl set-mute` (64), `mic.sh toggle` (142),
`notifications history|dnd|clear` (160-162), `weather.sh next` (175). The
clock's `"on-click-right": "mode"` (27) is a waybar action, not a command.

Example:

```jsonc
"on-click": "niri msg action spawn -- ghostty -e btop",
"on-click-right": "niri msg action spawn -- ghostty --title=Atualizações -e sh -c 'sudo dnf upgrade; pkill -RTMIN+9 waybar; printf \"Enter para fechar\"; read -r _'"
```

### Rule comment

The header comment of `modules.jsonc` gains two lines: a click that opens a
window, menu or terminal, or starts a long-running process, goes through
`niri msg action spawn --` so it lives outside `waybar.service`; instant
commands run directly.

### blueman.sh

Line 7 `setsid -f blueman-applet >/dev/null 2>&1` becomes
`niri msg action spawn -- blueman-applet`. The on-click already spawns the
script outside the unit; this makes the applet independent of how the script
is called, and `setsid` suggested a detachment it never gave.

## Decisions

- Launch through `niri msg action spawn --` (not `systemd-run --scope`, not a `KillMode=process` drop-in) — decided: user (accepted recommendation)
- Wrap only clicks that start something outliving the click (table above), including the launcher, record, powermenu, wifi menu, clipboard picker and xdg-open the issue does not name; instant one-shot clicks stay in the unit — decided: user (accepted recommendation)
- Inline prefix in each `modules.jsonc` entry, no wrapper script; the `sh -c` updates entry uses plain `spawn --` too, since waybar's shell already builds the argv (refines "spawn-sh for the shell entry" from grilling, same effect, no nested quoting) — decided: user (accepted recommendation); refinement: propose
- A header comment in `modules.jsonc` states the rule — decided: user (accepted recommendation)
- `blueman.sh` starts the applet with `niri msg action spawn --` instead of `setsid -f`; `record` and `wifi-menu.sh` stay unchanged — decided: user (accepted recommendation)
- `scripts/try` is out of scope and unchanged — decided: user (accepted recommendation)
- Verification is the gate plus a manual check on the live session (tasks.md 3), no check script — decided: user (accepted recommendation)
- `openspec init` is not part of this change: apply runs it only if `openspec/config.yaml` is still missing on the branch when it starts — decided: propose (other tickets' branches each add it; avoids a conflicting copy)

## Risks

- Outside niri (e.g. waybar tried in another compositor) the wrapped clicks do
  nothing. The repo only targets niri.
- Stdout of launched apps is discarded rather than journaled anywhere; an app
  that fails to start leaves no trace in the waybar log. Run it from a
  terminal to debug, as with niri keybinds today.
