# Design: ks-iso-build

## Context

- `oemdrv-ks.iso` (66 KB) holds one file, `/ks.cfg`, under volume label
  `OEMDRV`; Anaconda picks the kickstart up from a volume with that label.
- README §9 (`README.md:318-324`) documents the VM flow: VirtualBox on a
  Windows host, the ISO attached next to the Fedora install ISO, and the
  rebuild command inline.
- `xorriso` is not installed on the dev machine; `7z` is. No CI workflow exists
  in the repo (FDRN-300's branch has none).
- The gate runs `shellcheck -S error` on every tracked shell script, so the new
  script is covered.

## Approach

### `scripts/build-ks-iso.sh`

```text
usage: scripts/build-ks-iso.sh [--check]
```

- `set -euo pipefail`; `root=$(cd "$(dirname "$0")/.." && pwd)`; paths
  `$root/ks/ks.cfg` and `$root/oemdrv-ks.iso`.
- `command -v xorriso` fails → print
  `xorriso not found: install it with 'sudo dnf install xorriso'` to stderr,
  exit 2 (both modes).
- Build (no argument): `mktemp` in `$root` (same filesystem, so the `mv` is
  atomic), `xorriso -as mkisofs -V OEMDRV -J -r -no-pad -o "$tmp"
  "$root/ks/ks.cfg"` (`-no-pad` drops the 300 KiB of trailing padding
  xorriso adds by default, keeping the committed ISO at about 70 KB),
  then run the same comparison as `--check` on the temp ISO; on a mismatch
  print `built ISO does not match ks/ks.cfg` and exit 2, leaving
  `oemdrv-ks.iso` untouched. Only on a match `mv "$tmp" "$root/oemdrv-ks.iso"`.
- Temp files and directories from both modes go on one cleanup list, removed
  by a single `EXIT` trap, interrupts included.
- `--check`: `mktemp -d`, `xorriso -osirrox on -indev "$iso" -extract /ks.cfg
  "$tmpdir/ks.cfg"` (quiet), `cmp -s` against `ks/ks.cfg`. Equal → print
  `oemdrv-ks.iso is up to date`, exit 0. Different → `diff -u` (ISO first,
  repo second); ISO missing or without `/ks.cfg` →
  `oemdrv-ks.iso is missing or holds no /ks.cfg`; either way then
  `rebuild: scripts/build-ks-iso.sh`, exit 1. A missing ISO is reported as
  out of date (exit 1).
- Any other argument → usage on stderr, exit 2.
- Exit codes: 0 ok, 1 out of date, 2 usage / missing dependency / build error.

Joliet (`-J`) and Rock Ridge (`-r`) are kept as in the README command; the
file name inside stays `ks.cfg` at the root.

### README

- §9: replace "then rebuild the ISO, e.g. `xorriso ...`" with "then rebuild the
  ISO with `scripts/build-ks-iso.sh` (needs `xorriso`); `scripts/build-ks-iso.sh
  --check` tells whether the committed ISO matches `ks/ks.cfg`".
- File list (`README.md:~27`): add a `scripts/build-ks-iso.sh` line (VM only).

### OpenSpec init

`openspec init --tools none --no-animation .`, committing only what it adds
under `openspec/` (`config.yaml`, `specs/.gitkeep`, `changes/archive/.gitkeep`),
the same as FDRN-002's task 7.1. Whichever of the two branches merges second
resolves an add/add on identical files.

## Decisions

- Keep `oemdrv-ks.iso` committed, rebuilt with the script, rather than gitignored and built on demand: the consumer is a VirtualBox VM on a Windows host that attaches it from a checkout without xorriso — decided: user (accepted recommendation)
- Drift check lives in the script as `--check` in this ticket; a CI job (or hook) calling it is a follow-up ticket once a GitHub Actions workflow exists — decided: user (accepted recommendation)
- Script shape: `scripts/build-ks-iso.sh`, repo-root-relative, temp file then `mv`, stops with a `sudo dnf install xorriso` hint when xorriso is missing and never installs it; acceptance is a byte-identical ks.cfg inside the ISO, not a byte-identical ISO — decided: user (accepted recommendation)
- `--check` extracts with `xorriso -osirrox` only, no 7z fallback — decided: user (accepted recommendation)
- README §9 points to the script (build and `--check`) instead of the inline command; the file list names the script — decided: user (accepted recommendation)
- Run `openspec init --tools none` in this change, as FDRN-002 does — decided: user (accepted recommendation)
- Exit codes 0 / 1 (out of date) / 2 (usage, missing xorriso, build error), and a missing ISO counts as out of date — decided: propose (detail of the accepted script shape)
