# ks: rebuild oemdrv-ks.iso from ks/ks.cfg with one script

Ticket: FDRN-034 (GitHub issue #34)

## Why

The test VM's unattended install reads its kickstart from `oemdrv-ks.iso`
(volume label `OEMDRV`), not from `ks/ks.cfg`. The ISO was last built on
2026-11-12 (0c6f87f); `ks/ks.cfg` changed in four later commits (last f4ffde3).
Extracting the committed ISO and diffing its `ks.cfg` against `ks/ks.cfg` shows
`alacritty`/`mako`/`loupe` where the repo has `kitty`/`SwayNotificationCenter`/
`gwenview`, and `wtype` and `qalculate` missing. A VM installed today does not
match the repo. The only rebuild instruction is an inline `xorriso` command in
README §9, easy to forget and with nothing that notices the drift.

## What Changes

- Add `scripts/build-ks-iso.sh`:
  - no argument: build `oemdrv-ks.iso` at the repo root from `ks/ks.cfg`
    (`xorriso -as mkisofs -V OEMDRV -J -r`), through a temp file moved into place;
  - `--check`: extract `ks.cfg` from the committed ISO with `xorriso -osirrox`
    and compare it byte for byte with `ks/ks.cfg`; exit 0 when equal, 1 with a
    diff and the rebuild command when not;
  - works from any directory (resolves the repo root from its own path);
  - exits with an install hint (`sudo dnf install xorriso`) when `xorriso` is
    missing; it never installs packages.
- Rebuild and commit `oemdrv-ks.iso` with the script; it stays committed so a
  Windows VirtualBox host can attach it straight from a checkout.
- README: §9 names the script (build and `--check`) instead of the inline
  `xorriso` command; the file list at the top lists the script.
- Initialise OpenSpec for the repo (`openspec init --tools none`), as FDRN-002
  does.

## Out of scope

- A CI job or git hook running `--check` (follow-up ticket, once a GitHub
  Actions workflow exists).
- A byte-identical ISO across rebuilds (timestamps differ; the bar is the
  `ks.cfg` inside it).
- Any change to `ks/ks.cfg` itself.

## Impact

- New: `scripts/build-ks-iso.sh` (covered by the gate's shellcheck).
- Changed: `oemdrv-ks.iso` (binary, in `reviewExcludes`), `README.md`.
- New dependency for whoever rebuilds or checks the ISO: `xorriso` (Fedora
  package, not installed by `setup.sh`).
