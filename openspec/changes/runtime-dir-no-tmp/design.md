# Design: runtime-dir-no-tmp

## Context

- On main at 45efd0f, `grep -rn ':-/tmp' dotfiles/ scripts/` finds three
  lines:
  - `dotfiles/local-bin/osd:8`: `fifo="${XDG_RUNTIME_DIR:-/tmp}/wob.sock"`.
    The `daemon` subcommand runs `rm -f` and then `mkfifo` on it; the other
    subcommands write to it through `show()`.
  - `dotfiles/local-bin/record:9`: `state="${XDG_RUNTIME_DIR:-/tmp}/record"`.
    It is written at `:85`, read at `:51`, `:56` and `:94`, and removed with
    `rm -f`.
  - `dotfiles/config/waybar/scripts/weather.sh:25`:
    `state="${XDG_RUNTIME_DIR:-/tmp}/waybar-weather-provider"`. It is read at
    `:26` and written by `next`.
- Callers: niri `spawn-sh-at-startup` and keybinds (`osd`, `record`), and
  waybar custom modules (`record status`, `weather.sh`). niri and waybar run
  inside the logind user session, which always sets `XDG_RUNTIME_DIR`.
- `osd` and `record` are bash; `weather.sh` is `#!/bin/sh`, and on this
  machine `/bin/sh` is a symlink to bash, so all three run under bash and no
  separate POSIX sh was checked. POSIX requires a non-interactive shell to
  exit when `${VAR:?word}` fails, so the refusal does not depend on bash.
  Under bash, a failed `${VAR:?word}` inside an assignment prints
  `<script>: line N: VAR: word` to stderr and exits before running the next
  command. This was checked by running each script with `XDG_RUNTIME_DIR`
  unset and with it empty: each prints the message and exits with status 1.
  (The same expansion under `bash -c` exits 127 instead; the scripts are
  never run that way, and the spec only requires a non-zero status.)

## Goals / Non-Goals

Goals: no runtime file in `/tmp`. Without `XDG_RUNTIME_DIR`, each script
exits with a message before it touches audio, brightness, the recorder or
the state file.

Non-goals:
- Falling back to `/run/user/$(id -u)`.
- Checking the ownership or mode of `XDG_RUNTIME_DIR`.
- Symlink checks on the files.
- The record PID check (#382).

## Design

Each line changes from `:-/tmp` to `:?` with the same message:

```sh
fifo="${XDG_RUNTIME_DIR:?not set (no login session); refusing to fall back to /tmp}/wob.sock"
state="${XDG_RUNTIME_DIR:?not set (no login session); refusing to fall back to /tmp}/record"     # holds: pid start-epoch file
state="${XDG_RUNTIME_DIR:?not set (no login session); refusing to fall back to /tmp}/waybar-weather-provider"
```

- The assignment is already the first statement after the comments in
  `osd`, and the first command after `set -u` in `record`. So the refusal
  comes before any `wpctl`, `brightnessctl`, `wf-recorder` or file
  operation.
- In `weather.sh` the line sits after the defaults and the optional
  `weather.local` source, but before anything reads or writes state or
  calls the network. The script exits there, so waybar gets no JSON and
  shows the module empty. That only happens outside a session, where there
  is no bar anyway.
- `weather.sh`'s `mkdir -p "$(dirname "$state")"` stays. The directory is
  now always `XDG_RUNTIME_DIR`, which logind creates, so the line does
  nothing. It is kept on purpose: removing it is outside this fix and
  changes no behaviour.

## Verification

- `grep -rn ':-/tmp' dotfiles/ scripts/` prints nothing.
- `env -u XDG_RUNTIME_DIR dotfiles/local-bin/osd volume-up` exits non-zero
  and prints the message. Check the volume before and after with
  `wpctl get-volume @DEFAULT_AUDIO_SINK@`: it must not change, and no
  `/tmp/wob.sock` may appear.
- `env -u XDG_RUNTIME_DIR dotfiles/local-bin/record status` and
  `env -u XDG_RUNTIME_DIR sh dotfiles/config/waybar/scripts/weather.sh next`
  exit non-zero with the message, and create no `/tmp/record` and no
  `/tmp/waybar-weather-provider`.
- With `XDG_RUNTIME_DIR` set (the normal session): `record status` prints
  its idle JSON, and `osd volume-up` followed by `osd volume-down` still
  changes the volume and shows the bar.
- `orca-lc gate` (shellcheck) passes.

## Decisions

- Refuse to run without `XDG_RUNTIME_DIR`, with no `/run/user/$(id -u)` fallback. The issue's Done-when expects `osd volume-up` to exit with a message, and every real caller has the variable set. — decided: propose (delegated: user away)
- Also fix `dotfiles/config/waybar/scripts/weather.sh:25`, which has the same pattern. The issue asks to grep for the same pattern, and its Done-when grep covers `dotfiles/`. — decided: propose (delegated: user away)
- Use the inline `${XDG_RUNTIME_DIR:?msg}` in each existing assignment rather than a separate guard line or a shared helper. That is one line per script, and the scripts share no library. — decided: propose (delegated: user away)
- Message `not set (no login session); refusing to fall back to /tmp`, the same in all three scripts. — decided: propose (delegated: user away)
- `weather.sh` refuses like the other two instead of falling back to the default provider without state. That keeps one rule for all three, and the bar always has the variable. — decided: propose (delegated: user away)
- No checks on the directory when the variable is set (ownership, mode, symlinked files), and the redundant `mkdir -p` in `weather.sh` stays. Both are outside the issue's scope. — decided: propose (delegated: user away)
- Verify by hand, as in Verification. No new test file: test edits are locked and the repo has no test harness for `local-bin`. — decided: propose (delegated: user away)
