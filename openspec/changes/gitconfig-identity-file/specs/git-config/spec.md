## ADDED Requirements

### Requirement: Global git writes go to the user's file
`scripts/user.sh` SHALL create `~/.gitconfig` when it is missing, before it
installs the managed `~/.config/git/config`, so that `git config --global`
writes land in `~/.gitconfig` and never in the managed file.

#### Scenario: Identity set after a fresh install
- **WHEN** user.sh has run on a fresh HOME and the user runs `git config --global user.name X`
- **THEN** the value is written to `~/.gitconfig`
- **AND** `~/.config/git/config` still equals the repo copy

#### Scenario: Re-running user.sh keeps the identity
- **WHEN** user.sh runs again after the identity was set
- **THEN** `git config user.name` still returns X
- **AND** no backup of `~/.config/git/config` is made

#### Scenario: Existing user file
- **WHEN** `~/.gitconfig` already exists
- **THEN** user.sh leaves it unchanged

### Requirement: Identity already in the managed file is migrated
When `~/.gitconfig` is missing and `~/.config/git/config` exists, `scripts/user.sh`
SHALL copy that file's `user.*` and `credential.*` entries into `~/.gitconfig`,
in their original order, before replacing the managed file.

#### Scenario: Install whose identity landed in the managed file
- **WHEN** user.sh runs with no `~/.gitconfig` and a `~/.config/git/config` holding `[user]` and a gh credential helper
- **THEN** `~/.gitconfig` holds the same user and credential entries in the same order
- **AND** `~/.config/git/config` is replaced by the repo copy

#### Scenario: Nothing to migrate
- **WHEN** the managed file holds no `user.*` or `credential.*` entries
- **THEN** user.sh continues and `~/.gitconfig` is created empty
