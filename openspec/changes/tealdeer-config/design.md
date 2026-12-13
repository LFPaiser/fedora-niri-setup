# Design: tealdeer-config

## Context

- Fedora 44 ships tealdeer 1.7.3. `tldr --show-paths`: config
  `~/.config/tealdeer/config.toml`, cache `~/.cache/tealdeer`.
- Every file under `dotfiles/config/` is installed to `~/.config/` by the
  "Config files -> ~/.config" step of `scripts/user.sh`, so a new
  `dotfiles/config/tealdeer/config.toml` needs no install code.
- Umbra hex values, as in `dotfiles/config/starship.toml` and
  `dotfiles/config/vivid/themes/umbra.yml`: cream `#fdf0dc`, amber
  `#e0a050`, lilac `#c58bd6`, yellow `#f2cf8a`.
- Checked by hand on 1.7.3 with a scratch config and cache dir: the `rgb`
  colour syntax below is accepted and renders as 24-bit SGR
  (`ESC[38;2;253;240;220m` for the description); with `auto_update = true`
  and no cache, the first `tldr tar` downloads the cache
  ("Successfully updated cache.") and prints the page.
- `scripts/user.sh` already has the `try` helper (FDRN-002), and the
  `user-sh-optional-steps` spec requires each optional network step to run
  through it.

## Approach

### `dotfiles/config/tealdeer/config.toml`

```toml
# tealdeer (tldr): fetch the page cache when missing or stale; Umbra colours.
[updates]
auto_update = true

[style.description]
foreground = { rgb = { r = 253, g = 240, b = 220 } }  # cream

[style.command_name]
foreground = { rgb = { r = 224, g = 160, b = 80 } }   # amber

[style.example_code]
foreground = { rgb = { r = 197, g = 139, b = 214 } }  # lilac

[style.example_variable]
foreground = { rgb = { r = 242, g = 207, b = 138 } }  # yellow
```

`example_text` (the line describing each example) keeps the terminal's
default foreground, as the issue names no colour for it. No bold/underline
flags are set.

### `scripts/user.sh`

A new step right after "bat + delta: Umbra syntax theme" (another
CLI-tool cache step):

```bash
step "tealdeer: tldr page cache"
install_tldr_cache() { tldr --update; }
try "tldr cache" install_tldr_cache
```

The function wrapper matches the other `try` steps; calling
`try "tldr cache" tldr --update` directly is equally fine if apply prefers it.
It runs after the config step, so the config is in place when `tldr` runs.

## Decisions

- Cache download runs through `try`, not `|| true` as the issue suggested — propose (delegated: user away). The `user-setup` spec requires optional network steps to use `try`; a failure is listed at the end instead of hidden. `auto_update` still fetches the cache on first use if this step failed.
- Keep `tldr --update` in user.sh even though `auto_update` alone fetches a missing cache — propose (delegated: user away). The issue asks for it, and it moves the download off the first interactive call and onto install, where failures are reported.
- Place the step right after the bat cache step — propose (delegated: user away). Same kind of step; after the config step.
- Colours as 24-bit `rgb` values from the Umbra palette, not ANSI names — propose (delegated: user away). Matches the issue's palette names exactly; verified working on 1.7.3.
- `example_text` keeps the default foreground; no bold/underline — propose (delegated: user away). The issue names no style for them; smallest change.
- `auto_update_interval_hours` keeps the default (720) — propose (delegated: user away). The issue asks only for `auto_update = true`.

## Risks

- A terminal without truecolour would show approximate colours; ghostty and
  kitty, the configured terminals, support it.
- `auto_update` makes `tldr` reach the network once the cache is older than
  the interval; that is what the issue asks for.
