# labels.yml: name the CI area label `area:repo-ci`

Ticket: FDRN-398 (GitHub issue #398)

## Why

`.github/labels.yml` is the written label taxonomy ("Keep this list in sync
with the labels used in TODO.md and the issue forms"). For the CI area it
lists `area:ci`, but the label on GitHub is `area:repo-ci`:

- `gh label list` has `area:repo-ci` and no `area:ci`.
- 44 issues carry `area:repo-ci`; none carry `area:ci`.

So the file names a label nobody can apply.

## What Changes

- `.github/labels.yml`: the entry `name: area:ci` becomes
  `name: area:repo-ci`. Its color and description stay as they are.
- Nothing on GitHub changes: no label is created, renamed or deleted, and no
  issue is relabelled.

## Capabilities

### New Capabilities

- `issue-labels`: the CI area label that `.github/labels.yml` names is the one
  in use on GitHub.

### Modified Capabilities

None.

## Impact

- Changed: `.github/labels.yml` (one line).
- New: `openspec/changes/labels-repo-ci/`.
- Nothing reads `labels.yml` automatically (no label-sync workflow), so no
  workflow or script changes.
- Out of scope: the rest of the drift between `labels.yml` and GitHub (see
  design.md, Non-Goals).
