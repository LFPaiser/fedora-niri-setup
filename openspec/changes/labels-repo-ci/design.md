# Design: labels-repo-ci

## Context

`.github/labels.yml` (added in #311) lists the label taxonomy. Nothing syncs
it to GitHub: no workflow or script reads it (`git grep labels.yml` finds only
the file itself). It is documentation that has to match GitHub by hand.

Evidence (2026-12-13, `main` at 45efd0f):

- `labels.yml` line 51: `- name: area:ci`, description "GitHub Actions and
  local checks".
- `gh label list`: `area:repo-ci` exists; `area:ci` does not.
- `gh issue list --label area:repo-ci --state all`: 44 issues.
  `--label area:ci`: none.
- `git grep -n 'area:ci\|area:repo-ci' origin/main`: only `labels.yml:51`.
  The issue mentions the FDRN-304 `packages.yml` workflow using
  `area:repo-ci`; that workflow is not on `main`, so nothing in the tree
  changes with it.

## Goals / Non-Goals

Goals:
- `labels.yml` names the CI area label that is in use: `area:repo-ci`.

Non-Goals (reported to the orchestrator as a follow-up):
- Other drift between `labels.yml` and GitHub: GitHub has `area:apps`,
  `area:idle-lock`, `area:notifications`, `area:system` and `area:terminal`,
  which `labels.yml` does not list; every `area:*` label on GitHub is
  `#5b2a6e` while `labels.yml` says `c5def5`; GitHub's `area:repo-ci` has an
  empty description.
- A workflow that syncs `labels.yml` to GitHub or checks the two agree.

## Decisions

- Rename in `labels.yml` to `area:repo-ci`, not rename the GitHub label to
  `area:ci`: the GitHub name is on 44 issues, the file name on none, and this
  needs no tracker write. — propose (delegated: user away)
- Keep the entry's color (`c5def5`) and description as they are; the color
  drift is shared by every `area:*` label and belongs to the follow-up. —
  propose (delegated: user away)
- Fix only the `area:ci` entry; the missing `area:*` labels and colors go to
  the orchestrator as a follow-up, since the issue asks for one name. —
  propose (delegated: user away)
- No GitHub label edits in this change. — propose (delegated: user away)
- Add a small `issue-labels` capability spec so the change validates like the
  others; it states only the CI label. — propose (delegated: user away)

## Risks / Trade-offs

- None at runtime: no tool reads `labels.yml`.
