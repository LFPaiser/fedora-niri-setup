# Never fall back to /tmp for session runtime files

Ticket: FDRN-383 (GitHub issue #383)

## Why

Three session scripts keep a runtime file under `${XDG_RUNTIME_DIR:-/tmp}`.
When `XDG_RUNTIME_DIR` is unset (a `sudo -i` shell, cron, SSH without a
logind session, a systemd unit that does not pass it through) they use a
fixed name in world-writable `/tmp`. Another local user, or a sandboxed
process with `/tmp` access, can plant a symlink there first. The script then
writes to, or truncates, the file the symlink points to with the user's
permissions, or reads a forged PID from it and signals that process (see
#382).

## What Changes

The `/tmp` fallback goes from all three scripts. Each one now exits with a
message, before doing anything else, when `XDG_RUNTIME_DIR` is unset or
empty:

- `dotfiles/local-bin/osd:8`: `fifo` (the wob FIFO).
- `dotfiles/local-bin/record:9`: `state` (pid, start time, file name).
- `dotfiles/config/waybar/scripts/weather.sh:25`: `state` (the chosen weather
  provider). The issue's "grep the other scripts" turned this one up.

Callers inside the niri session (keybinds, `spawn-sh-at-startup`, waybar)
always have `XDG_RUNTIME_DIR` set, so nothing changes for them.

## Capabilities

### New Capabilities

- `session-runtime-files`: where the session scripts keep their runtime
  files, and what they do when there is no session runtime directory.

### Modified Capabilities

None.

## Impact

- Three one-line edits, one in each script. No new files outside this change.
- Running `osd`, `record` or `weather.sh` without `XDG_RUNTIME_DIR` now fails
  with a message instead of quietly using `/tmp`.
- Out of scope: the record PID check (#382), the Rust ports of these tools
  (#333, #337, #338), and checks on the directory when `XDG_RUNTIME_DIR`
  is set.
