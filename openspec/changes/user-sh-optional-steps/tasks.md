# Tasks: user-sh-optional-steps

## 1. Helper and order
- [ ] 1.1 Save the original arguments, add `failed=()` and the `try` helper (design.md) next to `step`/`fetch` in `scripts/user.sh`
- [ ] 1.2 Move "Session services (systemd --user)" right after "Config files -> ~/.config", body unchanged
- [ ] 1.3 Move "Check niri config" right after it and run `niri validate` through `try`

## 2. Wrap optional steps
- [ ] 2.1 Extra cursors: replace the `|| echo` with `try`
- [ ] 2.2 Font: extract into a temp dir, move to `$font_dir` only on success, wrapped in `try`; `fc-cache` stays outside
- [ ] 2.3 awww build and Waypaper venv/pip: each its own `try` function
- [ ] 2.4 mise (installer + `mise install -y`)
- [ ] 2.5 fisher: replace the ad-hoc fallback messages with `try` (temp file still removed)
- [ ] 2.6 mpv uosc + thumbfast
- [ ] 2.7 herdr, fastfetch, satty
- [ ] 2.8 Claude Code installer and Orca clone + install.sh (two `try` entries)
- [ ] 2.9 Check that no wrapped function sets a variable used after it (subshell)

## 3. Summary
- [ ] 3.1 After the "User part done" note: when `failed` is non-empty, print the list and the re-run command with the original arguments, then `exit 1`

## 4. Verification
- [ ] 4.1 `orca-lc gate` passes (shellcheck -S error on all shell scripts); `shellcheck scripts/user.sh` adds no new warnings over main
- [ ] 4.2 Static order check: in `scripts/user.sh` the `systemctl --user enable` line comes after the dotfiles loop and before the first `fetch`, `git clone` and `pip` call
- [ ] 4.3 Stubbed check of the try helper (Done when, without a fresh install): a scratch script in the session scratchpad extracts `try` and the summary block from `scripts/user.sh` (`sed -n '/^try() {/,/^}/p'`), runs under `set -euo pipefail` with stub steps — one passing, one whose first command fails in a pipe followed by a marker echo, one plain `false` — and asserts: the marker is not printed, the steps after the failures run, the summary lists both failed names and the re-run command, and the exit status is 1; with only passing stubs, no summary and exit 0
- [ ] 4.4 Manual, for the user on a fresh-install VM (not required for merge): run user.sh with the network cut after the dotfiles step (e.g. `sudo unshare -n sudo -u "$USER" --preserve-env=XDG_RUNTIME_DIR,DBUS_SESSION_BUS_ADDRESS bash scripts/user.sh`, or unplug the network at that step) and confirm `systemctl --user is-enabled waybar swaync swayidle cliphist` and the failure summary
