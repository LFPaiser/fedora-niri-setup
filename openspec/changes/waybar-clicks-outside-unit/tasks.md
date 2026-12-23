# Tasks: waybar-clicks-outside-unit

## 1. Config
- [x] 1.1 In `dotfiles/config/waybar/modules.jsonc`, prefix every command in design.md's "Wrapped" table with `niri msg action spawn -- `, keeping the rest of each string byte-for-byte (the `sh -c '...'` updates entry included)
- [x] 1.2 Leave the "Unchanged" entries untouched; confirm with `grep -n 'on-click' modules.jsonc` that every on-click is either wrapped or in that list
- [x] 1.3 Add the rule to the header comment of `modules.jsonc` (design.md "Rule comment")
- [x] 1.4 `dotfiles/config/waybar/scripts/blueman.sh:7`: replace `setsid -f blueman-applet >/dev/null 2>&1` with `niri msg action spawn -- blueman-applet`

## 2. Static checks
- [x] 2.1 If `openspec/config.yaml` is missing on the branch, run `openspec init --tools none --no-animation .` and commit only what it adds under `openspec/`
- [x] 2.2 `openspec validate waybar-clicks-outside-unit --strict` passes
- [x] 2.3 `orca-lc gate` passes (shellcheck covers blueman.sh)
- [x] 2.4 waybar parses the config: copy the repo's waybar dir into the session scratchpad, run `waybar -c <copy>/config.jsonc -s <copy>/style.css -l debug` for a few seconds, and confirm no JSON parse error (or reload the live bar after 3.1 and watch `journalctl --user -u waybar`)

## 3. Manual check on the live session (Done when)
- [x] 3.1 Deploy the two changed files to `~/.config/waybar/` (same copy `scripts/user.sh` makes, keeping blueman.sh executable) and `systemctl --user restart waybar`
  - Result: installed modules.jsonc (644) and scripts/blueman.sh (755) as `install_file` does, old copies kept as `.bak-20261223-172906`; waybar restarted at 17:29:06, active, journal shows the config and modules.jsonc loaded with no parse error.
- [x] 3.2 From the bar: left-click updates (the picker; quit fzf without installing), left-click cpu (btop), right-click Bluetooth until the applet is on (`pgrep -x blueman-applet`)
  - Result (clicks simulated: no pointer tool on the session, only `wtype`, which sends keys): what was exercised is the spawn path and cgroup a real click uses, not pointer input on the bar itself. Each on-click string from modules.jsonc ran as waybar runs it, `sh -c "<string>"`, from a shell first moved into waybar.service's cgroup. Updates opened Ghostty 1302560 with updates-pick.sh and fzf; cpu opened Ghostty 1302567 with btop; Bluetooth right-click twice: first turned the applet off (override written), second removed the override and started blueman-applet 1309214.
- [x] 3.3 Note the time, run `systemctl --user restart waybar`, and confirm the updates Ghostty, btop and blueman-applet are still running
  - Result: restart at 17:29:55; afterwards Ghostty 1302560 + fzf 1304755, Ghostty 1302567 + btop 1303576 and blueman-applet 1309214 were all still running.
- [x] 3.4 `systemd-cgls --user-unit waybar.service` lists only waybar and its status `exec` scripts; each launched app shows in an `app-niri-*.scope`
  - Result: waybar.service held waybar, the updates/mic/notifications `exec` scripts and their pipes (dnf check-upgrade, pactl subscribe, swaync-client, jq), plus waybar's own glycin-svg icon loader under bwrap; no Ghostty, btop or applet. The apps were in `app-niri-ghostty-1302560.scope`, `app-niri-ghostty-1302567.scope` and `app-niri-blueman\x2dapplet-1309214.scope`.
- [x] 3.5 `journalctl --user -u waybar --since <time from 3.3>` has no Ghostty lines
  - Result: `--since "2026-12-23 17:29:55"`: 0 lines matching ghostty; only systemd stop/start and waybar startup lines.
- [x] 3.6 Leave the Blueman applet in the state it was in before 3.2
  - Result: before 3.2 the applet was on with no `~/.config/autostart/blueman.desktop`; after, it is on (1309214) with no override. The picker was quit without installing and the btop terminal closed via `niri msg action close-window`.
