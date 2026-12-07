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
- At the end, when anything failed, print the failed step names and the
  re-run command (`scripts/user.sh` with the same arguments), then exit 1.
  With no failures the output and exit status are as today.
- Fix the font step so a failed download does not leave an empty font
  directory that makes the re-run skip the download.

## Capabilities

### New Capabilities
- `user-setup`: user.sh finishes every local step and enables session services
  even when optional downloads fail, and reports the failures.

## Impact

- `scripts/user.sh` only. `setup.sh` is unchanged: it still stops after a
  non-zero user.sh, which now happens only after everything ran and the
  summary was printed.
- No new dependencies; the gate (shellcheck -S error) covers the script.
