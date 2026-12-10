## Purpose

Defines when the `review-gate` commit status that the `main` ruleset requires
is evaluated, and which copy of the gate evaluates it, so every pull request
gets the status without a manual dispatch and no pull request can change the
gate that judges it.

## ADDED Requirements

### Requirement: Every pull request update is evaluated without a manual dispatch

The gate SHALL set the `review-gate` status on a pull request's head commit after the pull request is opened, reopened or receives new commits, without anyone dispatching a workflow by hand.

#### Scenario: Pull request opened
- **WHEN** a pull request is opened against `main`
- **THEN** a review-gate run starts, succeeds, and sets `review-gate` on its head commit

#### Scenario: New commits pushed
- **WHEN** commits are pushed to an open pull request's branch
- **THEN** a review-gate run starts, succeeds, and sets `review-gate` on the new head commit

#### Scenario: Pull request reopened
- **WHEN** a closed pull request is reopened
- **THEN** a review-gate run sets `review-gate` on its head commit

### Requirement: Every review is evaluated without a manual dispatch

The gate SHALL re-evaluate the `review-gate` status after a review is submitted, edited or dismissed.

#### Scenario: Approval at the head commit
- **WHEN** a reviewer with write access, other than the author, approves the head commit
- **THEN** a review-gate run sets `review-gate` to success on that commit

### Requirement: Only main's copy of the gate decides

The workflow that writes the `review-gate` status SHALL run the copy of `review-gate.yml` on the default branch, SHALL check out nothing, and SHALL NOT be triggered by `pull_request_target`. A workflow that runs a pull request's own copy SHALL have no permissions and SHALL only signal.

#### Scenario: Pull request edits the gate
- **WHEN** a pull request changes `review-gate.yml`
- **THEN** its status is still set by the copy on `main`

#### Scenario: Pull request removes the signal
- **WHEN** a pull request deletes or breaks `review-signal.yml`
- **THEN** its own pushes and reviews start no gate run
- **AND** its head commit gets a `review-gate` status only when another pull request's signal or a manual dispatch runs the gate, which sets success only if the owner opened it or a reviewer with write access, other than the author, approved that head commit

### Requirement: Manual re-evaluation stays available

The gate SHALL keep a `workflow_dispatch` trigger that re-evaluates every open pull request.

#### Scenario: Manual run
- **WHEN** someone runs `gh workflow run review-gate.yml --ref main`
- **THEN** every open pull request's head commit gets a fresh `review-gate` status
