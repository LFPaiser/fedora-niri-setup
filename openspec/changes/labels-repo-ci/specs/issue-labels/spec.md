## Purpose

Keeps the label taxonomy in `.github/labels.yml` naming the labels that exist
on GitHub, starting with the CI area label.

## ADDED Requirements

### Requirement: The CI area label in labels.yml is the one used on GitHub

`.github/labels.yml` SHALL name the CI area label `area:repo-ci`, the label that exists on GitHub and is applied to issues, and SHALL NOT list `area:ci`.

#### Scenario: Reading the taxonomy for the CI area
- **WHEN** someone looks up the CI area label in `.github/labels.yml`
- **THEN** it reads `area:repo-ci`, and that label exists in the repository's GitHub labels

#### Scenario: No stale name left
- **WHEN** `.github/labels.yml` is searched for `area:ci`
- **THEN** no entry is found
