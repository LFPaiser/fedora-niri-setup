# Tasks: gitconfig-identity-file

## 1. user.sh
- [x] 1.1 Add `prepare_gitconfig` (design.md) next to `install_file` in `scripts/user.sh`, including the `|| true` on `--get-regexp` so no match cannot abort the script under `set -euo pipefail`
- [ ] 1.2 Call `prepare_gitconfig` right before `step "Config files -> ~/.config"`

## 2. Managed file
- [ ] 2.1 Update the header comment of `dotfiles/config/git/config`: identity and credentials stay in `~/.gitconfig`, which scripts/user.sh creates and git reads after this file

## 3. Verification
- [ ] 3.1 `orca-lc gate` passes; `shellcheck scripts/user.sh` adds no new warnings over main
- [ ] 3.2 Stubbed harness in the session scratchpad: extract `install_file` and `prepare_gitconfig` from `scripts/user.sh` (`sed -n -e '/^install_file() {/,/^}/p' -e '/^prepare_gitconfig() {/,/^}/p'`), define `stamp`, and run under `set -euo pipefail` with a scratch `HOME`, each case doing `prepare_gitconfig` then `install_file dotfiles/config/git/config "$HOME/.config/git/config"`:
  - fresh HOME: afterwards `~/.gitconfig` exists; `git config --global user.name X` writes to `~/.gitconfig` (`--show-origin`) and leaves `~/.config/git/config` equal to the repo copy; a second round prints no `backed up …/git/config` and `user.name` is still X
  - migration: HOME with no `~/.gitconfig` and a managed file plus `[user]` and a `[credential "https://github.com"]` block (`helper =`, `helper = !/usr/bin/gh auth git-credential`): `~/.gitconfig` holds both user keys and both helpers in order; `~/.config/git/config` equals the repo copy
  - managed file with no `user.*`/`credential.*` and no `~/.gitconfig`: the script does not abort, `~/.gitconfig` is created empty
  - existing `~/.gitconfig`: its bytes are unchanged
- [ ] 3.3 Manual, for the user on a fresh-install VM (not required for merge): run user.sh, then the README post-install `git config --global` lines and `gh auth login`, re-run user.sh, and confirm `git config --show-origin user.name` points at `~/.gitconfig` and no `git/config.bak-*` appears
