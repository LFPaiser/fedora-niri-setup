#!/usr/bin/env bash
# Stubbed check of record's PID-reuse rule: running() trusts the stored PID only
# while /proc/<pid>/comm reads wf-recorder. No recording is started: the state
# file points at a sleep (the decoy) or at a copy of sleep named wf-recorder;
# XDG_RUNTIME_DIR is a temp dir, and pkill, notify-send and xdg-open are stubs
# first in PATH so the bar and the desktop are never touched.
# Run: tests/record-pid.sh   (exit 0 when every check passes)
set -uo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
record=$repo/dotfiles/local-bin/record
t=$(mktemp -d)
pids=()
trap 'kill "${pids[@]}" 2>/dev/null; rm -rf "$t"' EXIT
fails=0 checks=0

mkdir -p "$t/bin" "$t/run"
for c in pkill notify-send xdg-open; do
    # shellcheck disable=SC2016  # $* and $STUB_LOG are for the stub, not expanded here
    printf '#!/usr/bin/env bash\necho "%s $*" >> "$STUB_LOG"\n' "$c" > "$t/bin/$c"
done
cp "$(command -v sleep)" "$t/bin/wf-recorder"     # comm reads wf-recorder
chmod +x "$t/bin/"*
export PATH="$t/bin:$PATH" XDG_RUNTIME_DIR="$t/run" STUB_LOG="$t/log"
state=$t/run/record

ok() { checks=$((checks + 1)); if "$@"; then :; else fails=$((fails + 1)); echo "FAIL [$name]: $*"; fi; }
alive() { kill -0 "$1" 2>/dev/null; }
no_state() { [ ! -e "$state" ]; }
no_stub_calls() { [ ! -s "$t/log" ]; }

name="decoy: stored PID is a live sleep, not wf-recorder"
sleep 300 & decoy=$!; pids+=("$decoy")
echo "$decoy $(date +%s) /nonexistent.mp4" > "$state"
out=$(bash "$record" status)
ok grep -q '"class":"idle"' <<< "$out"
timeout 5 bash "$record" stop; rc=$?     # timeout: the decoy, a background job, ignores SIGINT; a wrong stop would wait forever
ok [ "$rc" -eq 1 ]
ok alive "$decoy"
ok no_state
ok no_stub_calls

name="dead PID: state file removed, stop returns 1"
sleep 0 & gone=$!; wait "$gone"     # exited, its PID not yet reused
echo "$gone $(date +%s) /nonexistent.mp4" > "$state"
ok grep -q '"class":"idle"' <<< "$(bash "$record" status)"
timeout 5 bash "$record" stop; rc=$?
ok [ "$rc" -eq 1 ]
ok no_state

name="stored PID is wf-recorder: status shows recording"
wf-recorder 300 & rec=$!; pids+=("$rec")
echo "$rec $(date +%s) /nonexistent.mp4" > "$state"
ok grep -q '"class":"recording"' <<< "$(bash "$record" status)"
ok [ -e "$state" ]
ok alive "$rec"

echo "$checks checks, $fails failed"
[ "$fails" -eq 0 ]
