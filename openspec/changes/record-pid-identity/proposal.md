# record: confirm the stored PID is still wf-recorder before signalling it

Ticket: FDRN-382 (GitHub issue #382)

## Why

`dotfiles/local-bin/record` decides that a recording is running from the PID
in its state file alone: `running()` (`:12`) is `kill -0 "$pid"`. If
wf-recorder dies on its own (encoder error, output unplugged, crash, `pkill
-9`), the state file stays. Once the kernel hands that PID to another process
of the user, `record status` shows "Gravando" for it, and the next Super+Alt+R
sends SIGINT to that unrelated process (`:18`) and waits for it to exit.

## What Changes

- `running()` also requires the process at the stored PID to be named
  `wf-recorder` (`/proc/<pid>/comm`). A live PID that belongs to anything else
  counts as not running.
- Nothing else changes: when `running()` is false, `stop()` already removes the
  state file without signalling (`:16`) and the key press then starts a new
  recording; `record status` already reports idle.
- The state file format and the line that names it (`:9`) are untouched.

## Capabilities

### New Capabilities

- `screen-recording`: when `record` treats a recording as running, and what it
  may signal.

### Modified Capabilities

None.

## Impact

- Changed: `dotfiles/local-bin/record` (`running()` only).
- New: `openspec/changes/record-pid-identity/`.
- Draft PR #403 (FDRN-383) changes `record:9`; this change leaves `:9`–`:11`
  alone so the two merge without conflict.
- Out of scope: the unbounded wait after SIGINT (#133), the runtime directory
  (FDRN-383).
