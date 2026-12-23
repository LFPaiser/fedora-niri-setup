# Tasks: record-pid-identity

## 1. record
- [x] 1.1 `dotfiles/local-bin/record`: `running()` also requires `/proc/<pid>/comm` to read `wf-recorder` (with `{ read -r comm < "/proc/$pid/comm"; } 2>/dev/null`, not `cat`), keeping `kill -0`; add a one-line comment on why (PID reuse after wf-recorder dies). Leave lines 9–11, `stop()`, `start()` and `status` unchanged

## 2. Verify
- [x] 2.1 Run the decoy check from design.md (Verification): `status` prints idle, `stop` returns 1, the decoy is still alive, the state file is gone
- [x] 2.2 Run the Orca gate (`orca-lc gate`)
- [x] 2.3 If a niri session is available, run the desktop check from design.md; otherwise report it as not run (ran in niri 26.04 with the worktree script in place of the key, since the key runs the installed copy: recording shown, `pkill -9 wf-recorder` made `status` idle, the next toggle started a new recording)
- [x] 2.4 `tests/record-pid.sh`: the decoy check as an automated test in the style of `tests/setup-choices.sh` (temp XDG_RUNTIME_DIR, no recording started, bar and desktop calls stubbed), plus a dead PID and a process named wf-recorder
