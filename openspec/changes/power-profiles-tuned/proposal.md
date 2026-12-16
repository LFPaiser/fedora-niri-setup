# system.sh: install and enable tuned-ppd in its own step

Ticket: FDRN-249 (GitHub issue #249)

## Why

`tuned-ppd` is in the desktop package list (`scripts/system.sh:82`), but it is
not installed on the VM, and nothing in `system.sh` enables `tuned`/`tuned-ppd`.
Power profiles (TODO `Perfis de energia`, a future `power-profiles-daemon`
waybar module) have no daemon to talk to.

History (`dnf history`): the first `system.sh` run (transaction 4, 2026-10-17)
did not list `tuned-ppd`; it came in as a dependency of the GNOME stack. The
hand-run `dnf -y remove gdm` (transaction 17, 2026-10-20) removed `tuned` and
`tuned-ppd` as unneeded dependencies (reason "Clean"). `tuned-ppd` was added to
the desktop list later, and `system.sh` has not run since.

## What Changes

- Move `tuned-ppd` out of the desktop `dnf_install` list into its own step,
  `Power profiles: tuned + tuned-ppd`, which installs `tuned tuned-ppd` by name
  (so dnf records them as user-installed and a later removal of some other
  package cannot clean them up) and runs `systemctl enable --now tuned tuned-ppd`.
- A comment in the step explains why: removed with gdm once, and Fedora's
  presets already enable both units on install; the explicit enable keeps them
  on if a preset or a hand change says otherwise.

## Out of scope

- The post-install check that every package named in `system.sh` is installed:
  #278 (`scripts/doctor.sh`).
- A waybar power-profile module: TODO `Perfis de energia` /
  `dotfiles/config/waybar/CANDIDATOS.md`.
- Repairing the live VM: the user re-runs `system.sh` after merge (manual task).

## Impact

- `scripts/system.sh` only.
