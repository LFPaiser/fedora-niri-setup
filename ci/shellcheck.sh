#!/usr/bin/env bash
# Shellcheck every tracked sh/bash/dash script (selected by shebang).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
git ls-files -z | while IFS= read -r -d '' f; do
    [ -f "$f" ] && head -n1 "$f" | grep -qE '^#!.*[/ ](ba|da)?sh( |$)' && printf '%s\0' "$f"
done | xargs -0 -r shellcheck -S warning "$@"
