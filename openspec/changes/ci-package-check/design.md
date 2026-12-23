# Design: ci-package-check

## Context

- `scripts/system.sh` (main @ 81e3813, this branch's merge-base; every
  system.sh line number in this file is from that commit) installs through
  `dnf_install() { dnf -y install --skip-unavailable "$@"; }` (line 40), plus
  `dnf -y group install --skip-unavailable development-tools c-development`
  (136) and three swaps with `--allowerasing || true` (144, 165, 166).
  Several lists are conditional: notification daemon (89-93), GPU vendor
  (158-190, NVIDIA with a Secure Boot sub-list), gaming (192-196),
  VirtualBox (200-207).
- One name carries the release: `f"$fedora"-backgrounds-base` (83).
- Checked on this F44 machine (2026-12-13), repos as system.sh sets them up:
  `wget` → `wget1-wget`/`wget2-wget`, `zlib-devel` →
  `zlib-ng-compat-devel`, `code`, `ghostty`, `virtualbox-guest-additions`,
  `mesa-va-drivers-freeworld`, `ffmpeg` and `f44-backgrounds-base` resolve;
  `mesa-vdpau-drivers-freeworld` does **not**. The ticket's own sweep of
  ~145 names found everything else resolving, but the `fedora:44` run of
  `ci/packages.sh` (task 6.3) also finds `nvidia-vaapi-driver`
  (`gpu-nvidia.txt`) unresolved.
- Why, in `fedora:44` with system.sh's repos (2026-12-23):
  - Mesa no longer ships VDPAU. Neither `mesa-vdpau-drivers` nor
    `mesa-vdpau-drivers-freeworld` is a package or a provide;
    `dnf repoquery --whatobsoletes` shows Fedora's `mesa-filesystem`
    obsoletes the first and RPM Fusion's `mesa-va-drivers-freeworld` the
    second. There is no replacement package; the VA-API swap stays.
  - `nvidia-vaapi-driver` is now Fedora's own `libva-nvidia-driver`
    (`fedora` and `updates`), which provides `libva-nvidia-driver` and
    `nvdec-vaapi-driver` but not the old name. Its changelog notes
    "RPMFusion package is long gone".
- `code` is in Microsoft's VS Code repo (system.sh:53-65), which the ticket's
  list of CI repos left out.
- The scottames/ghostty COPR has `fedora-44`, `fedora-45` and
  `fedora-rawhide` x86_64 chroots. RPM Fusion serves
  `rpmfusion-{free,nonfree}-release-rawhide.noarch.rpm`.
- The `main` ruleset (`no-push-into-main`) requires one status,
  `review-gate`, which reads reviews only. A red package check does not
  block a merge.
