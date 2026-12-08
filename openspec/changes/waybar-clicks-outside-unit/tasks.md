# Tasks: waybar-clicks-outside-unit

## 1. Config
- [ ] 1.1 In `dotfiles/config/waybar/modules.jsonc`, prefix every command in design.md's "Wrapped" table with `niri msg action spawn -- `, keeping the rest of each string byte-for-byte (the `sh -c '...'` updates entry included)
- [ ] 1.2 Leave the "Unchanged" entries untouched; confirm with `grep -n 'on-click' modules.jsonc` that every on-click is either wrapped or in that list
- [ ] 1.3 Add the rule to the header comment of `modules.jsonc` (design.md "Rule comment")
- [ ] 1.4 `dotfiles/config/waybar/scripts/blueman.sh:7`: replace `setsid -f blueman-applet >/dev/null 2>&1` with `niri msg action spawn -- blueman-applet`

## 2. Static checks
- [ ] 2.1 If `openspec/config.yaml` is missing on the branch, run `openspec init --tools none --no-animation .` and commit only what it adds under `openspec/`
- [ ] 2.2 `openspec validate waybar-clicks-outside-unit --strict` passes
- [ ] 2.3 `orca-lc gate` passes (shellcheck covers blueman.sh)
- [ ] 2.4 waybar parses the config: copy the repo's waybar dir into the session scratchpad, run `waybar -c <copy>/config.jsonc -s <copy>/style.css -l debug` for a few seconds, and confirm no JSON parse error (or reload the live bar after 3.1 and watch `journalctl --user -u waybar`)

## 3. Manual check on the live session (Done when)
- [ ] 3.1 Deploy the two changed files to `~/.config/waybar/` (same copy `scripts/user.sh` makes, keeping blueman.sh executable) and `systemctl --user restart waybar`
- [ ] 3.2 From the bar: left-click updates (the picker; quit fzf without installing), left-click cpu (btop), right-click Bluetooth until the applet is on (`pgrep -x blueman-applet`)
- [ ] 3.3 Note the time, run `systemctl --user restart waybar`, and confirm the updates Ghostty, btop and blueman-applet are still running
- [ ] 3.4 `systemd-cgls --user-unit waybar.service` lists only waybar and its status `exec` scripts; each launched app shows in an `app-niri-*.scope`
- [ ] 3.5 `journalctl --user -u waybar --since <time from 3.3>` has no Ghostty lines
- [ ] 3.6 Leave the Blueman applet in the state it was in before 3.2
