#!/usr/bin/env bash
# Open, update or close the "ci: packages no longer resolve on Fedora
# <version>" issue for each version of the weekly package check, from the
# result files the check job of .github/workflows/packages.yml uploads.
#
#   ci/packages-report.sh [--dry-run] <results-dir>
#
# <results-dir>/result-<version>/packages-result.txt holds "pass", "misses"
# followed by one "<file>:<line>\t<name>" per line, or "error". A missing
# file or "error" touches no issue. Needs gh (GH_TOKEN, GH_REPO) and RUN_URL,
# the run's URL. --dry-run still lists the open issues but prints each
# gh issue comment, close or create instead of running it.
#
# Local run: RUN_URL=<run URL> ci/packages-report.sh --dry-run <results-dir>
set -euo pipefail   # as the workflow step ran it: the first failing gh call stops the run

die() { echo "ci/packages-report.sh: $*" >&2; exit 2; }

dry=false
results=
for arg in "$@"; do
    case "$arg" in
        --dry-run) dry=true ;;
        -*) die "unknown argument: $arg (usage: ci/packages-report.sh [--dry-run] <results-dir>)" ;;
        *) results=$arg ;;
    esac
done
[ -n "$results" ] || die "usage: ci/packages-report.sh [--dry-run] <results-dir>"
[ -n "${RUN_URL:-}" ] || die "RUN_URL is not set"

gh_write() {   # gh_write <gh args>...: run a gh call that changes an issue, or print it
    if $dry; then printf 'dry run: gh'; printf ' %q' "$@"; echo; else gh "$@"; fi
}

# shellcheck disable=SC2016  # the backquotes are Markdown, not expansions
for version in 44 rawhide; do
    result=$results/result-$version/packages-result.txt
    if [ ! -f "$result" ]; then
        echo "Fedora $version: no result, nothing to report"; continue
    fi
    title="ci: packages no longer resolve on Fedora $version"
    issue=$(gh issue list --state open --limit 500 --json number,title |
        jq -r --arg t "$title" '[.[] | select(.title == $t)][0].number // empty')
    status=$(head -n1 "$result")
    case "$status" in
        pass)
            if [ -n "$issue" ]; then
                gh_write issue comment "$issue" --body "Weekly run $RUN_URL resolves every package on Fedora $version."
                gh_write issue close "$issue"
                echo "Fedora $version: closed #$issue"
            else
                echo "Fedora $version: pass, no open issue"
            fi ;;
        misses)
            evidence=$(printf 'Run: %s\n' "$RUN_URL"
                tail -n +2 "$result" | while IFS=$'\t' read -r where name; do
                    printf -- '- `scripts/packages/%s` `%s`\n' "$where" "$name"
                done)
            if [ -n "$issue" ]; then
                gh_write issue comment "$issue" --body "**Evidence**
$evidence"
                echo "Fedora $version: commented on #$issue"
                continue
            fi
            files=$(tail -n +2 "$result" | cut -f1 | cut -d: -f1 | sort -u |
                sed 's/.*/`scripts\/packages\/&`/' | paste -sd, - | sed 's/,/, /g')
            priority=priority:high; [ "$version" = rawhide ] && priority=priority:medium
            gh_write issue create --title "$title" --label bug --label area:repo-ci --label "$priority" --body "**Problem/Motivation**
The weekly package check found names in \`scripts/packages/\` that no longer resolve on Fedora $version. \`system.sh\` installs with \`--skip-unavailable\`, so an install there skips them without a word.

**Evidence**
$evidence

**Proposal**
Rename or drop each name (check \`dnf repoquery --whatprovides\`, \`dnf search\` and the Fedora change set for $version).

**Done when**
The weekly run for Fedora $version is green; this issue then closes itself.

---
**Files:** $files

**Effort:** S"
            echo "Fedora $version: opened an issue" ;;
        *)
            echo "Fedora $version: $status, nothing to report" ;;
    esac
done
