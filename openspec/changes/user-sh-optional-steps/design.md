# Design: user-sh-optional-steps

## Context

`scripts/user.sh` (293 lines) is one linear `set -euo pipefail` script made of
`step "..."` sections. The only failure-tolerant sections today are extra
cursors (`:79`, `|| echo`) and fisher (`:183-192`). Session services
(`:279-286`) and `niri validate` (`:288-289`) are last.

## Approach

### Order

New order of the opening sections:

1. Config files -> ~/.config (unchanged)
2. Session services (systemd --user) (moved, unchanged body), preceded by the
   `DBUS_SESSION_BUS_ADDRESS` fallback export that today sits in the GTK theme
   step (`:112-114`), so `systemctl --user` keeps finding the bus when
   `XDG_RUNTIME_DIR` is unset; the GTK step's `gsettings` calls still see it
3. Check niri config (moved, now through `try`)
4. everything else in its current order

### `try` helper

```bash
failed=()
try() { # name cmd...: run an optional step; a failure is recorded, not fatal
    local name=$1 rc; shift
    set +e
    ( set -e; "$@" )
    rc=$?
    set -e
    [ "$rc" -eq 0 ] || { failed+=("$name"); echo "  $name failed: continuing"; }
}
```

`set -e` is ignored inside anything run in an `if`/`||`/`&&` context, so the
helper must not call `"$@"` there: it switches errexit off, runs the step in a
plain subshell that turns errexit back on, and reads `$?`. A multi-command step
therefore stops at its first failing command (pipefail included) and only that
step is skipped. Checked in a scratch script: a failing `false | cat` inside a
wrapped function stops the function, the next step runs, and the name is
recorded. The subshell means a step cannot set variables for later steps; none
of the wrapped steps does (their `tmp` variables are local to the step).

Each optional section becomes a function named after it (e.g. `install_herdr`)
defined right above its `try` call, keeping the `step` header outside so the
output reads as today.

Inside a wrapped function every command that can fail is its own statement:
no `a && b` where `a` may fail, because errexit ignores a failure on the left of
`&&`/`||` even inside the subshell. The fastfetch step's
`mv ... && rm -rf "$tmp_ff"` (`:251`) becomes two lines for that reason, so a
failed `mv` stops the step instead of being reported as success.

A function that makes a temporary file or directory removes it with
`trap 'rm -rf "$tmp"' EXIT` set right after creating it. The trap belongs to
the step's subshell, so it runs whether the step succeeds or fails, and a
failed step leaves no temp files behind (awww's leftover would hold a cargo
target). This covers awww, uosc, fastfetch, satty, the font temp dir and
fisher's temp file.

### Steps wrapped in `try`

| Step | Why optional |
|---|---|
| Check niri config (`niri validate`) | a config error must not block the rest; still reported |
| Extra cursors (`cursors.sh`) | network |
| Font: JetBrainsMono Nerd Font download | network |
| awww build (git clone + cargo) | network |
| Waypaper venv + pip | network |
| mise install + `mise install -y` | network |
| fisher + `fisher update` | network |
| mpv uosc + thumbfast | network |
| Godot (`--godot`: latest-version lookup, editor, icon, MIME, export templates) | network; added on main after the proposal |
| herdr | network |
| fastfetch upstream build | network |
| satty | network |
| Claude Code installer | network |
| Orca clone + install.sh | network |

Local-only steps (wallpaper copy, Papirus recolour, gsettings, flatpak
overrides, btop, Firefox, bat cache, Nemo, Text Editor, fuzzel entries) stay
as they are: a failure there is a real bug and still aborts.

### Summary and exit

The summary is a function, `report_failed`, defined next to `try` and called
as the last line of the script, after "User part done" and the weather note:

```bash
args=("$@")   # saved before argument parsing
report_failed() { # print failed steps and the re-run command; exit 1 if any
    [ "${#failed[@]}" -eq 0 ] && return 0
    step "Some steps failed"
    printf '  - %s\n' "${failed[@]}"
    printf 'Fix the cause (network, niri config) and re-run:\n  %q' "$here/scripts/user.sh"
    [ "${#args[@]}" -eq 0 ] || printf ' %q' "${args[@]}"
    printf '\n'
    exit 1
}
```

