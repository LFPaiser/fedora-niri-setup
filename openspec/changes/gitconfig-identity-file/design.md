# Design: gitconfig-identity-file

## Context

Git reads `$XDG_CONFIG_HOME/git/config` then `~/.gitconfig`; the later value
wins. For `--global` writes it uses `~/.gitconfig`, except when that file is
missing and the XDG file exists. `install_file` in `scripts/user.sh` backs up
and overwrites any destination that differs from the repo copy, and the
dotfiles loop of its `Config files -> ~/.config` step installs
`dotfiles/config/git/config` that way.

## Approach

### `prepare_gitconfig`

Defined next to `install_file`, called once right before
`step "Config files -> ~/.config"`, outside any step header of its own. The
code is `prepare_gitconfig` in `scripts/user.sh`; this section describes what
it does and why.

- Returns at once when `~/.gitconfig` exists. Otherwise it builds the new
  file as `~/.gitconfig.new`, removing any `.new` or `.keys` file a stopped
  run left behind.
- When `~/.config/git/config` exists, it lists that file's `user.*` and
  `credential.*` entries with `git config -z --get-regexp` into
  `~/.gitconfig.keys`, then adds each one to the new file with
  `git config --add`, in order.
- `--get-regexp` exits 1 when nothing matches: a managed file with no
  identity is not an error, and the new file stays empty. Any other exit (a
  malformed file, git missing) stops user.sh with
  `reading <file> failed (git config exit N)`.
- `-z` output is `key\nvalue\0`; a key with no value has no newline. Such a
  key (a bare `useHttpPath`) is an implicit boolean true, so it is copied as
  `true`; copying it as `key =` would make git read it as false. `gh`'s
  empty `helper =` reset line is kept and stays before
  `helper = !gh auth git-credential`, so the credential chain is unchanged.
- Only a complete copy is moved to `~/.gitconfig`. A failing step stops
  user.sh under `set -euo pipefail` before the move and before the dotfiles
  step, so the managed file is not replaced and the next run migrates again.
- Runs only when `~/.gitconfig` is missing, the one case in which `--global`
  writes went to the XDG file; after it runs once the file exists, so it is
  idempotent. When the user later deletes `~/.gitconfig`, the next user.sh run
  recreates it.
- Migrated keys are copied, not removed: the dotfiles step right after
  replaces the managed file and its `.bak-<stamp>` keeps the original.

Checked in a scratch HOME: the managed file plus `[user]` and a
`[credential "https://github.com"]` block with `helper =` and
`helper = !/usr/bin/gh auth git-credential` gives a `~/.gitconfig` with the
same keys in the same order, and `git config --get-all` lists both helpers.
With the third `git config --add` forced to fail, the run stops,
`~/.gitconfig` is not created, the managed file is not replaced, and the next
run migrates every key; a malformed managed file or a missing git also stops
the run without creating `~/.gitconfig`.

### Managed file comment

`dotfiles/config/git/config` header: identity and credentials stay in
`~/.gitconfig`, which scripts/user.sh creates and git reads after this file.

## Decisions

- Fix: user.sh creates `~/.gitconfig` when missing, before the dotfiles step; managed settings stay in `~/.config/git/config` (no `umbra.gitconfig` + `[include]`, which would sit after `[user]` and make managed values override the user's) — user
- Migration: when `~/.gitconfig` is missing and `~/.config/git/config` exists, copy only `user.*` and `credential.*` into `~/.gitconfig` before the dotfiles step; nothing else (keys the repo dropped would otherwise be pinned as user settings) — user
- Verification: stubbed scratch-HOME harness (fresh, re-run, migration, existing `~/.gitconfig`) plus the gate; fresh-VM check optional — user
- The git preparation is one function, `prepare_gitconfig`, so the harness can extract it; README commands unchanged; managed file comment updated — user (confirmed read-back)
