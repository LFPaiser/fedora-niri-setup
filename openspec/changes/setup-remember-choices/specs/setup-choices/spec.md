## ADDED Requirements

### Requirement: Choices are saved per machine
`setup.sh` SHALL save each install choice the user makes, by flag or by
answering a prompt (notifications, boot menu, boot remember, gaming, extra
cursors), to `${XDG_CONFIG_HOME:-$HOME/.config}/umbra/machine.conf` as
`key=value` lines, before system.sh runs. It SHALL NOT save values it derived
from the machine state or from defaults.

#### Scenario: Choice by flag
- **WHEN** the user runs `./setup.sh --notifications=mako --boot-menu=show --boot-remember=yes`
- **THEN** `machine.conf` holds `notifications=mako`, `boot_menu=show` and `boot_remember=yes`

#### Scenario: Unattended first run
- **WHEN** setup.sh runs without a TTY, with no flags and no `machine.conf`
- **THEN** no notification or boot value is written to `machine.conf`

#### Scenario: Clearing extra cursors
- **WHEN** `machine.conf` holds `cursors=fun` and the user runs `./setup.sh --cursors=none`
- **THEN** `machine.conf` no longer has a `cursors` line
- **AND** user.sh receives no `--cursors=` argument

### Requirement: Saved choices are re-applied on later runs
`setup.sh` SHALL resolve each choice as: explicit flag, then saved value, then
the prompt (on a TTY, where setup.sh prompts today), then the machine's
current state (notifications, boot menu, boot remember), then today's default.
A saved value SHALL suppress the prompt for that choice. setup.sh SHALL pass
system.sh and user.sh explicit `--notifications=`, `--boot-menu=` and
`--boot-remember=` arguments.

#### Scenario: Unattended re-run keeps mako and the boot menu
- **WHEN** the user chose mako, boot menu `show` and remember `yes`, then runs `./setup.sh </dev/null`
- **THEN** mako stays installed and SwayNotificationCenter is not installed
- **AND** `/etc/default/grub` is unchanged

#### Scenario: Attended re-run with saved choices
- **WHEN** setup.sh runs on a TTY with `notifications`, `boot_menu` and `boot_remember` saved
- **THEN** it asks no notification or boot question

#### Scenario: Flag overrides and updates the saved value
- **WHEN** `machine.conf` holds `notifications=mako` and the user runs `./setup.sh --notifications=swaync`
- **THEN** system.sh receives `--notifications=swaync`
- **AND** `machine.conf` holds `notifications=swaync`

#### Scenario: Saved gaming choice
- **WHEN** `machine.conf` holds `gaming=yes` and setup.sh runs without `--gaming`/`--no-gaming`
- **THEN** system.sh receives `--gaming`

### Requirement: Current state is kept when nothing is saved
When neither a flag nor a saved value nor a prompt answer sets a choice,
`setup.sh` SHALL use the machine's current state: `mako` when mako is installed
and SwayNotificationCenter is not, else `swaync`; boot menu `show` when
`/etc/default/grub` has the line `GRUB_TIMEOUT_STYLE=menu`, else `hidden`;
remember `yes` when it has `GRUB_SAVEDEFAULT=true`, else `no`. On a TTY this
state SHALL be the prompt's default answer.

#### Scenario: Machine set up before this change
- **WHEN** mako is installed, `/etc/default/grub` has `GRUB_TIMEOUT_STYLE=menu` and `GRUB_SAVEDEFAULT=true`, no `machine.conf` exists, and setup.sh runs without a TTY
- **THEN** system.sh receives `--notifications=mako --boot-menu=show --boot-remember=yes`

#### Scenario: Fresh install
- **WHEN** setup.sh runs without a TTY on a fresh install (swaync not yet chosen, stock `/etc/default/grub`)
- **THEN** system.sh receives `--notifications=swaync --boot-menu=hidden --boot-remember=no`

### Requirement: The saved file is data, not code
`setup.sh` SHALL read `machine.conf` without sourcing or evaluating it, accept
only the known keys with their allowed values, and warn about and ignore every
other line. It SHALL reject an invalid value of a known flag with exit status 1
before saving or installing anything.

#### Scenario: Bad line in the file
- **WHEN** `machine.conf` has `notifications=$(touch /tmp/x)` or `colour=red`
- **THEN** setup.sh prints a warning naming the line, ignores it, and runs no command from it

#### Scenario: Bad flag value
- **WHEN** the user runs `./setup.sh --notifications=dunst`
- **THEN** setup.sh exits 1 with an error and `machine.conf` is unchanged
