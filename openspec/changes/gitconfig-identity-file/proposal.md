# git: `git config --global` no longer writes into the repo-managed config

Ticket: FDRN-165 (GitHub issue #165)

## Why

`dotfiles/config/git/config` is installed as `~/.config/git/config` and says
identity and credentials stay in `~/.gitconfig`. On a fresh install
`~/.gitconfig` does not exist, and git then sends every `--global` write to
`$XDG_CONFIG_HOME/git/config`. The README's post-install steps
(`git config --global user.name/email`) and `gh auth login` / `gh auth
setup-git` therefore write into the managed file. The next `scripts/user.sh`
run sees it differ from the repo copy, `install_file` moves it to
`.bak-<stamp>` and installs the repo version: identity and the gh credential
helper silently disappear.

Reproduced in a scratch HOME holding only the repo's `~/.config/git/config`:
`HOME=$S git config --global user.name T` creates no `~/.gitconfig` and
appends `[user]` to `.config/git/config`.

## What Changes

- `scripts/user.sh` gets a `prepare_gitconfig` function, called right before
  the "Config files -> ~/.config" step. When `~/.gitconfig` is missing it
  creates it, so every later `--global` write lands there.
- Migration in the same function: when it creates `~/.gitconfig` and a live
  `~/.config/git/config` exists, it first copies that file's `user.*` and
  `credential.*` keys into `~/.gitconfig` (multi-valued keys in order), before
  the dotfiles step backs up and replaces the managed file.
- The header comment of `dotfiles/config/git/config` says user.sh creates
  `~/.gitconfig`.
- README post-install commands stay as they are; they now write to
  `~/.gitconfig`.

## Capabilities

### New Capabilities
- `git-config`: the managed git settings and the user's own global settings
  live in separate files, and re-running user.sh never drops the user's.

## Impact

- `scripts/user.sh`, `dotfiles/config/git/config`.
- An existing `~/.gitconfig` is never touched.
- No new dependencies; the gate (shellcheck -S error) covers the script.
- FDRN-002 (`fdrn-002/work`, not merged) restructures `user.sh` step order and
  wraps steps in `try`; whichever merges second rebases. `prepare_gitconfig` is
  local, needs no network, and stays outside `try`.
