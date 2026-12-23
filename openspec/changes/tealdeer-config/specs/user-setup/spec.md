## ADDED Requirements

### Requirement: tldr works after a fresh install
The dotfiles SHALL install a tealdeer config at `~/.config/tealdeer/config.toml`
with automatic cache updates on and an Umbra colour style, and
`scripts/user.sh` SHALL download the tldr page cache through the `try` helper.

#### Scenario: First tldr call after install
- **WHEN** user.sh finished on a fresh install with network access
- **THEN** `tldr tar` prints the tar page with no manual step
- **AND** the description is cream, command names amber, example code lilac and example variables yellow

#### Scenario: Cache download fails during install
- **WHEN** `tldr --update` fails during user.sh
- **THEN** "tldr cache" is listed among the failed steps at the end
- **AND** the next `tldr` call with network access downloads the cache itself
