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
2. Session services (systemd --user) (moved, unchanged body)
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
| herdr | network |
| fastfetch upstream build | network |
| satty | network |
| Claude Code installer | network |
| Orca clone + install.sh | network |

Local-only steps (wallpaper copy, Papirus recolour, gsettings, flatpak
overrides, btop, Firefox, bat cache, Nemo, Text Editor, fuzzel entries) stay
as they are: a failure there is a real bug and still aborts.

### Summary and exit

After "User part done" and the weather note:

```
==> Some optional steps failed
  - herdr
  - satty
Re-run when online: scripts/user.sh --notifications=swaync
```

then `exit 1`. The re-run line is `$here/scripts/user.sh` followed by the
original arguments (saved before parsing). Every step is idempotent (the
script header already says it is safe to re-run), so one re-run command covers
every failed step.

### Font re-run fix

Today `mkdir -p "$font_dir"` precedes the download, so a failed download
leaves an empty directory and the `[ ! -d "$font_dir" ]` guard skips it on the
re-run that the summary recommends. The step extracts into a temporary
directory and moves it to `$font_dir` only after `tar` succeeded. `fc-cache`
stays outside `try`.

## Decisions

- Move Session services and Check niri config right after the dotfiles step, before any network step — decided: propose (recommended; user delegated unattended run)
- `try <name> <cmd...>` runs the step in a subshell with errexit re-enabled outside any `if`/`||` context, so a multi-command step stops at its first failure — decided: propose (recommended; user delegated unattended run)
- Each wrapped section becomes a named function defined above its `try` call; `step` headers stay outside — decided: propose (recommended; user delegated unattended run)
- Wrap every network step listed in the table, including font, awww and Waypaper which the issue does not name — decided: propose (recommended; user delegated unattended run)
- `niri validate` goes through `try`: a config error is reported in the summary and in the exit status but no longer blocks the remaining steps — decided: propose (recommended; user delegated unattended run)
- Local-only steps stay fatal under `set -e` — decided: propose (recommended; user delegated unattended run)
- Fisher's and extra cursors' ad-hoc `|| echo` fallbacks are replaced by `try`, so every failure lands in one summary — decided: propose (recommended; user delegated unattended run)
- Summary prints failed step names and one re-run command (`scripts/user.sh` with the original arguments), then `exit 1`; no failures means unchanged output and exit 0 — decided: propose (recommended; user delegated unattended run)
- Fix the font step's empty-directory guard so the advertised re-run actually retries it; other guards already retry after a failure (herdr is not executable until `chmod`, Waypaper checks the binary, git clone cleans up) — decided: propose (recommended; user delegated unattended run)
- `setup.sh` is not changed; it stops after a failing user.sh, which now happens only after the summary — decided: propose (recommended; user delegated unattended run)
- No offline pre-check or skip-when-offline mode; `curl --retry 3` stays as is — decided: propose (recommended; user delegated unattended run)
- Verification without a fresh install: gate + a scratch harness that extracts `try` from user.sh and drives it with stub steps, plus a static order check; the real `unshare -n` run is a manual check for the user — decided: propose (recommended; user delegated unattended run)

## Risks

- A wrapped step that sets a variable used later would silently lose it in the
  subshell. None does today; the apply task list checks it.
- Exiting 1 at the end makes setup.sh skip its "All done" line on a partial
  run; the summary just above says what to do.
