# user.sh: drop the redundant xdg-mime call

Ticket: FDRN-227 (GitHub issue #227)

## Why

The "Nemo as the default file manager" step in `scripts/user.sh` (`:294`) runs
`xdg-mime default nemo.desktop inode/directory application/x-gnome-saved-search`.
Both associations are already in `dotfiles/config/mimeapps.list` (`:40`,
`:171`), which the "Config files -> ~/.config" step installs to
`~/.config/mimeapps.list` just before. The issue reports that the call can
rewrite the file, so the next run's `install_file` comparison fails and leaves a
`.bak`. If that happens, the issue's "Done when" (`cmp dotfiles/config/mimeapps.list
~/.config/mimeapps.list` succeeds after a run) is not met.

With xdg-utils 1.2.1 (Fedora 44), running the call on a copy of the repo's file
left it byte-identical under `XDG_CURRENT_DESKTOP` niri, GNOME, KDE and
X-Cinnamon. So the rewrite does not reproduce today, but the call is still
redundant. It also leaves a second place that sets the association, one that
another xdg-utils backend could use to rewrite the file.

## What Changes

- Remove the `xdg-mime default ...` line from the Nemo step in
  `scripts/user.sh`. Add a one-line comment saying the association comes from
  `mimeapps.list`.
- The rest of the step (D-Bus FileManager1 service, Cinnamon terminal
  gsettings) and its header stay as they are.

## Capabilities

### Modified Capabilities
- `user-setup`: the default file manager association comes only from the
  installed `mimeapps.list`. The capability is not in `openspec/specs/` yet:
  the unarchived change `user-sh-optional-steps` introduces it, so that change
  archives first. The delta here adds a requirement (`## ADDED Requirements`)
  and changes none of its requirements.

## Impact

- `scripts/user.sh` only, one line removed and one comment added.
- Nothing installed changes: the associations are the same, read from the same
  file.
