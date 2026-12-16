# firefox: rename userChrome.css overrides to the Firefox 161 tokens

Ticket: FDRN-206 (GitHub issue #206)

## Why

Most custom properties set in `dotfiles/firefox/chrome/userChrome.css:7-33` were
renamed in recent Firefox releases, so they do nothing. Only the AMO theme
(`dotfiles/firefox/umbra-theme/manifest.json`) and the two selector rules
(`.tab-background`) still colours the chrome; the `#urlbar-background` rules
match nothing, since Firefox 161 renders that element as
`<div class="urlbar-background">` (no id). With the theme off, Firefox's default
colours show. The file also calls `#57235a`
`--umbra-violet`, but in the palette (`dotfiles/config/waybar/colors.css`) that
colour is `surface1`; `violet` is `#b48ee0`.

The issue was written against Firefox 160. Every name below was checked
against `firefox-161.0-1.fc44`'s `omni.ja` and `browser/omni.ja`, and checked
again against `firefox-162.0-1.fc44`, the package installed now.

## What Changes

- Every override uses a token Firefox 161 and 162 still read (table in design.md).
  The full set stays, including what the AMO theme also sets, so the toolbar,
  URL bar and panels keep Umbra colours with the theme off.
- Panel tokens, which Firefox redefines below `:root`, are also set on
  `menupopup, panel`. The URL-bar field tokens are read from `:root` in 161, so
  they are set there only.
- `--tab-loading-fill` is dropped (no successor; the theme's `tab_loading`
  covers it).
- The local palette names follow `waybar/colors.css`: `--umbra-violet` →
  `--umbra-surface1`, `--umbra-surface` → `--umbra-surface0`, `--umbra-sub` →
  `--umbra-subtext`, `--umbra-gold` → `--umbra-amber`.
- The two URL-bar rules are retargeted from `#urlbar-background` (gone in 161)
  to `#urlbar > .urlbar-background` and `#urlbar[focused] > .urlbar-background`,
  and set only the border colour; the background comes from the field tokens.
- The selected tab keeps its amber outline (selector rule); its background moves
  to the `--tab-background-color-selected` token.
- A header comment names Firefox 162 as the version the token names were
  checked against, and how to re-check them.

## Out of scope

- A reusable script that checks the token names against `omni.ja` after each
  Firefox upgrade (follow-up for the orchestrator).
- `userContent.css`, `user.js`, the AMO theme manifest.

## Impact

- `dotfiles/firefox/chrome/userChrome.css` only. `scripts/user.sh` already
  installs it into each profile; the user re-runs it (or copies the file) and
  restarts Firefox.
