# CI: shellcheck on every shell script

Ticket: FDRN-300 (GitHub issue #300)

## Why

The repo's CI (`links.yml`, `review-gate.yml`, `review-submitted.yml` under
`.github/workflows/`) checks links and reviews, not shell scripts. Its 31
sh/bash scripts run as root during install or at every login, and a regression shows up only on a VM
reinstall. `shellcheck` 0.11 at `-S warning` over all of them finds just two
warnings, both in `scripts/user.sh`, so a strict gate costs almost nothing to
turn on.

## What Changes

- New `ci/shellcheck.sh`: lists tracked files (`git ls-files`) whose first
  line is an sh/bash/dash shebang and runs `shellcheck -S warning` on them.
  This is the one place the selection rule lives; CI calls it, and the local
  Orca gate can call it later (follow-up, outside this change).
- New `.github/workflows/check.yml`: on `push` (any branch), `pull_request`
  and `workflow_dispatch`, on `ubuntu-latest`, downloads shellcheck v0.11.0
  from its GitHub release, checks its SHA-256, and runs `ci/shellcheck.sh`.
- `scripts/user.sh`: fix SC2155 at line 111 (declare, then export) and
  silence SC2088 at line 463 (line numbers as on `main`, before the fix) with a `# shellcheck disable=SC2088` directive
  (the `~` is text for a person to read, not a path).
- `openspec/changes/ci-shellcheck/`: this change's artifacts (`openspec/`
  already exists on `main`).

## Capabilities

### New Capabilities

- `ci-checks`: what the repository's CI checks on every push and pull
  request, starting with shellcheck over shell scripts.

### Modified Capabilities

None.

## Impact

- New files: `.github/workflows/check.yml`, `ci/shellcheck.sh`,
  `openspec/changes/ci-shellcheck/`.
- `scripts/user.sh`: two lines, no behaviour change.
- External dependency: the shellcheck v0.11.0 release tarball on GitHub,
  pinned by version and checksum.
- No change to the install, dotfiles or the Orca gate.
