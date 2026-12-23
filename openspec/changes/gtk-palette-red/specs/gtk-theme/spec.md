## Purpose

Defines which palette colours the Umbra GTK 3/4 CSS uses for state, so a
GTK dialog shows the same error/urgent red as the bar, notifications and the
video player.

## ADDED Requirements

### Requirement: Error and destructive colours are the palette red

The Umbra `gtk-3.0/gtk.css` and `gtk-4.0/gtk.css` SHALL set `error_color`, `destructive_color` and `destructive_bg_color` to the palette red `#e5455a` (`@red` in `waybar/colors.css`), and `destructive_fg_color` to the palette text colour `#fdf0dc`; `gtk-4.0/gtk.css` SHALL set the matching libadwaita CSS variables (`--error-color`, `--destructive-color`, `--destructive-bg-color`, `--destructive-fg-color`) to the same values.

#### Scenario: Destructive button in a file manager dialog
- **WHEN** Nautilus or Nemo shows a dialog with a destructive button (delete permanently, empty trash)
- **THEN** the button background is `#e5455a` and its label `#fdf0dc`

#### Scenario: Error text
- **WHEN** a GTK 3 or GTK 4 app shows text styled as an error
- **THEN** it is drawn in `#e5455a`

#### Scenario: No colour outside the palette
- **WHEN** the error/destructive colours of both gtk.css files are listed
- **THEN** none is `#e86a7a`, `#c04a5c` or any value not in `waybar/colors.css`
