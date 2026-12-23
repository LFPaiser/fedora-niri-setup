# CI: every package system.sh installs resolves on Fedora

Ticket: FDRN-304 (GitHub issue #304)

## Why

`scripts/system.sh:40` installs with `dnf -y install --skip-unavailable`. A
typo, a renamed package, or a package Fedora drops in a new release is
skipped without a word, and the feature it brought is quietly missing.
This has already happened once (commit "system.sh: restore nemo-fileroller
(lost in the kitty-fallback merge)"). The swaps (`dnf -y swap … || true`)
hide failures the same way. On Fedora 44 today,
`mesa-vdpau-drivers-freeworld` (system.sh:166 at 81e3813) does not resolve, and the
AMD swap does nothing on every install without telling anyone. Neither
does `nvidia-vaapi-driver` (system.sh:170 at 81e3813), which RPM Fusion now ships as
`libva-nvidia-driver`; NVIDIA installs skip it without a word.

## What Changes

- Every package name system.sh can install moves out of the script into
  `scripts/packages/`, one file per step or condition, one name per line.
  Group ids go in `groups.txt` and swap pairs in `*-swaps.txt` files.
  system.sh reads the files. What it installs, and when, does not change:
  `--skip-unavailable` and the `|| true` on swaps stay.
- New `ci/packages.sh` checks that every name in those files resolves
  (`dnf repoquery --whatprovides`, `dnf group info` for groups, the target
  of each swap) on the Fedora it runs on, with the same repos system.sh
  enables (RPM Fusion free and nonfree, the scottames/ghostty COPR, VS Code).
  It lists every unresolved name with its file and line, then exits 1.
- New `.github/workflows/packages.yml` runs it in a `fedora:<version>`
  container:
  - on push and pull request when the package files, system.sh, the
    script or the workflow change: Fedora 44;
  - weekly (Monday 06:00 UTC): Fedora 44 and rawhide. A scheduled failure
    opens or updates one GitHub issue per Fedora version, in the repo's
    issue format, and the next green scheduled run closes it.
- `check.yml` and the review gate do not change.
- `mesa-vdpau-drivers mesa-vdpau-drivers-freeworld` stays in the AMD swap
  list, and `nvidia-vaapi-driver` stays in the NVIDIA list (RPM Fusion now
  ships it as `libva-nvidia-driver`). The check starts red on those two
  names until follow-ups #397 (replace or drop the mesa-vdpau pair) and
  #399 (rename to `libva-nvidia-driver`) land. Pull requests stay
  mergeable: the ruleset on `main` requires only the `review-gate` status.

## Capabilities

### New Capabilities

- `package-check`: where system.sh's package names live, what the check
  verifies and against which repos and Fedora versions, when it runs, how it
  reports a failure, and the issue a scheduled failure files.

### Modified Capabilities

None.

## Impact

- New: `scripts/packages/*.txt`, `scripts/packages/read.sh` (the reader
  system.sh and the check share), `ci/packages.sh`,
  `ci/packages-report.sh` (the scheduled issue step),
  `.github/workflows/packages.yml`, `tests/packages.sh`,
  `openspec/changes/ci-package-check/`.
- Changed: `scripts/system.sh` (package names replaced by reads of the
  files; behaviour unchanged), `README.md` (layout block).
- The workflow's scheduled job needs `issues: write`. Only the reporting
  job gets it.
- Out of scope (follow-ups): `ks/ks.cfg`'s `%packages --ignoremissing`
  list (#395), the Flatpak app IDs (#396), the replacement for
  `mesa-vdpau-drivers-freeworld` (#397), `.github/labels.yml`'s `area:ci`
  against the `area:repo-ci` the issues use (#398), and the rename of
  `nvidia-vaapi-driver` to `libva-nvidia-driver` (#399).
