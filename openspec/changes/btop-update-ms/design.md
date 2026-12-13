# Design: btop-update-ms

## Context

- `scripts/user.sh:229-235`: if `~/.config/btop/btop.conf` exists, `sed`
  replaces the `color_theme = ...` line; otherwise the file is created with that
  one line. When the file exists without a `color_theme` line, the `sed`
  matches nothing and the theme is silently not set.
- `~/.config/btop/` always exists by then: the dotfiles loop
  (`scripts/user.sh:84`) installs `dotfiles/config/btop/themes/umbra.theme`
  earlier in the run.
- btop rewrites the whole `btop.conf` on exit, every key as `key = value`
  (`update_ms = 300`, unquoted integer). A partial file is accepted; missing
  keys take btop's defaults.
- btop's `-u/--update <ms>` sets the rate for that run only.
- The sistema workspace starts btop as `term btop btop`
  (`dotfiles/local-bin/sistema:55`); waybar's CPU and memory modules start
  `ghostty -e btop` on click (`dotfiles/config/waybar/modules.jsonc:50,52`).

## Goals / Non-Goals

Goals: after a re-run of `user.sh`, `btop.conf` has `update_ms = 2000` and
`color_theme = "umbra"`, whatever state the file was in.

Non-goals: pausing btop while its workspace is hidden; `theme_background`;
any other btop setting; managing the whole `btop.conf` as a dotfile (btop
rewrites it on exit, which is why only single keys are ours).

## Design

### `scripts/user.sh`, step "btop"

Replace the step with a small helper that sets one key, used for both keys:

```bash
step "btop: Umbra theme, 2 s refresh"
# btop rewrites btop.conf on exit, so only these keys are ours: each line is
# replaced if present, appended if not. update_ms: btop's default; a faster
# refresh keeps the sistema workspace's Ghostty window redrawing (#191).
btop_conf=~/.config/btop/btop.conf
btop_set() {
    if grep -q "^$1 = " "$btop_conf" 2>/dev/null; then
        sed -i "s/^$1 = .*/$1 = $2/" "$btop_conf"
    else
        echo "$1 = $2" >> "$btop_conf"
    fi
}
btop_set color_theme '"umbra"'
btop_set update_ms 2000
```

- Appending to a missing file creates it, so the old `else` branch goes away.
- Keys and values are fixed strings with no `/`, `&` or regex metacharacters
  that matter in the `sed` expression.
- Exact names (`btop_conf`, `btop_set`) and wording are apply's choice; the
  behaviour above is what the spec fixes.

### `README.md`

In the Shell row (line 222), `btop` becomes `btop (Umbra theme, 2 s refresh)`
or similar wording.

## Verification

- Gate: `orca-lc gate` (shellcheck over `user.sh`).
- The btop step run on its own against three scratch `btop.conf` states, with
  `HOME` pointed at a scratch dir: no file; a file from btop with
  `update_ms = 300` and another theme; a file with neither key. Each ends with
  exactly one `color_theme = "umbra"` and one `update_ms = 2000` line, and other
  lines untouched.
- On the VM, after the user re-runs setup (outside apply): `grep update_ms
  ~/.config/btop/btop.conf` shows 2000 and the btop Ghostty window
  (`--title=btop`) stays well under 5 % CPU. This is the issue's "done when";
  it is left for the user, as apply has no VM.

## Decisions

- The rate is set in `btop.conf` by `user.sh`, not by `-u 2000` in the sistema launcher: it meets the issue's "done when" (btop.conf ≥ 1000 after a re-run) and covers every btop the user opens — propose (delegated: user away)
- The value is 2000 ms, btop's own default — propose (delegated: user away)
- `dotfiles/local-bin/sistema` is not changed; adding `-u` there would duplicate the setting — propose (delegated: user away)
- Each managed key is replaced if present and appended if missing, so `color_theme` is also fixed for a `btop.conf` that lacks it — propose (delegated: user away)
- A re-run resets an interactively changed rate to 2000, the same as it does for `color_theme` today — propose (delegated: user away)
- `theme_background = False` is not part of this change: it is a look change the issue leaves open ("possibly"), so it goes to the user via the orchestrator — propose (delegated: user away)
- The CPU measurement on the VM is a manual check for the user after a re-run, not an apply task — propose (delegated: user away)
- README's Shell row mentions the 2 s refresh — propose (delegated: user away)

## Risks

- A user who wants the fast refresh gets 2 s back on every re-run; they can
  change it in btop for the session. Acceptable, and the same trade-off the
  theme already makes.
