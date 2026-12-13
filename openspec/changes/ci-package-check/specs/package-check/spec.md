## Purpose

Defines how the package names system.sh installs are kept and checked, so a
renamed or dropped Fedora package is reported instead of being skipped
without a word at install time.

## ADDED Requirements

### Requirement: Package names live in shared files

Every package name, `dnf group` id and swap pair that `scripts/system.sh` can install SHALL be listed in a file under `scripts/packages/`, and system.sh SHALL read its names from those files instead of naming them inline.

#### Scenario: Adding a package
- **WHEN** a name is added to a line of `scripts/packages/terminal.txt`
- **THEN** the next system.sh run installs it in the "Terminal tools" step, and the next check verifies it, with no change to system.sh or the workflow

#### Scenario: Conditional list
- **WHEN** system.sh runs on a VM with default flags
- **THEN** it installs no name from the GPU, gaming or Secure Boot files, as before this change, and the check still verifies those names

#### Scenario: Release macro
- **WHEN** a file holds `f%{fedora}-backgrounds-base`
- **THEN** system.sh and the check both use `f<N>-backgrounds-base`, with `<N>` the release they run on

### Requirement: Install behaviour is unchanged

Moving the names into files SHALL NOT change which names system.sh installs, removes or swaps, under which conditions, or how an unavailable name is handled (`--skip-unavailable` on installs, `|| true` on swaps).

#### Scenario: Same calls as before
- **WHEN** system.sh runs with `dnf` stubbed, for the default flags, `--notifications=mako` and `--gaming`
- **THEN** its `dnf install`, `dnf group install`, `dnf swap` and `dnf remove` arguments match those of the script before this change

### Requirement: Every name is checked against system.sh's repos

The check SHALL verify every entry in `scripts/packages/` on the Fedora release it runs on, with Fedora's repos plus the repos system.sh enables (RPM Fusion free and nonfree, the scottames/ghostty COPR, VS Code). A package name resolves when `dnf repoquery --whatprovides` returns a package, a group id when `dnf group info` finds it, and a swap pair when its target name resolves.

#### Scenario: Renamed package
- **WHEN** a file names a package that no repo provides any more
- **THEN** the check reports that name and fails

#### Scenario: Name satisfied by a provide
- **WHEN** a file names `wget` and only `wget2-wget` provides it
- **THEN** the check counts it as resolved

#### Scenario: Package from a third-party repo
- **WHEN** a file names `code`, `ghostty` or `steam`
- **THEN** the check resolves it from the VS Code repo, the COPR or RPM Fusion

### Requirement: A failure lists every unresolved name

The check SHALL report every unresolved entry, each with its file and line, before it exits non-zero. In GitHub Actions each entry SHALL also be an error annotation on that file and line.

#### Scenario: Two misses
- **WHEN** two names in different files do not resolve
- **THEN** the log lists both as `scripts/packages/<file>:<line>: <name> …` and the run fails

#### Scenario: Setup failure is not a miss
- **WHEN** the repos cannot be set up or their metadata cannot be loaded
- **THEN** the check exits with a code other than that of misses (1), and reports no names

### Requirement: When the check runs

The check SHALL run on Fedora 44 for every push and pull request that changes `scripts/packages/`, `scripts/system.sh`, `ci/packages.sh` or its workflow, and on manual dispatch. It SHALL run every week on Fedora 44 and rawhide. It SHALL NOT be part of the `review-gate` status.

#### Scenario: Unrelated push
- **WHEN** a push changes only files under `dotfiles/`
- **THEN** the package check does not run

#### Scenario: Weekly run
- **WHEN** the weekly schedule fires
- **THEN** the check runs once on Fedora 44 and once on rawhide, and one failing does not cancel the other

#### Scenario: Red check on a pull request
- **WHEN** the package check fails on a pull request
- **THEN** the pull request stays mergeable once `review-gate` passes

### Requirement: The check runs locally

The check SHALL be a tracked script that runs as root in a Fedora container or system, sets up system.sh's repos when asked, and exits 0 when every entry resolves.

#### Scenario: Local container run
- **WHEN** a developer runs `ci/packages.sh --setup-repos` from the repository root inside a `fedora:44` container
- **THEN** it checks the same entries CI checks and gives the same result

### Requirement: A scheduled failure files one issue per release

When a scheduled run finds unresolved names on a Fedora release, the workflow SHALL open an issue titled `ci: packages no longer resolve on Fedora <release>`, in the repository's issue format, listing each unresolved name and the run's URL.

#### Scenario: First failure
- **WHEN** the weekly run finds misses on Fedora 44 and no open issue has that title
- **THEN** a new issue with that title, the misses and the run URL is opened

#### Scenario: Labels
- **WHEN** the issue is opened for Fedora 44, or for rawhide
- **THEN** it carries `bug` and `area:repo-ci`, plus `priority:high` for 44 or `priority:medium` for rawhide

### Requirement: The release's issue is kept current

While that issue is open, a scheduled run SHALL comment on it instead of opening another, and the first scheduled run that resolves every name on that release SHALL close it.

#### Scenario: Still failing next week
- **WHEN** the next weekly run finds misses on Fedora 44 and the issue is open
- **THEN** a comment with the new list and run URL is added, and no new issue is opened

#### Scenario: Fixed
- **WHEN** a weekly run resolves every name on Fedora 44 and the issue is open
- **THEN** the issue gets a comment naming the run and is closed

### Requirement: Only real misses on scheduled runs touch issues

The workflow SHALL open, comment on or close issues only from scheduled runs, and SHALL leave them untouched when a run fails before checking names.

#### Scenario: Infrastructure failure
- **WHEN** a weekly run fails before checking names (container, network, repo setup)
- **THEN** no issue is opened, commented on or closed for that release

#### Scenario: Pull request failure
- **WHEN** a pull request's package check fails
- **THEN** no issue is touched
