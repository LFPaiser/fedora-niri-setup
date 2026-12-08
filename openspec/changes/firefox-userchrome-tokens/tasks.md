# Tasks: firefox-userchrome-tokens

## 1. userChrome.css
- [x] 1.1 Rename the palette variables to `--umbra-surface0`, `--umbra-surface1`, `--umbra-subtext`, `--umbra-amber` and update every use (design.md, palette block)
- [x] 1.2 Replace the `:root` overrides with the 161 tokens from the design.md table; drop `--tab-loading-fill`; keep the live tokens
- [x] 1.3 Add the `#urlbar, #searchbar` rule (field tokens) and replace the `menupopup, panel` rule with the `--panel-*-color` tokens
- [x] 1.4 Reduce `.tab-background:is([selected], [multiselected])` to the amber outline; retarget the two `#urlbar-background` rules to `#urlbar > .urlbar-background` and `#urlbar[focused] > .urlbar-background`, same declarations with the new palette names
- [x] 1.5 Header comment: palette source, "checked against Firefox 161", the re-check command

## 2. Verification
- [x] 2.1 `orca-lc gate` passes (no shell or Python files change)
- [x] 2.2 Extract the `.css` files of both `omni.ja` into the scratchpad; every non-`--umbra-` property `userChrome.css` sets has at least one match for `var\(--name[,) ]` (anchored, so a dead name cannot pass on a longer live name's prefix). Paste the per-name counts in the commit body
- [x] 2.3 `grep -E -- '--umbra-(violet|surface|sub|gold)\b' dotfiles/firefox/chrome/userChrome.css` finds nothing (`surface0`/`surface1`/`subtext` excluded by the word boundary)
- [ ] 2.4 Manual, for the user: copy the file into the profile's `chrome/`, disable the Umbra theme in `about:addons`, restart Firefox, and check the toolbar, URL bar (focused and not), a menu, the hamburger panel and the selected tab against the spec; re-enable the theme and check nothing changed

## 3. Review fixes
- [ ] 3.1 Remove `background-color` from `#urlbar > .urlbar-background`; keep its `border-color` and the `#urlbar[focused] > .urlbar-background` rule (design.md, Selectors)
- [ ] 3.2 Delete the `#urlbar, #searchbar` rule
- [ ] 3.3 Add a one-line comment above `menupopup, panel` saying Firefox redefines the panel tokens there (`global/popup.css:12-15`)
- [ ] 3.4 Header re-check command: send unzip's stderr to `/dev/null` and end with `rm -rf "$d"`; run it once from `dotfiles/firefox/chrome/` and confirm every count is non-zero and no temp dir is left
- [ ] 3.5 `orca-lc gate` passes
