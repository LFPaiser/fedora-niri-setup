## ADDED Requirements

### Requirement: system.sh installs and enables tuned-ppd

`scripts/system.sh` SHALL install `tuned` and `tuned-ppd` by name in a dedicated
"Power profiles" step and SHALL enable and start `tuned.service` and
`tuned-ppd.service`.

#### Scenario: fresh or repeated run

- **WHEN** `scripts/system.sh` completes
- **THEN** `rpm -q tuned tuned-ppd` succeeds
- **AND** `systemctl is-enabled tuned tuned-ppd` and `systemctl is-active tuned tuned-ppd` report enabled and active
- **AND** `tuned-adm active` prints a profile (`virtual-guest` in a VM)
- **AND** `powerprofilesctl list` lists the profiles

#### Scenario: packages recorded as user-installed

- **WHEN** `scripts/system.sh` has run
- **THEN** dnf records `tuned-ppd` as user-installed, so removing another package does not clean it up as an unneeded dependency
