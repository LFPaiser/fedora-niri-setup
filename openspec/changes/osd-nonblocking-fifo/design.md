# Design: osd-nonblocking-fifo

## Context

`dotfiles/local-bin/osd` is called once per key press (niri binds at
`config.kdl:224-240`, waybar scroll at `modules.jsonc:38-39`). Each command
changes volume or brightness first, then calls `show` with the new level.
`show` is the only writer of `$XDG_RUNTIME_DIR/wob.sock`; `osd daemon`
(`tail -f "$fifo" | wob`) is the only reader.

States of the FIFO when a key is pressed:

| State | Today | After |
|---|---|---|
| no FIFO file | skipped | skipped |
| `tail` and wob alive | written, bar shows | same |
| wob dead, `tail` alive | written; `tail` gets SIGPIPE and exits | same |
| no reader | open blocks forever | written to a buffer nobody reads, discarded on exit |
| `tail` alive, wob stuck (not reading) | blocks once the buffers fill | same (see Limits) |

## Approach

```bash
show() { [ -p "$fifo" ] || return 0; echo "$1" 3<>"$fifo" >&3; }
```

Any equivalent form is fine (e.g. `{ echo "$1" >&3; } 3<>"$fifo"`) as long as
the open is `O_RDWR` and fd 3 closes with the command.

- Linux `fifo(7)`: opening a FIFO for read and write succeeds in both blocking
  and non-blocking mode, because the opener counts as its own reader. So the
  open never waits for wob, and the write of a few bytes goes into the pipe
  buffer.
- With `tail` reading, the value reaches it as with a write-only open. In a
  scratch dir with `tail -f t.fifo` as reader, 10 writes 40 ms apart (key-repeat
  rate) and 10 back to back delivered `1 … 10` in order with both forms.
- With no reader, 20 read-write writes took 0.15 s in total, all rc=0, and
  left no process behind.
- `|| return 0`: today `show` returns 1 when the FIFO is missing, which makes
  the whole command exit 1. Nothing reads that status (niri `spawn-sh`, waybar
  `on-scroll`), but a key press that changed the volume is not a failure.

## Limits

- If `tail` is alive but wob stops reading, wob's stdin pipe and then the FIFO
  fill (64 KiB each, a few bytes per press: thousands of presses) and the
  write blocks again. Not guarded: it needs a stuck wob, not a dead one, and a
  `timeout` wrapper brings back an extra process per press.
- The OSD stays dead after wob dies until `osd daemon` is run again or the
  session restarts; restarting it is #41.

## Decisions

- Write approach: open the FIFO read-write (`3<>"$fifo"`) and write to that fd; no `timeout` wrapper, no dependency on the #41 socket unit — user
- Scope: only stop the hangs; restarting or self-healing wob stays with #41 (systemd `Restart=on-failure`) — user
- Stuck-but-alive wob (full pipe buffers) is not guarded; documented under Limits — user
- Verification: apply checks a copy of `osd` pointed at a scratch FIFO, with and without a `tail -f` reader; the user does the real 20-key-press check with wob killed by hand — user
