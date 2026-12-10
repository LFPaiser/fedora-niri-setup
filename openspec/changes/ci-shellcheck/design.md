# Design: ci-shellcheck

## Context

- 31 tracked files carry an sh/bash shebang (after the rebase onto main of
  2026-12-10): 5 under `scripts/` plus `setup.sh`, 11 under
  `dotfiles/config/waybar/scripts/` (one, `try`, without extension), 11 under
  `dotfiles/local-bin/` (none with an extension),
  `dotfiles/discord-phoenix/discord-phoenix-update`,
  `tests/setup-choices.sh`, and this change's `ci/shellcheck.sh`.
  Four other tracked files have a Python shebang.
- shellcheck 0.11.0 (mise, `latest`) over them at `-S warning`: exactly two
  findings, both in `scripts/user.sh`:
  - line 111, SC2155: `export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"`
  - line 463, SC2088: `echo "~/.config/waybar/weather.local (see ...)."` — the
    tilde is text for a person, a false positive.
  At default severity there are 16 more notes (SC2086, SC2012, SC2028, SC2016,
  SC2181, SC1091, SC1003), out of scope here.
- The Orca gate (`.orca/config.json`, untracked symlink to the shared dir)
  already selects the same files with the same shebang regex but runs
  `shellcheck -S error`.
- The repository is public, so Actions minutes are free.
- `ubuntu-latest` ships an older shellcheck (0.9.x from apt) than the one
  used locally.

## Goals / Non-Goals

Goals: a green workflow on push/PR, failing on any new shellcheck warning;
one selection rule shared by CI and a local run.

Non-goals: fixing the info/style notes; a Python check in CI; changing the
Orca gate (follow-up, see Decisions).

## Design

### `ci/shellcheck.sh`

```bash
#!/usr/bin/env bash
# Shellcheck every tracked sh/bash/dash script (selected by shebang).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
git ls-files -z | while IFS= read -r -d '' f; do
    # An if, not an && chain: the loop's status is its last command's, and
    # under pipefail a non-matching last file would fail the pipeline.
    if [ -f "$f" ] && head -n1 "$f" | grep -qE '^#!.*[/ ](ba|da)?sh( |$)'; then
        printf '%s\0' "$f"
    fi
done | xargs -0 -r shellcheck -S warning "$@"
```

- The loop body is an `if`, not an `&&` chain: an `&&` chain fails the
  pipeline under `pipefail` when the last file is not a shell script.

- Same shebang regex as the current gate, so CI and the gate select the same
  files.
- `[ -f ]` skips submodules/symlinks to directories and files deleted in the
  worktree.
- Extra arguments pass through to shellcheck (e.g. `-f gcc`).
- The script itself has a bash shebang, so it checks itself.
- Exit status is shellcheck's (xargs returns 123 when it fails; non-zero
  either way). It must be executable (`git update-index --chmod=+x`).

### `.github/workflows/check.yml`

```yaml
name: check
on:
  push:
  pull_request:
  workflow_dispatch:
permissions:
  contents: read
jobs:
  shellcheck:
    runs-on: ubuntu-latest
    env:
      SHELLCHECK_VERSION: v0.11.0
      SHELLCHECK_SHA256: 8c3be12b05d5c177a04c29e3c78ce89ac86f1595681cab149b65b97c4e227198
    steps:
      - uses: actions/checkout@v7
      - name: Install shellcheck
        run: |
          f="shellcheck-${SHELLCHECK_VERSION}.linux.x86_64.tar.xz"
          curl -fsSLo "$RUNNER_TEMP/$f" \
            "https://github.com/koalaman/shellcheck/releases/download/${SHELLCHECK_VERSION}/$f"
          echo "${SHELLCHECK_SHA256}  $RUNNER_TEMP/$f" | sha256sum -c -
          tar -xJf "$RUNNER_TEMP/$f" -C "$RUNNER_TEMP"
          echo "$RUNNER_TEMP/shellcheck-${SHELLCHECK_VERSION}" >> "$GITHUB_PATH"
      - run: shellcheck --version
      - run: ci/shellcheck.sh -f gcc
```

