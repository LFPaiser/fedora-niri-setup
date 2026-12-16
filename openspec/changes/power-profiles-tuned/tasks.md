# Tasks: power-profiles-tuned

## 1. system.sh
- [x] 1.1 Remove `tuned-ppd` from the desktop `dnf_install` list (`scripts/system.sh:82`)
- [x] 1.2 Add the `Power profiles: tuned + tuned-ppd` step right after the "Notifications" step, with the comment, `dnf_install tuned tuned-ppd` and `systemctl enable --now tuned tuned-ppd` (design.md)

## 2. Verification
- [x] 2.1 `orca-lc gate` passes; `shellcheck scripts/system.sh` adds no new warnings over main
- [x] 2.2 `grep -c tuned-ppd scripts/system.sh` shows it only in the new step (install line and enable line, plus the comment)
- [ ] 2.3 Manual, for the user after merge: re-run `system.sh` (or `sudo dnf install tuned tuned-ppd && sudo systemctl enable --now tuned tuned-ppd`), then `rpm -q tuned-ppd`, `tuned-adm active` (`virtual-guest` in the VM), `powerprofilesctl list`; `dnf repoquery --installed --qf '%{name} %{reason}\n' tuned-ppd` shows `User`