- Issues in this repo use the title form `<area>: <summary>`, a body with
  **Problem/Motivation**, **Evidence**, **Proposal**, **Done when**, `---`,
  **Files**, **Effort**, and labels type + `priority:*` + `area:repo-ci`
  (e.g. #304, #393).

## Goals / Non-Goals

Goals: a check that fails and lists every name system.sh can install that no
longer resolves; package names in files that system.sh and the check share;
a weekly run that catches renames on 44 and rawhide and files an issue.

Non-goals: changing what or when system.sh installs, beyond the two names
Fedora 44 no longer has (the mesa-vdpau swap is dropped, `nvidia-vaapi-driver`
becomes `libva-nvidia-driver`); `ks/ks.cfg`; Flatpak IDs.

## Design

### `scripts/packages/`

Plain text, one name per line. `#` starts a comment, to the end of the line.
Blank lines and surrounding whitespace are ignored. RPM macros are allowed
and are expanded with `rpm -E` on the Fedora that reads the file:
`f%{fedora}-backgrounds-base`.

| File | Contents (system.sh line at 81e3813) | Installed when |
|---|---|---|
| `bootstrap.txt` | dnf5-plugins pciutils (48) | always |
| `desktop.txt` | the "Desktop" list (75-84), with `f%{fedora}-backgrounds-base` and the awww/Waypaper comment kept | always |
| `swaync.txt` | SwayNotificationCenter (90) | `--notifications=swaync` (other one removed) |
| `mako.txt` | mako (92) | `--notifications=mako` (other one removed) |
| `power-profiles.txt` | tuned tuned-ppd (101) | always |
| `qt.txt` | qt6ct (105) | always |
| `input-method.txt` | fcitx5 … (108-109) | always |
| `look.txt` | themes, icons, fonts (112-114) | always |
| `terminal.txt` | fish … htop (132-133) | always |
| `groups.txt` | development-tools c-development (136) | always |
| `dev.txt` | gcc-c++ … code (137-138) | always |
| `docker.txt` | moby-engine docker-compose docker-buildx (139) | always |
| `multimedia-swaps.txt` | `ffmpeg-free ffmpeg` (144) | always |
| `multimedia.txt` | gstreamer … yt-dlp (145-146) | always |
| `firefox.txt` | firefox (150) | always |
| `gpu-intel.txt` | intel-media-driver libva-utils (162) | Intel GPU, not a VM |
| `gpu-amd-swaps.txt` | `mesa-va-drivers mesa-va-drivers-freeworld` (165); the `mesa-vdpau-drivers` swap (166) is dropped, with a comment | AMD GPU, not a VM |
| `gpu-nvidia.txt` | akmod-nvidia … switcheroo-control (169-170), `nvidia-vaapi-driver` written `libva-nvidia-driver` | NVIDIA GPU, not a VM |
| `gpu-nvidia-secureboot.txt` | akmods mokutil openssl (177) | NVIDIA + Secure Boot on |
| `gaming.txt` | steam gamemode mangohud gamescope (194) | gaming = yes |
| `virtualbox.txt` | virtualbox-guest-additions (203) | `virt = oracle` |
| `locale.txt` | glibc-langpack-pt (217) | always |

A `*-swaps.txt` line holds two names, `from to`. `groups.txt` holds
`dnf group` ids. Every other file holds package names (anything
`dnf install` accepts, provides included).

### `scripts/packages/read.sh`

The one reader of the format, sourced by both system.sh and
`ci/packages.sh`, so the two cannot read a file differently:

- `pkg_read <path>` prints each entry as `<line>\t<entry>`, in file order:
  comments and blank lines are dropped, line numbers stay the file's, and
  macros are expanded with one `rpm -E` over the whole text.
- A `*-swaps.txt` entry must be two words (`from to`), any other entry one
  word. It fails, naming the file and line on stderr, on a missing file, a
  failed `rpm -E`, a macro that expands to more than one line, or a line
  with the wrong number of words.

### `scripts/system.sh`

Sources `scripts/packages/read.sh` and builds every install on it:

- `pkgs <file>` prints the entries of `$pkgdir/<file>` without their line
  numbers. A failing `pkg_read` stops system.sh (`set -e`).
- `pkg_names <array> <file>...` sets the caller's array (a nameref) to the
  files' entries, in order (`mapfile`). No unquoted word splitting, so
  shellcheck stays clean at `-S warning`.
- `install_list <file>...` calls `dnf_install` with `pkg_names`' array.
- `groups.txt` is read with `pkg_names` into `dnf -y group install
  --skip-unavailable`.
- `swap_list <file>` runs each `from to` entry as
  `dnf -y swap "$from" "$to" --allowerasing || true`.
- The notification step keeps its logic. It installs `swaync.txt` or
  `mako.txt` and removes the other file's names (`pkg_names`).

Each step keeps its `step` line, its comments and its condition. Only the
inline names are replaced. `dnf_install` and `--skip-unavailable` stay.
system.sh already knows the repo root as `$here`, and the files are read
from `$here/scripts/packages/`.

### `ci/packages.sh`

Runs as root on a Fedora system or container:

```
ci/packages.sh [--setup-repos]
```

- `--setup-repos` enables the repos system.sh enables:
  - `dnf5-plugins`;
  - the RPM Fusion free and nonfree release RPMs: the `rpm -E %fedora`
    URLs, or the `-rawhide` URLs when `/etc/os-release` says rawhide;
  - `dnf copr enable scottames/ghostty`;
  - the VS Code repo file and key (the same content as system.sh).

  Without the flag the repos already present are used, for a run in a
  toolbox that system.sh already set up.
- Reads every `scripts/packages/*.txt` file with `pkg_read`, the reader
  system.sh uses, and keeps each entry's file and line. A file `pkg_read`
  refuses exits 2.
- Checks:
  - a package name: `dnf repoquery --whatprovides <name>` returns
    something;
  - a `groups.txt` id: `dnf group info <id>` succeeds;
  - a swap line: its `to` name, as a package name. The `from` name is
    what gets removed, so it is not checked.

  Names may be queried in batches for speed, but a miss is always
  attributed to its own name.
- Each miss prints as `scripts/packages/<file>:<line>: <name> does not
  resolve on Fedora <version>`. When `GITHUB_ACTIONS=true` it also prints
  `::error file=scripts/packages/<file>,line=<line>::<name> does not
  resolve on Fedora <version>`.
- After the last file it writes the misses to `$PACKAGES_MISSES`, one per
  line, when that variable is set (the workflow uses this). Each line is
  `<file>:<line>\t<name>`. It exits 1 if there was any miss, 0 otherwise.
  A failure to set up repos, load metadata or read a file exits 2 and
  writes no misses file. Every such step is guarded (`|| exit 2`), so
  dnf's own exit 1 is never read as "misses".
- Local run: `podman run --rm -v "$PWD":/src:Z -w /src fedora:44
  ci/packages.sh --setup-repos`.
- Executable bit set, bash shebang, so `ci/shellcheck.sh` checks it.

### `.github/workflows/packages.yml`

```yaml
name: packages
on:
  push:
    paths: [scripts/packages/**, scripts/system.sh, ci/packages.sh, .github/workflows/packages.yml]
  pull_request:
    paths: [same list]
  schedule:
    - cron: "0 6 * * 1"
  workflow_dispatch:
permissions:
  contents: read
```

- Job `check`: `runs-on: ubuntu-latest`, `container: fedora:${{ matrix.fedora }}`,
  `strategy.fail-fast: false`, with matrix `fedora`:
  - `["44", "rawhide"]` when `github.event_name == 'schedule'`;
  - `["44"]` otherwise (via `fromJSON`).

  Steps: install `git` if the checkout action needs it, `actions/checkout@v7`,
  then `ci/packages.sh --setup-repos` with `PACKAGES_MISSES` set. A final
  step (`if: always()`) writes a result file holding `pass` (exit 0),
  `misses` followed by the misses file (exit 1 with a non-empty misses
  file), or `error` (anything else, including an exit 1 that wrote no
  misses, such as a bash abort). It uploads that file as artifact
  `result-${{ matrix.fedora }}`. The job's own result is the script's.
- Job `report`: only on `schedule`, `needs: check`, `if: always()`,
  `runs-on: ubuntu-latest`, `permissions: issues: write, contents: read`.
  It checks out the repo, downloads the `result-*` artifacts
  (`continue-on-error`, so none at all is not a failure) and runs
  `ci/packages-report.sh results`.

### `ci/packages-report.sh`

```
ci/packages-report.sh [--dry-run] <results-dir>
```

Reads `<results-dir>/result-<version>/packages-result.txt` for 44 and
rawhide, with `gh` (`GH_TOKEN`, `GH_REPO`) and `RUN_URL` from the
environment. `--dry-run` still lists the open issues but prints each
`gh issue comment`, `close` or `create` instead of running it. For each
version:
  - **`misses`**: look for an open issue whose title is exactly
    `ci: packages no longer resolve on Fedora <version>`. If none, create
    it. If one exists, comment the new Evidence on it.
  - **`pass`**: if that issue is open, comment ``Weekly run <run URL>
    resolves every package on Fedora <version>.`` and close it.
  - **`error`, or no artifact** (setup, network, container): nothing. The
    red run and GitHub's failure email cover it.
- Issue body:

  ```
  **Problem/Motivation**
  The weekly package check found names in `scripts/packages/` that no longer resolve on Fedora <version>. `system.sh` installs with `--skip-unavailable`, so an install there skips them without a word.

  **Evidence**
  Run: <run URL>
  - `scripts/packages/<file>:<line>` `<name>`
  - …

  **Proposal**
  Rename or drop each name (check `dnf repoquery --whatprovides`, `dnf search` and the Fedora change set for <version>).

  **Done when**
  The weekly run for Fedora <version> is green; this issue then closes itself.

  ---
  **Files:** `scripts/packages/<file>`, …

  **Effort:** S
  ```

  Labels: `bug`, `area:repo-ci`, and `priority:high` for 44 or
  `priority:medium` for rawhide. `gh` with `GH_TOKEN: ${{ github.token }}`
  on the ubuntu runner.

### `README.md`

The layout block gets `scripts/packages/` ("package names system.sh
installs, one file per step; checked by ci/packages.sh") and a
`ci/` line naming `ci/shellcheck.sh` and `ci/packages.sh`.

## Verification

- `ci/shellcheck.sh` passes, with `ci/packages.sh` and
  `ci/packages-report.sh` included. The Orca gate passes.
- `tests/packages.sh`, a committed test, passes. With stubs for `rpm`,
  `dnf` and `gh` first on PATH, it checks `pkg_read` on scratch files,
  system.sh's helpers cut out of the script, `ci/packages.sh` in a temp
  tree, `ci/packages-report.sh` (create, comment, comment and close, no
  write on `error` or no artifact, `--dry-run`), and that every real list
  reads.
- Same names before and after: a throwaway script (scratchpad, not
  committed) extracts the names system.sh passed before the change from
  `git show main:scripts/system.sh` and compares them, sorted, with the
  union of the files after expansion. They are identical, the swap and
  group entries included (checked before the two Fedora 44 fixes, which
  then drop the mesa-vdpau swap and rename `nvidia-vaapi-driver`).
- A stubbed run of the new system.sh: `dnf`, `rpm`, `flatpak`,
  `systemctl` and the rest are stubs that log their arguments. Its
  `dnf install`, `dnf group install` and `dnf swap` calls match the old
  script's for the default flags, `--notifications=mako` and `--gaming`.
- `ci/packages.sh --setup-repos` in `fedora:44` (podman): before the two
  fixes it exited 1 and listed only
  `gpu-amd-swaps.txt:2: mesa-vdpau-drivers-freeworld` and
  `gpu-nvidia.txt:4: nvidia-vaapi-driver`; after them it exits 0. With a
  typo added to a scratch copy of a file, that name is listed.
  In `fedora:rawhide`: result recorded, not required green. The local run
  exited 2 at repo setup: the RPM Fusion mirror this host was sent to
  answered 404 for the `-rawhide` release RPMs, so no name was checked.
  Whether rawhide reaches the name check is shown by the first scheduled
  run on GitHub.
- `actionlint` on `packages.yml` if available, else reviewed by eye. The
  real runs (push, and a `workflow_dispatch`) are confirmed after the user
  pushes. The issue path is first exercised by the first scheduled run.
  This change's own pull request is expected green on Fedora 44.

## Decisions

- Coverage: every name system.sh can install, including the conditional lists (GPU, Secure Boot, gaming, VirtualBox, both notification daemons), swap targets and group ids — decided: user
- Package lists in `scripts/packages/<group>.txt`, one name per line, `#` comments, one file per step or condition — decided: user (accepted recommendation)
- `f%{fedora}-backgrounds-base` written as an RPM macro, expanded by `rpm -E` in system.sh and CI; group ids in `groups.txt` (`dnf group install` / `dnf group info`); swaps as `from to` lines, CI checks the `to` name — decided: user (accepted recommendation)
- Swap pairs split by condition into `multimedia-swaps.txt` and `gpu-amd-swaps.txt` (refines "swaps.txt", since the AMD swaps are conditional) — decided: propose
- `--skip-unavailable` stays in system.sh; CI is the guard — decided: user (accepted recommendation)
- CI enables the same repos system.sh does: RPM Fusion free and nonfree, scottames/ghostty COPR, VS Code — decided: user (accepted recommendation)
- `mesa-vdpau-drivers mesa-vdpau-drivers-freeworld` is dropped from `gpu-amd-swaps.txt` in this change, with a comment: Mesa no longer ships VDPAU and nothing replaces it (#397; replaces the 2026-12-13 decision to keep it and start red) — decided: user (2026-12-23)
- `nvidia-vaapi-driver` is renamed `libva-nvidia-driver` in this change (#399; replaces the 2026-12-13 decision to start red on it) — decided: user (2026-12-23)
- No allowlist of known misses — decided: user
- Fedora 44 on push/PR; 44 and rawhide on the weekly run — decided: user (accepted recommendation)
- Weekly schedule, Monday 06:00 UTC — decided: user (accepted recommendation)
- A scheduled failure opens one issue per Fedora version in the repo's issue format (`bug`, `area:repo-ci`, `priority:high` for 44 / `priority:medium` for rawhide), comments on it if already open, and closes it on the next green scheduled run; push/PR/dispatch runs never file issues — decided: user
- A scheduled job that fails without misses (setup, network) files no issue — decided: propose
- Push/PR runs only when `scripts/packages/**`, `scripts/system.sh`, `ci/packages.sh` or `packages.yml` change — decided: user (accepted recommendation)
- Check script `ci/packages.sh` (runnable locally in a Fedora container, `--setup-repos` flag) and a separate workflow `packages.yml`; `check.yml` and review-gate untouched — decided: user (accepted recommendation)
- Output: every miss as `file:line: name` plus a `::error` annotation, full list before exit 1 — decided: user (accepted recommendation)
- `issues: write` only on the scheduled `report` job; `check` runs with `contents: read` — decided: propose
- Out of scope, follow-ups: `ks/ks.cfg %packages` (#395), Flatpak IDs (#396), `area:ci` vs `area:repo-ci` in `.github/labels.yml` (#398) — decided: user (accepted recommendation). #397 (mesa-vdpau) and #399 (`nvidia-vaapi-driver`) were follow-ups too, until the 2026-12-23 decisions above brought them into this change

## Risks

- AMD installs lose nothing they had: the mesa-vdpau swap already did
  nothing on Fedora 44 (`|| true`). A program that asks for VDPAU on an AMD
  GPU gets none, as before this change.
- Rawhide breaks for reasons unrelated to these names (repos not yet
  branched, metadata churn). Those failures file no issue, but the
  scheduled run is red.
- `area:repo-ci` is the label the repo's issues use, but `.github/labels.yml`
  lists `area:ci`. The workflow uses `area:repo-ci`. Reconciling the two is
  follow-up #398.
- `--whatprovides` counts a provide as resolved (`wget` → `wget2-wget`). A
  package that survives only as a provide of something else passes. That
  matches what `dnf install` does.
