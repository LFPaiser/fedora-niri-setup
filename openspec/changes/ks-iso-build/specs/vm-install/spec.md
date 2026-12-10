## ADDED Requirements

### Requirement: The kickstart ISO is built from ks/ks.cfg by one script
The repository SHALL provide `scripts/build-ks-iso.sh`, which builds
`oemdrv-ks.iso` at the repo root from `ks/ks.cfg` with volume label `OEMDRV`,
from any working directory, and the committed `oemdrv-ks.iso` SHALL contain a
`ks.cfg` byte-identical to `ks/ks.cfg`.

#### Scenario: Rebuild after editing the kickstart
- **WHEN** `ks/ks.cfg` changed and the user runs `scripts/build-ks-iso.sh`
- **THEN** `oemdrv-ks.iso` is replaced by an ISO labelled `OEMDRV` whose `/ks.cfg` is byte-identical to `ks/ks.cfg`
- **AND** the script exits 0

#### Scenario: xorriso missing
- **WHEN** `xorriso` is not on PATH
- **THEN** the script prints how to install it, leaves `oemdrv-ks.iso` unchanged and exits 2

### Requirement: The script reports ISO drift
`scripts/build-ks-iso.sh --check` SHALL compare the `ks.cfg` inside the
committed ISO with `ks/ks.cfg` and exit 0 when they are byte-identical and 1
otherwise, printing the differences (or that the ISO is missing or holds no
`ks.cfg`) and the rebuild command.

#### Scenario: ISO up to date
- **WHEN** the ISO's `ks.cfg` equals `ks/ks.cfg`
- **THEN** `--check` exits 0

#### Scenario: ISO stale
- **WHEN** `ks/ks.cfg` changed after the ISO was built
- **THEN** `--check` prints a diff and `scripts/build-ks-iso.sh`, and exits 1

### Requirement: The README names the script
README §9 SHALL document `scripts/build-ks-iso.sh` and its `--check` mode as
the way to rebuild and verify the ISO, with no separate inline `xorriso` command.

#### Scenario: Reader edits ks.cfg
- **WHEN** a reader follows §9 after editing `ks/ks.cfg`
- **THEN** the README points them to `scripts/build-ks-iso.sh`
