# Design: gitconfig-identity-file

## Context

Git reads `$XDG_CONFIG_HOME/git/config` then `~/.gitconfig`; the later value
wins. For `--global` writes it uses `~/.gitconfig`, except when that file is
missing and the XDG file exists. `install_file` (`scripts/user.sh:24-31`)
backs up and overwrites any destination that differs from the repo copy, and
the dotfiles loop (`:36-47`) installs `dotfiles/config/git/config` that way.

## Approach

### `prepare_gitconfig`

Defined next to `install_file`, called once right before
`step "Config files -> ~/.config"`, outside any step header of its own:

```bash
prepare_gitconfig() { # ~/.gitconfig takes --global writes; rescue what landed in the managed file
    local xdg=$HOME/.config/git/config entry key value
    [ -e "$HOME/.gitconfig" ] && return 0
    touch "$HOME/.gitconfig"
    [ -f "$xdg" ] || return 0
    # -z prints each entry as key\nvalue\0; a valueless key (bare `useHttpPath`,
    # implicit true) has no \n, so it is copied as true, while `helper =` stays
    # empty. --get-regexp exits 1 on no match: `|| true` keeps pipefail quiet.
    { git config --file "$xdg" -z --get-regexp '^(user|credential)\.' || true; } |
        while IFS= read -r -d '' entry; do
            key=${entry%%$'\n'*}; value=${entry#*$'\n'}
            [ "$value" = "$entry" ] && value=true
            git config --file "$HOME/.gitconfig" --add "$key" "$value"
        done
}
```

- `-z` output is `key\nvalue\0`; a key with no value has no newline, hence
  the `[ "$value" = "$entry" ]` case. Such a key (a bare `useHttpPath`) is an
  implicit boolean true, so it is copied as `true`; copying it as `key =`
  would make git read it as false. `gh`'s empty `helper =` reset line is kept
  and stays before `helper = !gh auth git-credential`, so the credential chain
  is unchanged.
- `--get-regexp` exits 1 when nothing matches; in a pipe under `pipefail`
  that would abort user.sh, so the `git config` side carries `|| true`: a
  managed file with no identity is not an error.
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

### Managed file comment

`dotfiles/config/git/config` header: identity and credentials stay in
`~/.gitconfig`, which scripts/user.sh creates and git reads after this file.

## Decisions

- Fix: user.sh creates `~/.gitconfig` when missing, before the dotfiles step; managed settings stay in `~/.config/git/config` (no `umbra.gitconfig` + `[include]`, which would sit after `[user]` and make managed values override the user's) — user
- Migration: when `~/.gitconfig` is missing and `~/.config/git/config` exists, copy only `user.*` and `credential.*` into `~/.gitconfig` before the dotfiles step; nothing else (keys the repo dropped would otherwise be pinned as user settings) — user
- Verification: stubbed scratch-HOME harness (fresh, re-run, migration, existing `~/.gitconfig`) plus the gate; fresh-VM check optional — user
- The git preparation is one function, `prepare_gitconfig`, so the harness can extract it; README commands unchanged; managed file comment updated — user (confirmed read-back)
