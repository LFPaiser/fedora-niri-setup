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

### Requirement: setup.sh reports what ran and what didn't
`setup.sh` SHALL end with an install summary that lists whether system.sh
completed, each user.sh step that ran, each failed optional step, and, when
user.sh aborted, the step it stopped during. It SHALL print "All done" only
when everything succeeded and SHALL exit non-zero otherwise.

#### Scenario: Optional steps failed
- **WHEN** setup.sh runs and user.sh finishes with failed optional steps
- **THEN** the summary lists every user.sh step that ran and marks each failed step
- **AND** it does not print "All done" and exits non-zero

#### Scenario: user.sh aborts on a local step
- **WHEN** user.sh stops on a failing local step
- **THEN** the summary lists the steps that ran and says user.sh stopped during the last one and the steps after it did not run

#### Scenario: system.sh fails
- **WHEN** system.sh exits non-zero
- **THEN** user.sh is not run and the summary says system.sh failed with its exit code and user.sh did not run

#### Scenario: Everything succeeds
- **WHEN** system.sh and user.sh both succeed
- **THEN** the summary lists the user.sh steps and is followed by "All done" and exit 0

#### Scenario: user.sh run on its own
- **WHEN** user.sh runs without `SETUP_STATUS` set
- **THEN** it writes no status file
