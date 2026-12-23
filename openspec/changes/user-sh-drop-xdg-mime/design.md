# Design: user-sh-drop-xdg-mime

## Context

The dotfiles loop (`scripts/user.sh:84-93`) installs every file under
`dotfiles/config` with `install_file`. If the target already exists and
differs, `install_file` moves it to `.bak-<stamp>`, so after that step
`~/.config/mimeapps.list` always equals the repo copy, and that copy maps
`inode/directory` and `application/x-gnome-saved-search` to `nemo.desktop`.
Nothing else in user.sh writes `mimeapps.list`. The Godot step only registers a
MIME type under `~/.local/share/mime`.

Running the call on a copy of the file changed nothing (checked in the
scratchpad: `XDG_CONFIG_HOME=<copy dir> xdg-mime default ...` then `cmp`, with
`XDG_CURRENT_DESKTOP` empty, niri, GNOME, KDE and X-Cinnamon; xdg-utils 1.2.1).
`xdg-mime query default inode/directory` on that copy returns `nemo.desktop`.

## Approach

Delete the line and put a comment in its place:

```bash
step "Nemo as the default file manager"
# the inode/directory association is in mimeapps.list (installed above)
# apps that ask D-Bus to "show this file in a folder" get Nemo too
...
```

## Decisions

- Remove the `xdg-mime default` line instead of turning it into a check that warns: mimeapps.list is the single source, and a check would only re-test the file the script just installed — propose (delegated: user away)
- Keep the rest of the Nemo step (D-Bus FileManager1 service, gsettings) and its header unchanged; add a one-line comment pointing at mimeapps.list — propose (delegated: user away)
- No migration for a `~/.config/mimeapps.list` an earlier run may have rewritten: the next run's `install_file` backs it up once and installs the repo copy — propose (delegated: user away)
- Proceed although the rewrite does not reproduce with xdg-utils 1.2.1: the call is still redundant and the issue's fix is to remove it — propose (delegated: user away)
- Verification: the gate, a static check that user.sh has no `xdg-mime default`, and a scratch `xdg-mime query` against a copy of the repo file. The post-run `cmp` from the issue's "Done when" is a manual check for the user — propose (delegated: user away)

## Risks

- None known: on every system this script supports, the same association is
  already in the installed file.
