## Purpose

Defines what the repository's CI checks on every push and pull request, so a
broken script is caught before it reaches an install instead of on a VM
reinstall.

## ADDED Requirements

### Requirement: CI runs on every push and pull request

The repository SHALL have a GitHub Actions workflow that runs on a push to any branch, on every pull request, and on manual dispatch.

#### Scenario: Push to a ticket branch
- **WHEN** a commit is pushed to any branch
- **THEN** the check workflow runs on that commit

#### Scenario: Pull request
- **WHEN** a pull request is opened or updated
- **THEN** the check workflow runs on the pull request's head

#### Scenario: Manual run
- **WHEN** someone dispatches the workflow by hand from the Actions tab
- **THEN** it runs on the chosen branch

### Requirement: Every tracked shell script is shellchecked

The check SHALL select every tracked file whose first line is a shebang for sh, bash or dash, whatever its name or extension, and run shellcheck on it at severity `warning`.

#### Scenario: Script without an extension
- **WHEN** a tracked file such as `dotfiles/local-bin/osd` starts with `#!/usr/bin/env bash`
- **THEN** shellcheck checks it

#### Scenario: Non-shell file
- **WHEN** a tracked file starts with a Python shebang or has none
- **THEN** shellcheck does not check it

#### Scenario: New script
- **WHEN** a new shell script is added and committed
- **THEN** the next run checks it without any change to the workflow

### Requirement: A shellcheck warning fails the check

The check SHALL fail when shellcheck reports any finding at severity `warning` or `error` in a selected script, and SHALL pass when the only findings are `info` or `style`.

#### Scenario: Warning introduced
- **WHEN** a commit adds a line that shellcheck reports as a warning (for example `local x=$(cmd)`, SC2155)
- **THEN** the workflow run fails and its log names the file, line and code

#### Scenario: Only notes
- **WHEN** the selected scripts have only info or style findings
- **THEN** the workflow run passes

### Requirement: The shellcheck version is pinned

The check SHALL run one fixed shellcheck version, verified by checksum, so the same tree gives the same result locally and in CI.

#### Scenario: Download tampered with or changed
- **WHEN** the downloaded shellcheck archive does not match the recorded SHA-256
- **THEN** the workflow run fails before any script is checked

### Requirement: The selection rule can run locally

The selection and check SHALL live in a tracked script that runs from any checkout of the repository and exits non-zero on a failing check.

#### Scenario: Local run
- **WHEN** a developer runs `ci/shellcheck.sh` from the repository root with shellcheck on PATH
- **THEN** it checks the same files CI checks and exits with shellcheck's status
