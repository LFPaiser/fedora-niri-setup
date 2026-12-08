# Tasks: ks-iso-build

## 1. OpenSpec
- [x] 1.1 Run `openspec init --tools none --no-animation .` at the repo root; commit only what it adds under `openspec/` (`config.yaml`, `specs/.gitkeep`, `changes/archive/.gitkeep`)
- [x] 1.2 `openspec validate ks-iso-build --strict` passes

## 2. Script
- [x] 2.1 Add executable `scripts/build-ks-iso.sh` per design.md: build mode (temp file, self-check on the temp ISO, `mv` into place only on a match; one `EXIT` trap over a cleanup list), `--check` mode (`xorriso -osirrox` extract + `cmp`, `diff -u` and rebuild hint on mismatch), missing-xorriso hint, usage, exit codes 0/1/2
- [x] 2.2 `shellcheck` on the script is clean (the gate runs `-S error`; aim for no warnings)

## 3. Rebuild
- [x] 3.1 With xorriso installed, `scripts/build-ks-iso.sh --check` on the current ISO exits 1 and shows the alacritty/mako/loupe/wtype/qalculate diff
- [x] 3.2 Run `scripts/build-ks-iso.sh` and commit the new `oemdrv-ks.iso`
- [x] 3.3 `scripts/build-ks-iso.sh --check` exits 0; `7z x` of the ISO gives a `ks.cfg` that `cmp` finds identical to `ks/ks.cfg`, and the volume label is `OEMDRV`
- [x] 3.4 `scripts/build-ks-iso.sh --bogus` exits 2 with usage; running the script from another directory works

## 4. README
- [x] 4.1 §9: replace the inline `xorriso` command with `scripts/build-ks-iso.sh` and its `--check` mode (needs `xorriso`)
- [x] 4.2 File list at the top: add `scripts/build-ks-iso.sh` (VM only)

## 5. Gate
- [x] 5.1 `orca-lc gate` passes