- The checksum was computed from the release tarball on 2026-12-07; the
  archive holds `shellcheck-v0.11.0/shellcheck`.
- `-f gcc` gives `file:line:col: warning: ... [SCxxxx]` lines, one per
  finding, which read well in the Actions log. (A problem matcher for inline
  annotations is optional; not part of this change.)
- `permissions: contents: read`: the job needs nothing else.
- `actions/checkout@v7` is the latest major as of 2026-12-07.

### `scripts/user.sh`

Line 111:

```bash
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"
    export DBUS_SESSION_BUS_ADDRESS
```

Line 463:

```bash
# shellcheck disable=SC2088  # the ~ is text for the reader, not a path
echo "~/.config/waybar/weather.local (see the top of ~/.config/waybar/scripts/weather.sh)."
```

Neither changes what the script does or prints.

### `openspec/`

Main already carries `openspec/` (`config.yaml`, `specs/.gitkeep`,
`changes/archive/.gitkeep`), byte-identical to what
`openspec init --tools none --no-animation` created here, so after the rebase
this change adds only `openspec/changes/ci-shellcheck/`.

## Verification

- `ci/shellcheck.sh` locally exits 0 after the user.sh fixes, non-zero before.
- Negative check without pushing: add a line with a known warning (e.g.
  `x=$(false); local y=$(true)` in a function) to a tracked script, run
  `ci/shellcheck.sh`, see it fail and name SC2155, then revert the script.
  (An untracked scratch copy is never in `git ls-files`, so it is not checked.)
- Workflow syntax: `actionlint` if available, else review by eye. The real
  green run is confirmed after the user pushes the branch (push is the
  user's call).

## Decisions

- Runner `ubuntu-latest` with shellcheck v0.11.0 downloaded from its GitHub release (matches the local mise version), not the image's apt shellcheck nor a Fedora container — decided: user (accepted recommendation)
- The selection rule lives in a tracked `ci/shellcheck.sh` (new `ci/` dir, not `scripts/`, which holds install steps), called by the workflow and runnable locally — decided: user (accepted recommendation)
- Triggers: `push` on all branches, `pull_request`, `workflow_dispatch` — decided: user (accepted recommendation)
- user.sh:113 SC2155 is fixed (declare, then export); user.sh:293 SC2088 is silenced with a `# shellcheck disable=SC2088` directive, output unchanged — decided: user (accepted recommendation)
- Severity `-S warning`; info/style notes stay as they are — decided: user (accepted recommendation)
- The Orca gate is not changed in this change; raising it to call `ci/shellcheck.sh` is a follow-up for the orchestrator after merge — decided: user (accepted recommendation)
- No Python check in CI in this change — decided: user (accepted recommendation)
- Run `openspec init --tools none` here, same as FDRN-002, so the identical `config.yaml` merges cleanly — decided: user (accepted recommendation)
- The downloaded archive is checked against a recorded SHA-256 before use — decided: propose (recommended; follows from pinning)
- Workflow `permissions: contents: read`; `actions/checkout` by major tag `@v7`, not by commit SHA — decided: propose (recommended; first-party action, solo repo)
- Shellcheck output in CI uses `-f gcc` (one line per finding); no problem matcher — decided: propose (recommended)

## Risks

- FDRN-002's rewrite of `scripts/user.sh` is on main; the rebase kept it and
  applied the SC2155 fix where the block now sits (line 111).
- Main's newer scripts (`scripts/build-ks-iso.sh`, `setup.sh`,
  `dotfiles/discord-phoenix/discord-phoenix-update`, `tests/setup-choices.sh`)
  are clean at `-S warning`. Any other open branch that adds a warning will
  turn red once this lands.
