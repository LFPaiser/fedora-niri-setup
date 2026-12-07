## ADDED Requirements

### Requirement: Session services do not depend on optional downloads
`scripts/user.sh` SHALL enable the user session services (waybar, the chosen
notification daemon, swayidle, cliphist) and run `niri validate` right after
installing the dotfiles, before any step that needs the network.

#### Scenario: Network down after the dotfiles step
- **WHEN** user.sh runs with no network access after the dotfiles step
- **THEN** the session services are enabled
- **AND** every local step still runs

### Requirement: Optional step failures are summarized
`scripts/user.sh` SHALL run each optional, network-dependent step through a
`try` helper that records a failure and continues, and SHALL print the failed
step names with the re-run command at the end and exit non-zero only after all
steps ran.

#### Scenario: Some downloads fail
- **WHEN** one or more optional steps fail
- **THEN** a failing step stops at its first failing command and the next step runs
- **AND** the end of the output lists each failed step and `scripts/user.sh` with the original arguments
- **AND** the script exits 1

#### Scenario: Everything succeeds
- **WHEN** no optional step fails
- **THEN** no failure summary is printed and the script exits 0

### Requirement: Failed downloads are retried on re-run
The font step SHALL only create the font directory after the download and
extraction succeeded, and the thumbfast step SHALL only create
`~/.config/mpv/scripts/thumbfast.lua` after the download succeeded.

#### Scenario: thumbfast download fails
- **WHEN** the thumbfast download fails or is cut off
- **THEN** `~/.config/mpv/scripts/thumbfast.lua` does not exist afterwards
- **AND** the next run downloads it again

#### Scenario: Font download fails
- **WHEN** the JetBrainsMono Nerd Font download fails
- **THEN** `~/.local/share/fonts/JetBrainsMonoNerd` does not exist afterwards
- **AND** the next run downloads it again
