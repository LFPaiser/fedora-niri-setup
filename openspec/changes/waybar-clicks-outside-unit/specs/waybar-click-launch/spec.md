## ADDED Requirements

### Requirement: Click-launched apps run outside waybar.service
Every waybar click that opens a window, menu or terminal, or starts a
long-running process, SHALL be launched through `niri msg action spawn --`, so
it runs in its own niri scope and not in the `waybar.service` cgroup.

#### Scenario: waybar restarts while launched apps are open
- **WHEN** the updates terminal, btop and the Blueman applet were opened from the bar
- **AND** `systemctl --user restart waybar` runs
- **THEN** all three are still running
- **AND** `systemd-cgls --user-unit waybar.service` lists only waybar and its status `exec` scripts

#### Scenario: Launched apps do not log to waybar
- **WHEN** a Ghostty window is opened from the bar
- **THEN** `journalctl --user -u waybar` gains no Ghostty log lines

### Requirement: Instant clicks and status scripts stay in the unit
Clicks that run an instant one-shot command, and the modules' status `exec`
scripts, SHALL keep running directly as waybar's children.

#### Scenario: Status scripts after a restart
- **WHEN** waybar restarts
- **THEN** its status `exec` scripts are stopped with it and started again by the new instance

### Requirement: The Blueman applet toggle leaves the unit
`scripts/blueman.sh` SHALL start `blueman-applet` through
`niri msg action spawn --`.

#### Scenario: Applet turned on from the bar
- **WHEN** a right-click on the Bluetooth icon turns the applet on
- **THEN** `blueman-applet` runs in an `app-niri-*` scope and survives a waybar restart
