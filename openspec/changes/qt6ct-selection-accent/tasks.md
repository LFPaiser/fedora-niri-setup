# Tasks: qt6ct-selection-accent

## 1. Colour scheme
- [x] 1.1 `dotfiles/config/qt6ct/colors/Umbra.conf`: in active and inactive, Highlight (12) → `#ff57235a`, HighlightedText (13) → `#fffdf0dc`
- [x] 1.2 Append Accent (21): `#ffe0a050` to active and inactive, `#ff7d5a80` to disabled
- [x] 1.3 In all rows replace `#ff2e0b38` → `#ff3a1544`, `#ff0a0110` → `#ff14031a`, `#ffffffff` → `#fffdf0dc`, `#ff6a3a6e` → `#ff7d5a80`; the result matches the rows in design.md

## 2. Verify
- [x] 2.1 Each row has 22 entries
- [x] 2.2 Every colour in `Umbra.conf` (lower-cased, alpha dropped) appears in `dotfiles/config/waybar/colors.css`
- [x] 2.3 Run the Orca gate (`orca-lc gate`)
- [ ] 2.4 If a graphical session is available: copy the file to `~/.config/qt6ct/colors/`, open Gwenview or fcitx5-configtool, confirm a selected row is `#57235a` with light text; otherwise note in the report that the visual check is left for the user

Note on 2.4: checked partly in the apply session, without touching `~/.config`
(an isolated `XDG_CONFIG_HOME` whose `qt6ct.conf` points at this file):
fcitx5-configtool loads the scheme (Umbra colours, not Fusion's default), and
the current row's tint samples `#23092b`, which is `#57235a` at low alpha over
Base `#1c0624`, not amber. A fully selected row could not be produced by
keyboard input, so the check that a selected row is `#57235a` with light text
is left for the user after merge.
