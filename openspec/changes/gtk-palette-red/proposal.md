# GTK: palette red for error and destructive

Ticket: FDRN-216 (GitHub issue #216)

## Why

The Umbra palette (`dotfiles/config/waybar/colors.css:27`) names one red for
errors and urgent states: `@red #e5455a`. waybar, swaync, gtklock and uosc use
it. The GTK themes do not: both `gtk.css` files set `error_color` and
`destructive_color` to `#e86a7a` (the terminal ANSI red) and
`destructive_bg_color` to `#c04a5c`, a red that is in no palette. An error or
a destructive button in a GTK dialog therefore does not match the urgent
colour everywhere else.

## What Changes

- `dotfiles/config/gtk-3.0/gtk.css` and `dotfiles/config/gtk-4.0/gtk.css`:
  `error_color`, `destructive_color` and `destructive_bg_color` become
  `#e5455a`; a new `destructive_fg_color #fdf0dc` (palette `@text`) keeps the
  label on the destructive button readable.
- `dotfiles/config/gtk-4.0/gtk.css` `:root` block (libadwaita >= 1.6):
  the same values for `--error-color`, `--destructive-color`,
  `--destructive-bg-color`, and a new `--destructive-fg-color: #fdf0dc`.

## Capabilities

### New Capabilities

- `gtk-theme`: which palette colours the Umbra GTK 3/4 CSS uses for state
  (error, destructive).

### Modified Capabilities

None.

## Impact

- Two dotfiles, values only; `user.sh` installs them as before. Flatpak apps
  read the same files (read-only override), so they follow.
- Visible: error text and destructive buttons (e.g. "Delete" in Nautilus or
  Nemo dialogs) turn from the softer `#e86a7a`/`#c04a5c` to `#e5455a`.
- Out of scope: the terminal red `#e86a7a` in Ghostty, kitty, fish, btop and
  the gtksourceview style, which is the ANSI palette, not the error role.
