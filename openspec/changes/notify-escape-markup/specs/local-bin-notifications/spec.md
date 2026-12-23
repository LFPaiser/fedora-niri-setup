## ADDED Requirements

### Requirement: File names in notification bodies are markup-escaped

When a `local-bin` script puts a file name or path it received into a notification body, it SHALL escape `&`, `<` and `>` as Pango entities (`&amp;`, `&lt;`, `&gt;`), so the notification daemon shows the name exactly as it is.

#### Scenario: Copying a path with markup characters
- **WHEN** `copy-path` is run with the single path `/tmp/a & b <c>.txt`
- **THEN** the notification body shows `/tmp/a & b <c>.txt` in full
- **AND** the clipboard holds the raw path `/tmp/a & b <c>.txt`

#### Scenario: Setting a wallpaper whose name has an ampersand
- **WHEN** `set-wallpaper` is run with `Tom & Jerry.png`, whether the wallpaper is set or a failure notification names the file
- **THEN** the notification body shows `Tom & Jerry.png` in full

#### Scenario: Plain file name
- **WHEN** the file name holds none of `&`, `<`, `>`
- **THEN** the notification body is the same as before this change
