# Tasks: gtk-palette-red

## 1. GTK 3
- [x] 1.1 `dotfiles/config/gtk-3.0/gtk.css`: `destructive_bg_color`, `destructive_color`, `error_color` → `#e5455a`; add `@define-color destructive_fg_color #fdf0dc;` after `destructive_bg_color` (design.md)

## 2. GTK 4
- [x] 2.1 `dotfiles/config/gtk-4.0/gtk.css` `@define-color` block: same as 1.1
- [x] 2.2 Same file, `:root`: `--destructive-bg-color`, `--destructive-color`, `--error-color` → `#e5455a`; add `--destructive-fg-color: #fdf0dc;` after `--destructive-bg-color`

## 3. Verify
- [x] 3.1 `git grep -n -i 'e86a7a\|c04a5c' dotfiles/config/gtk-3.0 dotfiles/config/gtk-4.0` prints nothing; `git diff` touches only the lines above
- [ ] 3.2 Run the Orca gate (`orca-lc gate`)
- [ ] 3.3 Leave the visual check (Nautilus/Nemo destructive dialog) for the user after install; note it in the report
