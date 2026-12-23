# Design: qt6ct-selection-accent

## Context

qt6ct reads `active_colors`, `inactive_colors` and `disabled_colors` from
`Umbra.conf` (selected by `qt6ct.conf`'s `color_scheme_path`), one ARGB entry
per `QPalette::ColorRole` in role order. The installed versions are
qt6ct 0.11 (git 23a985f) and qt6-qtbase 6.11.2, whose `NColorRoles` is 22.

Role order: 0 WindowText, 1 Button, 2 Light, 3 Midlight, 4 Dark, 5 Mid,
6 Text, 7 BrightText, 8 ButtonText, 9 Base, 10 Window, 11 Shadow,
12 Highlight, 13 HighlightedText, 14 Link, 15 LinkVisited, 16 AlternateBase,
17 NoRole, 18 ToolTipBase, 19 ToolTipText, 20 PlaceholderText, 21 Accent.

Off-palette entries on main (45efd0f):

| Colour | Roles (rows) |
|---|---|
| `#2e0b38` | Mid, AlternateBase (all); Button (disabled) |
| `#0a0110` | Shadow (all) |
| `#ffffff` | BrightText (all) |
| `#6a3a6e` | Light (active, inactive) |

## Goals / Non-Goals

Goals:
- Selected rows in Qt apps use surface1 with text-coloured labels, like GTK.
- `Accent` is set explicitly, amber like GTK's `accent_color`.
- Every colour in `Umbra.conf` is defined in `dotfiles/config/waybar/colors.css`.

Non-Goals:
- Adding shades to the palette.
- qt5ct, Kvantum or any other Qt theming path.
- Changing roles other than those named here.

## Design

Rows after the change (entries 0–21):

```
active_colors=#fffdf0dc, #ff3a1544, #ff7d5a80, #ff57235a, #ff14031a, #ff3a1544, #fffdf0dc, #fffdf0dc, #fffdf0dc, #ff1c0624, #ff26082f, #ff14031a, #ff57235a, #fffdf0dc, #ffe0a050, #ffc58bd6, #ff3a1544, #ff26082f, #ff26082f, #fffdf0dc, #ff8f6a90, #ffe0a050
disabled_colors=#ff7d5a80, #ff3a1544, #ff57235a, #ff3a1544, #ff14031a, #ff3a1544, #ff7d5a80, #fffdf0dc, #ff7d5a80, #ff1c0624, #ff26082f, #ff14031a, #ff57235a, #ff7d5a80, #ff7d5a80, #ff7d5a80, #ff3a1544, #ff26082f, #ff26082f, #fffdf0dc, #ff57235a, #ff7d5a80
inactive_colors=<same as active_colors>
```

`Light` becomes overlay0 `#7d5a80` rather than surface1, so it stays lighter
than `Midlight` (`#57235a`) and bevels keep their order. Mid and
AlternateBase take surface0 as the ticket proposes; alternate rows
(`#3a1544` on `#1c0624`) stay distinct from selection (`#57235a`).

## Decisions

- The ticket still applies on main 45efd0f: Highlight `#e0a050`, HighlightedText `#26082f`, 21 entries per row, four off-palette colours — decided: propose (found in exploration)
- Highlight `#57235a`, HighlightedText `#fdf0dc` in active and inactive; disabled Highlight/HighlightedText unchanged — decided: propose (delegated: user away)
- Add `Accent` as entry 22: `#e0a050` active and inactive, `#7d5a80` disabled (mirrors disabled Link) — decided: propose (delegated: user away)
- Map off-palette colours to existing palette colours instead of adding shades to `colors.css`: `#2e0b38`→surface0, `#0a0110`→crust, `#ffffff`→text — decided: propose (delegated: user away; the ticket's first option)
- `Light` `#6a3a6e`, which the ticket flags but does not map, → overlay0 `#7d5a80` so it stays lighter than Midlight — decided: propose (delegated: user away)
- Replacements apply in all three rows, the disabled `Button` included — decided: propose (delegated: user away)
- Add a small `qt-palette` capability spec — decided: propose (delegated: user away)
- qt5ct is out of scope: the repo ships no qt5ct config — decided: propose (delegated: user away)
- The visual check (Gwenview, fcitx5-configtool) is done in a running session if apply has one, otherwise left for the user after merge — decided: propose (delegated: user away)

## Risks

- If this qt6ct build rejected a row whose length is not exactly
  `NColorRoles`, a 22-entry row would be refused on a Qt older than 6.6.
  Fedora 44's Qt is 6.11 (`NColorRoles` 22), so 22 entries is the exact count.
  Apply confirms the scheme still loads (the selection turns surface1, not
  Fusion's default blue).
