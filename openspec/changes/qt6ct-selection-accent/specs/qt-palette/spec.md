## ADDED Requirements

### Requirement: Qt selection uses surface1

The qt6ct Umbra colour scheme SHALL set `Highlight` to `#57235a` (surface1) and `HighlightedText` to `#fdf0dc` (text) in its active and inactive rows.

#### Scenario: Selected row in a Qt app
- **WHEN** a row is selected in a Qt 6 app themed by qt6ct, such as Gwenview or fcitx5-configtool
- **THEN** the row is drawn in `#57235a` with `#fdf0dc` text, as in GTK

### Requirement: Qt Accent role is set

Each row of the qt6ct Umbra colour scheme SHALL list 22 entries, the last being the `Accent` role: `#e0a050` in the active and inactive rows and `#7d5a80` in the disabled row.

#### Scenario: Accent not derived
- **WHEN** a Qt 6.6+ app reads the scheme
- **THEN** `Accent` comes from the scheme, not from Qt's defaults

### Requirement: Qt scheme uses only palette colours

Every colour in `dotfiles/config/qt6ct/colors/Umbra.conf` SHALL be one defined in `dotfiles/config/waybar/colors.css`.

#### Scenario: Palette sweep
- **WHEN** the colours of `Umbra.conf` are compared with those defined in `colors.css`
- **THEN** none is missing from `colors.css`
