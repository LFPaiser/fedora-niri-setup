## Purpose

Defines what `set-wallpaper` (the Nemo action "Definir como wallpaper")
reports, so the notification matches what awww actually shows.

## ADDED Requirements

### Requirement: Success is reported only when awww shows the image

`set-wallpaper` SHALL send the "Wallpaper alterado" notification and exit 0 only when, after Waypaper ran, `awww query` succeeds and every output it lists is displaying the canonical path of the chosen file.

#### Scenario: Image applied
- **WHEN** awww-daemon is running and the user sets a supported image
- **THEN** every output shows that image
- **AND** the normal "Wallpaper alterado" notification names the file
- **AND** the script exits 0

#### Scenario: Path given through a symlink or relative path
- **WHEN** the file is reached through a symlink or a path that is not canonical
- **THEN** it is compared by its canonical path and reported as applied

### Requirement: A failed change is reported as critical

`set-wallpaper` SHALL send the critical "Wallpaper não alterado" notification and exit 1 when awww-daemon does not answer or when, after Waypaper ran, any output is not displaying the chosen image.

#### Scenario: Daemon stopped
- **WHEN** awww-daemon is not running and the user runs the Nemo action
- **THEN** the critical "Wallpaper não alterado" notification is shown
- **AND** Waypaper is not called, so its saved wallpaper and `~/Pictures/Wallpapers/.current` are unchanged

#### Scenario: Image awww cannot show
- **WHEN** awww-daemon is running and the file is one awww rejects
- **THEN** the output keeps its previous image
- **AND** the critical "Wallpaper não alterado" notification is shown

#### Scenario: Missing file
- **WHEN** the argument is not an existing file
- **THEN** the script exits 1 without calling Waypaper, as before
