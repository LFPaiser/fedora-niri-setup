# Design: record-pid-identity

## Context

On main at 45efd0f, `dotfiles/local-bin/record`:

- `:9` `state="${XDG_RUNTIME_DIR:-/tmp}/record"`, one line `pid start-epoch
  file` written by `start()` (`:46`) about 0.3 s after `wf-recorder … &`, so
  the child has already exec'd and its `comm` is `wf-recorder`.
- `:12` `running()` reads the PID and runs `kill -0`.
- `:15-20` `stop()`: `running || { rm -f "$state"; return 1; }`, then
  `kill -INT "$pid"` and an unbounded `kill -0` loop (#133).
- `:53-56` `status` prints the recording timer when `running`, idle otherwise.
- waybar runs `record status` every second (`modules.jsonc` `custom/recording`,
  `interval: 1`, `signal: 11`), so the bar follows `running()` within a second.

The issue's Done-when (`pkill -9 wf-recorder`, then idle bar and a fresh
recording on the next key) already holds on main as long as the PID is not
reused, since `kill -0` fails on a dead PID. The bug is PID reuse; the check
must make a reused PID count as not running.

Draft PR #403 (FDRN-383) edits `record:9` only (refuse without
`XDG_RUNTIME_DIR`). Leaving `:9`–`:11` alone keeps both changes mergeable in
either order.

## Goals / Non-Goals

Goals:
- `record` never signals, and never reports as recording, a process that is
  not wf-recorder.
- A stale state file is removed on the next key press, as today.

Non-Goals:
- Bounding the wait after SIGINT (#133).
- The runtime directory / `/tmp` fallback (FDRN-383, PR #403).
- Telling apart two wf-recorder processes (see Decisions).

## Design

`running()` becomes, in substance:

```bash
running() {
    [ -f "$state" ] && read -r pid _ _ < "$state" &&
        { read -r comm < "/proc/$pid/comm"; } 2>/dev/null && [ "$comm" = wf-recorder ] &&
        kill -0 "$pid" 2>/dev/null
}
```

- `read` from `/proc/<pid>/comm` avoids a `cat` subprocess on a path waybar
  runs every second. A missing PID, an empty or non-numeric field, or a dead
  process makes the redirection fail, so `running` is false. The braces are
  needed: `read … < file 2>/dev/null` applies the redirections left to right
  and prints the "No such file" error to waybar's stderr (checked under bash).
- Right after `wf-recorder … &` the child's `comm` is still `bash` until it
  execs (checked); `start()` writes the state file after its 0.3 s sleep, so
  the first `running()` sees `wf-recorder`. `start()` is unchanged.
- `kill -0` stays so "running" still means "a process this user can signal".
- `stop()` and `status` are unchanged: both already act on `running()`, and
  `stop()` already deletes the state file without signalling when it is false.
- A comment on `running()` says why the name is checked (PID reuse after
  wf-recorder dies without `record` noticing).

## Verification

Without recording the screen, with a scratch runtime dir:

```bash
export XDG_RUNTIME_DIR=$(mktemp -d)
sleep 300 & decoy=$!
echo "$decoy $(date +%s) /nonexistent.mp4" > "$XDG_RUNTIME_DIR/record"
dotfiles/local-bin/record status   # idle JSON ("class":"idle")
dotfiles/local-bin/record stop; echo $?   # 1
kill -0 "$decoy" && echo decoy alive      # decoy alive
test -e "$XDG_RUNTIME_DIR/record" || echo state removed
kill "$decoy"
```

And `shellcheck -S error` through `orca-lc gate`.

On the desktop, if a session is available (otherwise reported as not run):
start a recording with Super+Alt+R, `pkill -9 wf-recorder`, see the bar go
idle within a second, press Super+Alt+R again and see a new recording start.

## Decisions

- Identify the process by name only (`/proc/<pid>/comm` = `wf-recorder`), not also by start time (field 22 of `/proc/<pid>/stat`): the name check alone meets Done-when; storing a start time changes the state file format, whose comment line `:9` PR #403 also edits, and a recording in progress during the upgrade would be read as stale and orphaned. Remaining gap: another wf-recorder landing on the reused PID would get SIGINT, which only ends that recording cleanly — decided: propose (delegated: user away)
- The stale state file is removed only by `stop()` (next key press), as today; `record status` stays read-only — decided: propose (delegated: user away)
- Keep `kill -0` after the name check, so running still means signallable by this user — decided: propose (delegated: user away)
- The unbounded wait (#133) stays out: Done-when does not need it once only wf-recorder is signalled — decided: propose (delegated: user away)
- Do not touch `record:9`–`:11`, so PR #403 merges cleanly — decided: propose (delegated: user away)
- Add a `screen-recording` capability spec for the identity rule — decided: propose (delegated: user away)

## Risks

- A wf-recorder started by hand at the reused PID would be stopped by the next
  Super+Alt+R. Accepted above; start-time matching closes it if wanted later.
