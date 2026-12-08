# Design: firefox-userchrome-tokens

## Context

- Checked against `firefox-161.0-1.fc44`: the `.css` files of
  `/usr/lib64/firefox/omni.ja` and `/usr/lib64/firefox/browser/omni.ja`,
  grepped for `var\(--X[,) ]` (uses) and `--X:` (definitions).
- Dead in 161 (0 uses, 0 definitions): `--toolbox-bgcolor(-inactive)`,
  `--toolbox-textcolor(-inactive)`, `--toolbar-bgcolor`, `--toolbar-color`,
  `--tab-selected-bgcolor/-textcolor`, `--toolbar-field-focus-background-color`,
  `--toolbar-field-color`, `--toolbar-field-focus-border-color`,
  `--urlbarView-highlight-*`, `--arrowpanel-*`, `--button-primary-*`,
  `--tab-loading-fill`, `--panel-background`, `--panel-color`.
- Still live, kept as they are: `--toolbar-field-background-color`,
  `--sidebar-background-color`, `--sidebar-text-color`, `--focus-outline-color`,
  `--color-accent-primary`, `--newtab-background-color`, `--lwt-tab-line-color`
  (read once by `tabbrowser/tabs.css:74` for `--tab-border-color-selected`).
- Where tokens are defined: toolbox/toolbar tokens on `:root`
  (`design-system/toolbar.css`); tab tokens on `:root, :host`
  (`tabbrowser/tab.tokens.css`); panel tokens are redefined on
  `:is(menupopup, panel)` (`global/popup.css:13`) and others; URL-bar field
  tokens are redefined on `#searchbar:focus-within`, `.urlbar[in-page]`
  (`urlbar.css:240-249`). A `:root` override does not reach an element that
  redefines the token, so those groups are also set on their elements.
- `.tab-background` takes `background-color: var(--tab-background-color-selected)`
  when selected (`tabs.css:1075`).

## Approach

Palette block at the top (names from `dotfiles/config/waybar/colors.css`):
`--umbra-crust #14031a`, `--umbra-mantle #1c0624`, `--umbra-base #26082f`,
`--umbra-surface0 #3a1544`, `--umbra-surface1 #57235a`, `--umbra-text #fdf0dc`,
`--umbra-subtext #d9c4b8`, `--umbra-amber #e0a050`.

Token map (all `!important`):

| Old (dead) | New (161) | Value |
|---|---|---|
| `--toolbox-bgcolor` | `--toolbox-background-color` | crust |
| `--toolbox-bgcolor-inactive` | `--toolbox-background-color-inactive` | crust |
| `--toolbox-textcolor` | `--toolbox-text-color` | text |
| `--toolbox-textcolor-inactive` | `--toolbox-text-color-inactive` | subtext |
| `--toolbar-bgcolor` | `--toolbar-background-color` | base |
| `--toolbar-color` | `--toolbar-text-color` | text |
| `--tab-selected-bgcolor` | `--tab-background-color-selected` | surface1 (as the theme's `tab_selected` and the old `.tab-background` rule) |
| `--tab-selected-textcolor` | `--tab-text-color-selected` | text |
| `--toolbar-field-background-color` | (unchanged) | mantle |
| `--toolbar-field-focus-background-color` | `--toolbar-field-background-color-focus` | crust |
| `--toolbar-field-color` | `--toolbar-field-text-color` | text |
| `--toolbar-field-focus-color` | `--toolbar-field-text-color-focus` | text |
| (was on the old `#urlbar-background` rule) | `--toolbar-field-border-color` | surface1 |
| `--toolbar-field-focus-border-color` | `--toolbar-field-border-color-focus` | amber |
| `--urlbarView-highlight-background` | `--urlbarview-background-color-selected` | surface1 |
| `--urlbarView-highlight-color` | `--urlbarview-text-color-selected` | text |
| `--arrowpanel-background` / `--panel-background` | `--panel-background-color` | mantle |
| `--arrowpanel-color` / `--panel-color` | `--panel-text-color` | text |
| `--arrowpanel-border-color` | `--panel-border-color` | surface1 |
| `--button-primary-bgcolor` | `--button-background-color-primary` | amber |
| `--button-primary-color` | `--button-text-color-primary` | crust |
| `--tab-loading-fill` | dropped | — |

The live tokens (`--sidebar-*`, `--focus-outline-color`,
`--color-accent-primary`, `--lwt-tab-line-color`, `--newtab-background-color`)
keep their current values under the renamed palette variables.

Selectors:

- `:root` — palette and every token above.
- `#urlbar, #searchbar` — the five `--toolbar-field-*` tokens again.
- `menupopup, panel` — the three `--panel-*` tokens again (replaces the old
  `--panel-background`/`--panel-color` rule).
- `.tab-background:is([selected], [multiselected])` — only
  `outline: 1px solid var(--umbra-amber) !important;` (the background now comes
  from the token).
- `#urlbar > .urlbar-background` / `#urlbar[focused] > .urlbar-background` —
  the old `#urlbar-background` rules, retargeted: in 161 the element is
  `<div class="urlbar-background"/>` with no id (`UrlbarInputBase.mjs:174`,
  styled at `urlbar.css:308`, and Firefox itself selects it as
  `#urlbar > .urlbar-background` at `urlbar.css:1063`). Same declarations
  (mantle background, surface1 border; amber border when focused), renamed
  palette variables. They are what userChrome does beyond the theme API, and
  they cover the border if `.urlbar-background` stops reading the field tokens.

Header comment: palette source, "Token names checked against Firefox 161
(`omni.ja` + `browser/omni.ja`)", and the one-line grep to re-check.

## Decisions

- With the theme off, the toolbar, URL bar and panels must still be Umbra: keep the full set of overrides under the 161 names, overlapping the AMO theme, instead of dropping what the theme covers — decided: user
- The header comment names Firefox 161 (installed and re-checked), not 160 — decided: user
- Rename all four local palette variables to the `waybar/colors.css` names (`surface0`, `surface1`, `subtext`, `amber`), not only `--umbra-violet` — decided: user
- Drop `--tab-loading-fill` with no replacement; no throbber selector rule — decided: user
- Retarget the two `#urlbar-background` rules to `#urlbar > .urlbar-background` and `#urlbar[focused] > .urlbar-background` (the id is gone in 161) instead of dropping them and relying on the field tokens alone — decided: user
- The `omni.ja` name check is a one-off verification task; a reusable checker script is a follow-up outside this ticket — decided: user

## Risks

- Firefox renames tokens again in a later release; the header names the version
  and the re-check command.
- An element below `:root` not listed here may redefine one of the tokens, so
  the override would not reach it there. The manual check with the theme off
  shows this; the fix is to add that selector.
