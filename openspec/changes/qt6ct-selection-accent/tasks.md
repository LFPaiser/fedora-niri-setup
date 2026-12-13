# Tasks: qt6ct-selection-accent

## 1. Colour scheme
- [ ] 1.1 `dotfiles/config/qt6ct/colors/Umbra.conf`: in active and inactive, Highlight (12) → `#ff57235a`, HighlightedText (13) → `#fffdf0dc`
- [ ] 1.2 Append Accent (21): `#ffe0a050` to active and inactive, `#ff7d5a80` to disabled
- [ ] 1.3 In all rows replace `#ff2e0b38` → `#ff3a1544`, `#ff0a0110` → `#ff14031a`, `#ffffffff` → `#fffdf0dc`, `#ff6a3a6e` → `#ff7d5a80`; the result matches the rows in design.md

## 2. Verify
- [ ] 2.1 Each row has 22 entries
- [ ] 2.2 Every colour in `Umbra.conf` (lower-cased, alpha dropped) appears in `dotfiles/config/waybar/colors.css`
- [ ] 2.3 Run the Orca gate (`orca-lc gate`)
- [ ] 2.4 If a graphical session is available: copy the file to `~/.config/qt6ct/colors/`, open Gwenview or fcitx5-configtool, confirm a selected row is `#57235a` with light text; otherwise note in the report that the visual check is left for the user
