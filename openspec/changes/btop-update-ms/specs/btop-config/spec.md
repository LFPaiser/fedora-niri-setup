## Purpose

Defines which btop settings the setup owns in `~/.config/btop/btop.conf`, a
file btop itself rewrites on exit.

## ADDED Requirements

### Requirement: The setup sets btop's theme and refresh rate

`scripts/user.sh` SHALL leave `~/.config/btop/btop.conf` with exactly one
`color_theme = "umbra"` line and exactly one `update_ms = 2000` line, and SHALL
leave every other line of the file as it was.

#### Scenario: Fresh install
- **WHEN** `user.sh` runs and `btop.conf` does not exist
- **THEN** the file is created with `color_theme = "umbra"` and `update_ms = 2000`

#### Scenario: Re-run after btop wrote its config
- **WHEN** `btop.conf` was written by btop with `update_ms = 300` and another `color_theme`
- **THEN** after `user.sh` runs, those two lines read `update_ms = 2000` and `color_theme = "umbra"`, and every other line is unchanged

#### Scenario: Key missing from an existing file
- **WHEN** `btop.conf` exists but has no `update_ms` line or no `color_theme` line
- **THEN** after `user.sh` runs, the missing line is present once with the setup's value

#### Scenario: Re-run is stable
- **WHEN** `user.sh` runs twice in a row
- **THEN** `btop.conf` is the same after the second run as after the first

### Requirement: The sistema btop follows btop.conf

The btop window that the sistema workspace opens SHALL take its refresh rate
from `btop.conf`, with no rate given on its command line.

#### Scenario: sistema at login
- **WHEN** `sistema start` opens btop after a re-run of `user.sh`
- **THEN** btop refreshes every 2 s
