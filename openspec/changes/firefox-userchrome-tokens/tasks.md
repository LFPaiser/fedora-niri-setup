# Tasks: firefox-userchrome-tokens

## 1. userChrome.css
- [x] 1.1 Rename the palette variables to `--umbra-surface0`, `--umbra-surface1`, `--umbra-subtext`, `--umbra-amber` and update every use (design.md, palette block)
- [x] 1.2 Replace the `:root` overrides with the 161 tokens from the design.md table; drop `--tab-loading-fill`; keep the live tokens
- [x] 1.3 Add the `#urlbar, #searchbar` rule (field tokens) and replace the `menupopup, panel` rule with the `--panel-*-color` tokens
- [ ] 1.4 Reduce `.tab-background:is([selected], [multiselected])` to the amber outline; retarget the two `#urlbar-background` rules to `#urlbar > .urlbar-background` and `#urlbar[focused] > .urlbar-background`, same declarations with the new palette names
- [ ] 1.5 Header comment: palette source, "checked against Firefox 161", the re-check command

## 2. Verification
- [ ] 2.1 `orca-lc gate` passes (no shell or Python files change)
- [ ] 2.2 Extract the `.css` files of both `omni.ja` into the scratchpad; every non-`--umbra-` property `userChrome.css` sets has at least one match for `var\(--name[,) ]` (anchored, so a dead name cannot pass on a longer live name's prefix). Paste the per-name counts in the commit body
- [ ] 2.3 `grep -E -- '--umbra-(violet|surface|sub|gold)\b' dotfiles/firefox/chrome/userChrome.css` finds nothing (`surface0`/`surface1`/`subtext` excluded by the word boundary)
- [ ] 2.4 Manual, for the user: copy the file into the profile's `chrome/`, disable the Umbra theme in `about:addons`, restart Firefox, and check the toolbar, URL bar (focused and not), a menu, the hamburger panel and the selected tab against the spec; re-enable the theme and check nothing changed
