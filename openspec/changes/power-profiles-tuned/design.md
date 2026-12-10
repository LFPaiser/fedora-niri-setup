# Design: power-profiles-tuned

## Context

- `scripts/system.sh:80-85` is the "Desktop" step; `tuned-ppd` sits at the end
  of line 82. `dnf_install` is `dnf -y install --skip-unavailable "$@"`.
- `/usr/lib/systemd/system-preset/` on Fedora 44 has `enable tuned.service` and
  `enable tuned-ppd.service`, so the RPM scriptlets enable both on install.
- `tuned-ppd` provides `ppd-service` (the D-Bus API of power-profiles-daemon,
  used by `powerprofilesctl` and waybar's `power-profiles-daemon` module).
  `power-profiles-daemon` is not installed and nothing in the repo installs it.
- `system.sh` enables session-facing units without `--now` (`greetd`,
  `umbra-vtrgb`) and already starts others with it (`switcheroo-control` in the
  GPU step); `tuned` does not touch the session, so starting it during the run
  is safe, as with `switcheroo-control`.

## Approach

Right after the "Notifications" step (so it stays next to the desktop
packages), add:

```bash
step "Power profiles: tuned + tuned-ppd"
# tuned-ppd serves the power-profiles-daemon API (powerprofilesctl, waybar).
# Installed by name: it came in as a GNOME dependency once and `dnf remove gdm`
# cleaned it up. Fedora's presets enable both units on install; enabling them
# here keeps them on if a preset or a hand change says otherwise. In a VM tuned
# picks the virtual-guest profile by itself.
dnf_install tuned tuned-ppd
systemctl enable --now tuned tuned-ppd
```

and drop `tuned-ppd` from the desktop list at `:82`.

## Decisions

- The "every package in system.sh is installed" assertion is out of scope; it belongs to #278 (`scripts/doctor.sh`) — decided: user
- The waybar power-profile module is out of scope (TODO `Perfis de energia`, CANDIDATOS.md) — decided: user
- `tuned-ppd` moves to its own step `Power profiles: tuned + tuned-ppd` with `dnf_install tuned tuned-ppd` and an explanatory comment — decided: user
- Enable with `systemctl enable --now tuned tuned-ppd`, so the acceptance checks pass without a reboot — decided: user
- The change is script-only; repairing this VM (re-run `system.sh`, check `rpm -q tuned-ppd`, `tuned-adm active`, `powerprofilesctl list`) is a manual task for the user — decided: user

## Risks

- `enable --now` fails the script (`set -e`) if `--skip-unavailable` skipped the
  packages (repo offline). Acceptable: the step that just installed them is the
  one failing, and the message names the unit.
