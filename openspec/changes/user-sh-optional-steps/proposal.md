# user.sh: optional downloads no longer abort before services are enabled

Ticket: FDRN-002 (GitHub issue #2)

## Why

`scripts/user.sh` runs with `set -euo pipefail`. Every network step (font download,
awww build, Waypaper pip install, mise, fisher, uosc/thumbfast, herdr, fastfetch,
satty, Claude Code installer, Orca clone + install.sh) runs before the
"Session services" step, so one failed download stops the script before
waybar, the notification daemon, swayidle and cliphist are enabled and before
`niri validate` runs. A fresh install on a flaky network ends with a bare niri
session and no hint of what to re-run.

## What Changes

- Move "Session services (systemd --user)" and "Check niri config" to run right
  after the "Config files -> ~/.config" step, before any network step. The
  units they enable are all in place by then (Fedora packages from system.sh,
  ours from the dotfiles step).
- Add a `try <name> <cmd...>` helper. It runs the command in a subshell with
  `set -e` active, records `<name>` when it fails, and lets the script go on.
- Wrap every optional, network-dependent step (and `niri validate`) in `try`,
  each as a small function so a failure partway through stops that step only.
  The ad-hoc `|| echo` fallbacks of fisher and extra cursors become `try` too.
- Move the `DBUS_SESSION_BUS_ADDRESS` fallback export up with the
  session-services step.
- At the end, a `report_failed` function prints the failed step names and the
  re-run command (absolute `scripts/user.sh` path with the same arguments,
  shell-quoted), then exits 1.
  With no failures the output and exit status are as today.
- Fix the font and thumbfast steps so a failed download does not leave
  behind what the re-run reads as installed (empty font directory, partial
  thumbfast.lua).
- Failed steps clean up their temporary files, and a failure anywhere in a
  wrapped step stops it (fastfetch's `mv ... && rm` is split).

- `setup.sh` no longer stops silently on a failing system.sh or user.sh: its
  final output reports what ran and what didn't during the install (each
  user.sh step that ran, each failed step, where user.sh stopped if it
  aborted, whether system.sh completed), then "All done" only when everything
  succeeded. user.sh passes its steps to setup.sh through a status file
  named by the `SETUP_STATUS` environment variable.

## Capabilities

### New Capabilities
- `user-setup`: user.sh finishes every local step and enables session services
  even when optional downloads fail, and reports the failures.

## Impact

- `scripts/user.sh` and `setup.sh`. `scripts/system.sh` is unchanged and is
  reported as one unit.
- No new dependencies; the gate (shellcheck -S error) covers the script.
