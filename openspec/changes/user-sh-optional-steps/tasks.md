# Tasks: user-sh-optional-steps

## 1. Helper and order
- [x] 1.1 Save the original arguments (`args=("$@")`), add `failed=()`, the `try` helper and the `report_failed` function (design.md) next to `step`/`fetch` in `scripts/user.sh`
- [x] 1.2 Move "Session services (systemd --user)" right after "Config files -> ~/.config", body unchanged, with the `DBUS_SESSION_BUS_ADDRESS` fallback export (now in the GTK step) moved just above it
- [x] 1.3 Move "Check niri config" right after it and run `niri validate` through `try`

## 2. Wrap optional steps
- [x] 2.1 Extra cursors: replace the `|| echo` with `try`
- [x] 2.2 Font: extract into a temp dir, move to `$font_dir` only on success, wrapped in `try`; `fc-cache` stays outside
- [x] 2.3 awww build and Waypaper venv/pip: each its own `try` function
- [x] 2.4 mise (installer + `mise install -y`)
- [x] 2.5 fisher: replace the ad-hoc fallback messages with `try` (temp file still removed)
- [x] 2.6 mpv uosc + thumbfast; thumbfast downloads to a temp file and is `mv`d into place only on success
- [x] 2.7 herdr, fastfetch, satty; split fastfetch's `mv ... && rm -rf "$tmp_ff"` into separate lines
- [x] 2.8 Claude Code installer and Orca clone + install.sh (two `try` entries)
- [x] 2.9 In every wrapped function: a temp file/dir is removed by `trap 'rm -rf "$tmp"' EXIT` set right after creating it (font, awww, fisher, uosc, thumbfast, fastfetch, satty), and no command that can fail sits on the left of `&&`/`||`
- [x] 2.10 Check that no wrapped function sets a variable used after it (subshell)
- [x] 2.11 Godot (added on main after the proposal): `install_godot` in its own `try "godot"` entry, latest-version lookup inside the step, temp dir removed by the EXIT trap; icon and MIME fallbacks stay soft

## 3. Summary
- [x] 3.1 Call `report_failed` as the last line, after the "User part done" note

## 4. Verification
- [x] 4.1 `orca-lc gate` passes (shellcheck -S error on all shell scripts); `shellcheck scripts/user.sh` adds no new warnings over main
- [x] 4.2 Static order check: in `scripts/user.sh` the `systemctl --user enable` line comes after the dotfiles loop and before the first call to `fetch` (not the `fetch()` definition), the first `git clone` and the first `pip install`
- [x] 4.3 Stubbed check of the try helper (Done when, without a fresh install): a scratch script in the session scratchpad extracts both functions from `scripts/user.sh` (`sed -n -e '/^try() {/,/^}/p' -e '/^report_failed() {/,/^}/p'`), defines `step`, `here`, `args` and `failed=()` itself, runs under `set -euo pipefail` with stub steps — one passing, one whose first command fails in a pipe followed by a marker echo, one plain `false` — and asserts: the marker is not printed, the steps after the failures run, `report_failed` lists both failed names and the re-run command with `%q`-quoted arguments (test one argument containing a space), and the exit status is 1; with only passing stubs, `report_failed` prints nothing and the script exits 0
- [x] 4.4 Manual, for the user on a fresh-install VM (not required for merge): run user.sh with the network cut after the dotfiles step (e.g. `sudo unshare -n sudo -u "$USER" --preserve-env=XDG_RUNTIME_DIR,DBUS_SESSION_BUS_ADDRESS bash scripts/user.sh`, or unplug the network at that step) and confirm `systemctl --user is-enabled waybar swaync swayidle cliphist` and the failure summary; when run through `./setup.sh`, also its install summary — waived: user decided not to run it for this PR

## 5. setup.sh install summary
- [x] 5.1 user.sh: add the `note` helper next to `step`; `step` notes `step "$*"`, `try` notes `failed "$name"` on a failure, and the script notes `finished` right before the final `report_failed` call (design.md "setup.sh final report")
- [x] 5.2 setup.sh: create the status file (`mktemp`, removed by an EXIT trap); run system.sh with `|| sys_rc=$?`, and user.sh only when it succeeded, with `SETUP_STATUS="$status"` and `|| user_rc=$?`
- [x] 5.3 setup.sh: print the "Install summary" (system.sh line; user.sh `ran`/`FAILED` lines read up to `finished`; the stopped-during line when there is no `finished` and user.sh failed; `user.sh: not run` when system.sh failed), then "All done ..." only when both are 0, else the "Not complete" line; exit with the first non-zero status

## 6. Verification of the install summary
- [x] 6.1 `orca-lc gate` passes; `shellcheck setup.sh scripts/user.sh` adds no new warnings over main
- [x] 6.2 Stubbed check of setup.sh's summary: in the session scratchpad, copy setup.sh next to stub `scripts/system.sh` and `scripts/user.sh` (the stub user.sh extracts `note`, `step`, `try` and `report_failed` from the real user.sh with the same sed ranges as 4.3 and drives stub steps), with a `sudo` stub first in PATH that runs its arguments, stdin not a terminal so setup.sh asks nothing; run four cases (all ok; an optional step failing; user.sh aborting on a local step; system.sh failing) and assert the summary lines, "All done" only in the first case, and the exit status (0 only in the first)
- [x] 6.3 user.sh run without `SETUP_STATUS` writes no status file (covered by the 4.3 harness with the variable unset)

## 7. OpenSpec project setup
- [x] 7.1 Run `openspec init --tools none --no-animation .` at the repo root (no AI-tool integrations; existing `openspec/changes/` is kept). Commit only what it adds: `openspec/config.yaml` (schema: spec-driven, comment-only template), `openspec/specs/.gitkeep`, `openspec/changes/archive/.gitkeep`; nothing outside `openspec/`
- [x] 7.2 `openspec validate user-sh-optional-steps --strict` still passes after the init
