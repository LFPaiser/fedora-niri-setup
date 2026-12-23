## ADDED Requirements

### Requirement: Default file manager comes from mimeapps.list
`scripts/user.sh` SHALL set Nemo as the default file manager only through the
installed `~/.config/mimeapps.list`, and SHALL NOT change that file after the
"Config files -> ~/.config" step installs it.

#### Scenario: Re-run leaves mimeapps.list untouched
- **WHEN** user.sh runs a second time after a complete run
- **THEN** `~/.config/mimeapps.list` is identical to `dotfiles/config/mimeapps.list`
- **AND** no `mimeapps.list.bak-*` backup is created

#### Scenario: Directories open in Nemo
- **WHEN** user.sh has run
- **THEN** `xdg-mime query default inode/directory` returns `nemo.desktop`
