# Tasks: ci-shellcheck

## 1. Local check
- [ ] 1.1 Add `ci/shellcheck.sh` as in design.md, executable in git (`git update-index --chmod=+x`)
- [ ] 1.2 Run it on the current tree: it reports exactly the two user.sh warnings (SC2155 line 113, SC2088 line 293) and exits non-zero

## 2. Fix the warnings
- [ ] 2.1 `scripts/user.sh:113`: assign `DBUS_SESSION_BUS_ADDRESS`, then `export` it on its own line
- [ ] 2.2 `scripts/user.sh:293`: add `# shellcheck disable=SC2088` with a reason on the line above the echo; printed text unchanged
- [ ] 2.3 `ci/shellcheck.sh` exits 0

## 3. Workflow
- [ ] 3.1 Add `.github/workflows/check.yml` as in design.md (triggers, `permissions: contents: read`, pinned v0.11.0 with SHA-256 check, `ci/shellcheck.sh -f gcc`)
- [ ] 3.2 Lint the workflow with `actionlint` if installed; otherwise note that it was reviewed by eye

## 4. Verify
- [ ] 4.1 Negative check: add a known warning (SC2155) to a tracked script, confirm `ci/shellcheck.sh` fails and names it, then revert without committing
- [ ] 4.2 Run the Orca gate (`orca-lc gate`)
- [ ] 4.3 Leave the green CI run for after the user pushes; note it in the report
