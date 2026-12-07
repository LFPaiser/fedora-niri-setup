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
- [ ] 2.8 Claude Code installer and Orca clone + install.sh (two `try` entries)
- [ ] 2.9 In every wrapped function: a temp file/dir is removed by `trap 'rm -rf "$tmp"' EXIT` set right after creating it (font, awww, fisher, uosc, thumbfast, fastfetch, satty), and no command that can fail sits on the left of `&&`/`||`
- [ ] 2.10 Check that no wrapped function sets a variable used after it (subshell)

## 3. Summary
- [ ] 3.1 Call `report_failed` as the last line, after the "User part done" note

## 4. Verification
- [ ] 4.1 `orca-lc gate` passes (shellcheck -S error on all shell scripts); `shellcheck scripts/user.sh` adds no new warnings over main
- [ ] 4.2 Static order check: in `scripts/user.sh` the `systemctl --user enable` line comes after the dotfiles loop and before the first call to `fetch` (not the `fetch()` definition), the first `git clone` and the first `pip install`
- [ ] 4.3 Stubbed check of the try helper (Done when, without a fresh install): a scratch script in the session scratchpad extracts both functions from `scripts/user.sh` (`sed -n -e '/^try() {/,/^}/p' -e '/^report_failed() {/,/^}/p'`), defines `step`, `here`, `args` and `failed=()` itself, runs under `set -euo pipefail` with stub steps — one passing, one whose first command fails in a pipe followed by a marker echo, one plain `false` — and asserts: the marker is not printed, the steps after the failures run, `report_failed` lists both failed names and the re-run command with `%q`-quoted arguments (test one argument containing a space), and the exit status is 1; with only passing stubs, `report_failed` prints nothing and the script exits 0
- [ ] 4.4 Manual, for the user on a fresh-install VM (not required for merge): run user.sh with the network cut after the dotfiles step (e.g. `sudo unshare -n sudo -u "$USER" --preserve-env=XDG_RUNTIME_DIR,DBUS_SESSION_BUS_ADDRESS bash scripts/user.sh`, or unplug the network at that step) and confirm `systemctl --user is-enabled waybar swaync swayidle cliphist` and the failure summary
