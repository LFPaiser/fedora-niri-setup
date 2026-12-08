# osd: a key press never blocks on the wob FIFO

Ticket: FDRN-129 (GitHub issue #129)

## Why

`show()` in `dotfiles/local-bin/osd:10` does `[ -p "$fifo" ] && echo "$1" > "$fifo"`.
Opening a FIFO write-only blocks until a reader exists. `osd daemon`
(`osd:18-20`, `tail -f "$fifo" | wob`) is started once by niri
(`config.kdl:115`, `spawn-sh-at-startup`) and nothing restarts it. When wob
dies, the next write kills `tail` with SIGPIPE, and the FIFO file stays with
no reader. From then on every volume or brightness key press, waybar scroll
or `osd group` call leaves an `osd` process hung forever, and key repeat makes
dozens of them.

Reproduced in a scratch dir: `mkfifo t.fifo; timeout 2 bash -c '[ -p t.fifo ] && echo 50 > t.fifo'`
gives rc=124.

## What Changes

- `show()` opens the FIFO read-write (`3<>"$fifo"`) and writes to that fd.
  On Linux a read-write open of a FIFO never blocks: with a reader the value
  reaches wob as before; with none it lands in a pipe buffer that is
  discarded when the process exits.
- `show()` returns 0 when the FIFO does not exist, as well as when it writes.
- Nothing else changes. `osd daemon`, the niri autostart line, and restarting
  wob after it dies stay as they are and belong to #41.

## Capabilities

### New Capabilities
- `osd`: the key-press commands of `~/.local/bin/osd` change the volume or
  brightness and finish whether or not the wob OSD is running.

## Impact

- `dotfiles/local-bin/osd` only (one function).
- No new dependencies and no new process per key press. The gate
  (shellcheck -S error) covers the script.
- Related: #41 (wob as a systemd socket and service, restart on failure)
  removes the dead-reader state this guards against; this fix stays useful
  while the unit is stopped. #333 (Rust port) absorbs #129 and would replace
  this script.