Example output:

```
==> Some steps failed
  - herdr
  - satty
Fix the cause (network, niri config) and re-run:
  /home/me/fedora-niri-setup/scripts/user.sh --notifications=swaync
```

The header is neutral because a failed entry may be `niri validate`, not a
download. The path is always the absolute `$here/scripts/user.sh`, and the
path and arguments are printed with `%q` so the line pastes safely. Every step
is idempotent (the script header already says it is safe to re-run), so one
re-run command covers every failed step. Being a function, it can be extracted
and tested together with `try` (tasks.md 4.3).

### Re-run fixes (font, thumbfast)

The re-run the summary recommends must retry each failed step, so no step may
leave behind what its guard reads as "installed":

- Font: today `mkdir -p "$font_dir"` precedes the download, so a failed
  download leaves an empty directory and the `[ ! -d "$font_dir" ]` guard
  skips it on the re-run. The step extracts into a temporary directory next
  to `$font_dir` (same filesystem, so the move is a rename and never a partial
  copy) and moves it to `$font_dir` only after `tar` succeeded. `fc-cache` stays outside
  `try`.
- thumbfast (`:201-202`): `curl -o` writes straight to
  `~/.config/mpv/scripts/thumbfast.lua`, guarded by `[ -f ... ]`; curl keeps
  a partial file when a transfer drops midway, so the re-run would skip it.
  The step downloads to a temporary dotfile in `~/.config/mpv/scripts` (same
  filesystem, so the move is a rename) and `mv`s it into place only after
  curl succeeded.

The other guards already retry after a failure: herdr's file is not executable
until `chmod`, so `command -v herdr` misses it; Waypaper checks the venv's
`waypaper` binary, which pip writes last; uosc checks `main.lua`, which only a
completed `unzip` creates; fastfetch and satty check their installed binaries,
which are moved in only after extraction; awww checks `awww-daemon`, installed
after the build; mise checks its binary; `git clone` removes a failed clone,
so Orca's `.git` check retries.

### setup.sh final report

The user asked that setup.sh's final print say what ran and what didn't during
the install. Today setup.sh runs `sudo bash scripts/system.sh` then
`bash scripts/user.sh` under `set -e`, so a failure in either skips its
"All done" line and nothing sums up the run.

Mechanism: a status file, one line per event, written by user.sh only when
setup.sh asks for it.

- setup.sh: `status=$(mktemp)` with an EXIT trap removing it. It runs system.sh
  as `sudo bash ... || sys_rc=$?`; only when `sys_rc` is 0 does it run
  `SETUP_STATUS=$status bash scripts/user.sh ... || user_rc=$?`. Then it prints
  the report and exits with the first non-zero status (0 when both are 0).
- user.sh: `note() { [ -z "${SETUP_STATUS:-}" ] || printf '%s\t%s\n' "$1" "$2" >> "$SETUP_STATUS"; }`.
  `step` calls `note step "$*"`; `try` calls `note failed "$name"` on a
  failure; just before its last line, `report_failed`, the script calls
  `note finished ""`. setup.sh's renderer stops reading at `finished`, so the
  "Some steps failed" header that `report_failed` prints through `step` is not
  listed as a step. Run on its own, user.sh writes nothing.
- setup.sh's report (an awk over the file), for example:

```
==> Install summary
system.sh: completed
user.sh:
  ran     Config files -> ~/.config
  ran     Session services (systemd --user)
  ...
  ran     herdr (terminal workspace manager for coding agents)
  FAILED  herdr
  ...
Not complete: fix the cause and re-run the command user.sh printed above.
```

  - each `step` line prints as `ran <header>`, each `failed` line as
    `FAILED <name>` right under the step it belongs to;
  - no `finished` line and `user_rc` non-zero: `user.sh stopped during the last
    step above (exit N); the steps after it did not run`;
  - system.sh failed: `system.sh: failed (exit N)` and `user.sh: not run`;
  - everything succeeded: the summary, then today's "All done. Reboot ..."
    line; otherwise `Not complete: ...` in its place. A user.sh that stopped
    before its own summary gets `re-run ./setup.sh` instead.

