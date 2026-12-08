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
