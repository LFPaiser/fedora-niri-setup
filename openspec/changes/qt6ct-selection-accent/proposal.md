# qt6ct: surface1 selection, Accent role, palette-only colours

Ticket: FDRN-219 (GitHub issue #219)

## Why

The Umbra token table (TODO.md) says selection is `surface1` (`#57235a`), and
GTK, fcitx5, GtkSourceView and Firefox follow it. Qt apps do not:
`dotfiles/config/qt6ct/colors/Umbra.conf` sets `Highlight` to amber
`#e0a050` and `HighlightedText` to `#26082f`, so selected rows in Gwenview
and fcitx5-configtool are bright amber blocks.

The scheme lists 21 roles per row. Qt 6.6 added `Accent` (role 21; Fedora 44
ships qt6-qtbase 6.11), so that role is derived instead of set. It also
carries four colours that are not in the palette (`colors.css`): `#2e0b38`,
`#0a0110`, `#ffffff`, `#6a3a6e`.

## What Changes

In `dotfiles/config/qt6ct/colors/Umbra.conf`, all three rows
(`active_colors`, `inactive_colors`, `disabled_colors`):

- `Highlight` (12) → `#57235a` (surface1) and `HighlightedText` (13) →
  `#fdf0dc` (text) in the active and inactive rows. The disabled row already
  has `#57235a` / `#7d5a80` and keeps them.
- A 22nd entry, `Accent` (21): `#e0a050` (amber) in active and inactive,
  `#7d5a80` (overlay0) in disabled, as the disabled `Link` already does.
- Off-palette colours replaced by palette ones wherever they appear:
  `#2e0b38` → `#3a1544` (surface0), `#0a0110` → `#14031a` (crust),
  `#ffffff` → `#fdf0dc` (text), `#6a3a6e` → `#7d5a80` (overlay0).

`colors.css` does not change: no shade is added to the palette.

## Capabilities

### New Capabilities

- `qt-palette`: what the qt6ct Umbra colour scheme sets for selection and
  accent, and that it uses only palette colours.

### Modified Capabilities

None.

## Impact

- Changed: `dotfiles/config/qt6ct/colors/Umbra.conf`.
- New: `openspec/changes/qt6ct-selection-accent/`.
- Takes effect for Qt 6 apps started after `./setup.sh` relinks or copies the
  file; already running apps keep the old palette until restarted.
- Out of scope: qt5ct (listed in `docs/apps.md` as a candidate, not shipped
  by this repo).
