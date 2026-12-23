## ADDED Requirements

### Requirement: bat shows the Umbra theme's italics
The bat config installed by user.sh (`dotfiles/config/bat/config`) SHALL turn
on italic text, so that scopes the Umbra theme marks `fontStyle italic`
(comments, `variable.language`, `markup.italic`) are shown in italics when bat
writes to a terminal.

#### Scenario: Comment in a shell script
- **WHEN** the user runs `bat some.sh` in Ghostty or kitty with the installed config, and the file has a `#` comment
- **THEN** the comment is written with the italic SGR attribute `3` (bat merges it into the colour code, `ESC[3;38;2;…m`): the `#` in the Umbra punctuation colour `#e6d6c6` and the comment text after it in the Umbra comment colour `#8f6a90`

#### Scenario: Piped output
- **WHEN** bat's output goes to a pipe without `--color=always`
- **THEN** it has no italic code, because bat does not colour piped output
