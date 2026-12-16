# Tasks: firefox-userchrome-tokens

## 1. userChrome.css
- [x] 1.1 Rename the palette variables to `--umbra-surface0`, `--umbra-surface1`, `--umbra-subtext`, `--umbra-amber` and update every use (design.md, palette block)
- [x] 1.2 Replace the `:root` overrides with the 161 tokens from the design.md table; drop `--tab-loading-fill`; keep the live tokens
- [x] 1.3 ~~Add the `#urlbar, #searchbar` rule (field tokens) and~~ replace the `menupopup, panel` rule with the `--panel-*-color` tokens (the `#urlbar, #searchbar` rule: superseded by 3.2, which deleted it)
- [x] 1.4 Reduce `.tab-background:is([selected], [multiselected])` to the amber outline; retarget the two `#urlbar-background` rules to `#urlbar > .urlbar-background` and `#urlbar[focused] > .urlbar-background`, ~~same declarations~~ with the new palette names (declarations: superseded by 3.1, which left only `border-color`)
- [x] 1.5 Header comment: palette source, "checked against Firefox 161" (162 since 4.5), the re-check command

## 2. Verification
- [x] 2.1 `orca-lc gate` passes (no shell or Python files change)
- [x] 2.2 Extract the `.css` files of both `omni.ja` into the scratchpad; every non-`--umbra-` property `userChrome.css` sets has at least one match for `var\(--name[,) ]` (anchored, so a dead name cannot pass on a longer live name's prefix). Paste the per-name counts in the commit body
- [x] 2.3 `grep -E -- '--umbra-(violet|surface|sub|gold)\b' dotfiles/firefox/chrome/userChrome.css` finds nothing (`surface0`/`surface1`/`subtext` excluded by the word boundary)
- [ ] 2.4 Manual, for the user: copy the file into the profile's `chrome/`, disable the Umbra theme in `about:addons`, restart Firefox, and check the toolbar, URL bar (focused and not), a menu, the hamburger panel and the selected tab against the spec; re-enable the theme and check nothing changed

## 3. Review fixes
- [x] 3.1 Remove `background-color` from `#urlbar > .urlbar-background`; keep its `border-color` and the `#urlbar[focused] > .urlbar-background` rule (design.md, Selectors)
- [x] 3.2 Delete the `#urlbar, #searchbar` rule
- [x] 3.3 Add a one-line comment above `menupopup, panel` saying Firefox redefines the panel tokens there (~~`global/popup.css:12-15`~~ `13-16`: updated by 4.5)
- [x] 3.4 Header re-check command: send unzip's stderr to `/dev/null` and end with `rm -rf "$d"`; run it once from `dotfiles/firefox/chrome/` and confirm every count is non-zero and no temp dir is left
- [x] 3.5 `orca-lc gate` passes

## 4. Review fixes, round 2
- [x] 4.1 Mark the parts of 1.3 and 1.4 that 3.1/3.2 superseded, so the ticks match the code
- [x] 4.2 Comment on the two `.urlbar-background` rules: they repeat the field-border tokens on purpose, as the fallback design.md describes
- [x] 4.3 Split the header re-check command over several comment lines with `\` continuations; run it from `dotfiles/firefox/chrome/` and confirm 27 non-zero counts
- [x] 4.4 `--umbra-surface0` is never read: keep it (the spec's palette scenario names it) with a comment saying it is kept so the palette matches
- [x] 4.5 Firefox 162: re-check the names against 162; the header, the panel comment (`global/popup.css:13-16`), proposal.md and the spec scenario name 162
- [x] 4.6 design.md: `--toolbar-field-focus-color` is still read once in 162 (`smartbar.css:54`, the in-page smartbar, out of scope); fix the token table and the Context list
- [x] 4.7 `orca-lc gate` passes
- [x] 4.8 design.md: the panel-token Context bullet cites `global/popup.css:13-16` (162), and the Approach no longer calls the multi-line re-check command a one-line grep
- [x] 4.9 Mark 3.3's `global/popup.css:12-15` as updated to `13-16` by 4.5, and add the 162 reference next to it in design.md's round-1 Decisions entry
