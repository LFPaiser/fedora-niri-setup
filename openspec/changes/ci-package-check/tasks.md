# Tasks: ci-package-check

## 1. Package files
- [x] 1.1 Create `scripts/packages/` with the 22 files in design.md's table, moving each name from system.sh in its current order and keeping the inline comments (awww + Waypaper); write `f%{fedora}-backgrounds-base`
- [x] 1.2 `multimedia-swaps.txt` and `gpu-amd-swaps.txt` hold `from to` lines; `groups.txt` holds `development-tools` and `c-development`

## 2. system.sh
- [x] 2.1 Add `pkg_read <path>` in `scripts/packages/read.sh` (strip comments and blanks, one `rpm -E` over the text, `<line>\t<entry>`, fail on a missing file or a malformed line), sourced by system.sh; in system.sh `pkgs <file>`, `pkg_names <array> <file>...` (`mapfile` into the caller's array) and `install_list <file>...` (then `dnf_install`); keep `dnf_install` and `--skip-unavailable`
- [x] 2.2 Replace every inline name list with `install_list`, `groups.txt` with `dnf -y group install --skip-unavailable`, and each swap with `swap_list`, a loop over the swap file running `dnf -y swap "$from" "$to" --allowerasing || true`; the notification step removes the other daemon's file's names
- [x] 2.3 Keep each step's `step` line, comments and condition as they are

## 3. ci/packages.sh
- [x] 3.1 New executable bash script: `--setup-repos` (dnf5-plugins, RPM Fusion free+nonfree release RPMs by `%fedora` or `-rawhide`, `dnf copr enable scottames/ghostty`, VS Code repo file and key as in system.sh); every setup step `|| exit 2`
- [x] 3.2 Read every `scripts/packages/*.txt` with `pkg_read`, the reader system.sh uses, keeping file and line per entry
- [x] 3.3 Check package names (`dnf repoquery --whatprovides`), group ids (`dnf group info`), swap targets; batching allowed, misses attributed per name
- [x] 3.4 Print each miss as `scripts/packages/<file>:<line>: <name> does not resolve on Fedora <version>`, plus `::error file=…,line=…::` when `GITHUB_ACTIONS=true`; write `<file>:<line>\t<name>` lines to `$PACKAGES_MISSES` when set; exit 1 on misses, 0 when clean, 2 on setup or read errors

## 4. Workflow
- [x] 4.1 `.github/workflows/packages.yml`: triggers (push/pull_request with the paths filter, weekly `0 6 * * 1`, workflow_dispatch), `permissions: contents: read`
- [x] 4.2 Job `check`: `container: fedora:${{ matrix.fedora }}`, matrix `["44","rawhide"]` on schedule else `["44"]`, `fail-fast: false`; checkout, run `ci/packages.sh --setup-repos`, `if: always()` step writes `pass`/`misses`+list (exit 1 with a non-empty misses file)/`error` and uploads `result-<version>`
- [x] 4.3 Job `report` (schedule only, `needs: check`, `if: always()`, `issues: write`) runs `ci/packages-report.sh` (`--dry-run` for a local run): per version, create or comment the `ci: packages no longer resolve on Fedora <version>` issue on `misses` (body and labels as in design.md), comment and close it on `pass`, nothing on `error` or no artifact

## 5. Docs
- [x] 5.1 README.md layout block: `scripts/packages/` line and a `ci/` line naming `ci/shellcheck.sh` and `ci/packages.sh`

## 6. Verify
- [x] 6.1 Same names before and after: compare `git show main:scripts/system.sh`'s names with the union of the expanded files (scratchpad script, not committed)
- [x] 6.2 Stubbed system.sh run (stub dnf, rpm, flatpak, systemctl and the rest; scratchpad, not committed): `dnf` calls match the old script's for default flags, `--notifications=mako` and `--gaming`
- [x] 6.3 `podman run --rm -v "$PWD":/src:Z -w /src fedora:44 ci/packages.sh --setup-repos`: exits 1 listing only `mesa-vdpau-drivers-freeworld` from `gpu-amd-swaps.txt` and `nvidia-vaapi-driver` from `gpu-nvidia.txt` before task 7, 0 after it; with a typo in a scratch copy, the typo is listed too; record the `fedora:rawhide` result
- [x] 6.4 `ci/shellcheck.sh` passes; `actionlint` on `packages.yml` if installed, else reviewed by eye
- [x] 6.5 Run the Orca gate (`orca-lc gate`)
- [x] 6.6 Note in the report: push/dispatch runs and the scheduled issue path are confirmed after the user pushes; this change's pull request is expected green on Fedora 44 once task 7 lands
- [x] 6.7 `tests/packages.sh` (committed, stubbed `rpm`, `dnf` and `gh`): `pkg_read`, system.sh's helpers, `ci/packages.sh`, `ci/packages-report.sh`, and every real list reads

## 7. Fedora 44 misses (#397, #399)
- [x] 7.1 `gpu-amd-swaps.txt`: drop `mesa-vdpau-drivers mesa-vdpau-drivers-freeworld` with a comment (Mesa no longer ships VDPAU; `mesa-va-drivers-freeworld` and `mesa-filesystem` obsolete the two names)
- [x] 7.2 `gpu-nvidia.txt`: `nvidia-vaapi-driver` becomes `libva-nvidia-driver`
- [x] 7.3 `ci/packages.sh --setup-repos` in `fedora:44` exits 0