system.sh is not instrumented: it has no optional steps and stops on any
failure, so "completed" or "failed (exit N)" is all it can report; listing its
steps is a follow-up.

## Decisions

- Move Session services and Check niri config right after the dotfiles step, before any network step — decided: propose (recommended; user delegated unattended run)
- `try <name> <cmd...>` runs the step in a subshell with errexit re-enabled outside any `if`/`||` context, so a multi-command step stops at its first failure — decided: propose (recommended; user delegated unattended run)
- Each wrapped section becomes a named function defined above its `try` call; `step` headers stay outside — decided: propose (recommended; user delegated unattended run)
- Wrap every network step listed in the table, including font, awww and Waypaper which the issue does not name — decided: propose (recommended; user delegated unattended run)
- `niri validate` goes through `try`: a config error is reported in the summary and in the exit status but no longer blocks the remaining steps — decided: propose (recommended; user delegated unattended run)
- Local-only steps stay fatal under `set -e` — decided: propose (recommended; user delegated unattended run)
- Fisher's and extra cursors' ad-hoc `|| echo` fallbacks are replaced by `try`, so every failure lands in one summary — decided: propose (recommended; user delegated unattended run)
- Summary prints failed step names and one re-run command (`scripts/user.sh` with the original arguments), then `exit 1`; no failures means unchanged output and exit 0 — decided: propose (recommended; user delegated unattended run)
- Fix the font step's empty-directory guard and thumbfast's direct-to-final-path download (temp file, then `mv`) so the advertised re-run actually retries them; the other guards already retry (see "Re-run fixes") — decided: propose (recommended; proposal review finding)
- The summary is a function `report_failed`, called last, so the stub test can extract it with `try` — decided: propose (recommended; proposal review finding)
- The summary header is neutral ("Some steps failed"); the re-run line is the absolute `$here/scripts/user.sh` plus the original arguments, printed with `%q` — decided: propose (recommended; proposal review suggestion)
- The `DBUS_SESSION_BUS_ADDRESS` fallback export moves up with the session-services step — decided: propose (recommended; proposal review suggestion)
- Wrapped step functions remove their temporary files with an EXIT trap set inside the step, and split `a && b` chains so every failure stops the step (fastfetch's `mv && rm`) — decided: propose (recommended; proposal review suggestion)
- setup.sh's final print reports what ran and what didn't during the install (system.sh completed or failed, each user.sh step that ran, each failed step, where user.sh stopped), replacing "All done" unless everything succeeded — decided: user (setup.sh final print = what ran and what didn't)
- Mechanism: setup.sh passes a temp status file to user.sh in `SETUP_STATUS`; user.sh appends `step`/`failed`/`finished` lines through a `note` helper (nothing when the variable is unset); setup.sh runs both scripts with `|| rc=$?`, renders the file with awk and exits with the first non-zero status — decided: propose (recommended; mechanism for the user's requirement)
- Run `openspec init --tools none --no-animation` for the repo in this change, so `openspec/` gets its `config.yaml` (spec-driven schema) and `specs/` / `changes/archive/` folders — decided: user (yes to openspec init)
- No AI-tool integrations from init (`--tools none`): Orca's own skills already drive the workflow — decided: propose (recommended)
- system.sh is reported as one unit (completed / failed with exit code) and not instrumented; per-step reporting for it is a follow-up — decided: propose (recommended; keeps the change to user.sh and setup.sh)
- No offline pre-check or skip-when-offline mode; `curl --retry 3` stays as is — decided: propose (recommended; user delegated unattended run)
- Verification without a fresh install: gate + a scratch harness that extracts `try` from user.sh and drives it with stub steps, plus a static order check; the real `unshare -n` run is a manual check for the user — decided: propose (recommended; user delegated unattended run)

## Risks

- A wrapped step that sets a variable used later would silently lose it in the
  subshell. None does today; the apply task list checks it.
- Exiting 1 at the end makes setup.sh skip its "All done" line on a partial
  run; the summary just above says what to do.
