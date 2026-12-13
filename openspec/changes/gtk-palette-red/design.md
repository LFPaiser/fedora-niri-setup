# Design: gtk-palette-red

## Context

- `dotfiles/config/waybar/colors.css` is the palette: `@red #e5455a`
  ("errors & urgent"), `@text #fdf0dc`. TODO.md's token table names the same
  red for urgent/error.
- `dotfiles/config/gtk-3.0/gtk.css:23-27` and
  `dotfiles/config/gtk-4.0/gtk.css:23-27` hold `@define-color` lines:
  `destructive_bg_color #c04a5c`, `destructive_color #e86a7a`,
  `error_color #e86a7a`. No `destructive_fg_color` is set, so the theme's
  default (white) is used.
- `dotfiles/config/gtk-4.0/gtk.css:30-57` repeats every colour as a
  libadwaita >= 1.6 CSS variable in `:root` (`--destructive-bg-color`,
  `--destructive-color`, `--error-color` at lines 52-56). GTK 3 has no CSS
  variables, so `gtk-3.0/gtk.css` has no such block.
- GTK 3 apps use `adw-gtk3-dark`, which reads the libadwaita named colours,
  `destructive_fg_color` included.
- Both files are plain hex throughout; GTK cannot import waybar's
  `colors.css`, so "from the palette" means the same hex value.
- Contrast of `#fdf0dc` on `#e5455a`: about 4.2:1 (WCAG AA for normal text is
  4.5:1, for large text and UI components 3:1). `#c04a5c` with white, today:
  about 4.9:1.

## Goals / Non-Goals

Goals: every error/destructive colour in the GTK CSS is the palette red
`#e5455a`; the destructive button label uses palette `@text`.

Non-goals: the terminal red `#e86a7a` elsewhere (Ghostty, kitty, fish, btop,
gtksourceview); success/warning colours (already palette); generating
gtk.css from colors.css.

## Design

In both `gtk.css` files, the `@define-color` block becomes:

```css
@define-color destructive_bg_color #e5455a;
@define-color destructive_fg_color #fdf0dc;
@define-color destructive_color #e5455a;
@define-color success_color #a8c98a;
@define-color warning_color #f2cf8a;
@define-color error_color #e5455a;
```

In `gtk-4.0/gtk.css` `:root`:

```css
  --destructive-bg-color: #e5455a;
  --destructive-fg-color: #fdf0dc;
  --destructive-color: #e5455a;
  --success-color: #a8c98a;
  --warning-color: #f2cf8a;
  --error-color: #e5455a;
```

Nothing else in either file changes.

## Verification

- `git grep -n -i 'e86a7a\|c04a5c' dotfiles/config/gtk-3.0 dotfiles/config/gtk-4.0`
  prints nothing.
- Every error/destructive value in both files is `#e5455a` or `#fdf0dc`.
- Orca gate passes (no shell/Python touched; it must still be green).
- Visual check, after install on the machine (left to the user): a
  destructive button in a Nautilus or Nemo delete/empty-trash dialog shows
  `#e5455a` with a cream label.

## Decisions

- Destructive button background is the palette red `#e5455a` itself with `destructive_fg_color #fdf0dc` (palette `@text`), not a darker variant added to the palette as a new token (the issue's alternative); contrast is about 4.2:1, under AA 4.5:1 for normal text — decided: propose (delegated: user away); flagged to the user as theirs to overturn
- `error_color`/`destructive_color` and `--error-color`/`--destructive-color` become `#e5455a` — decided: propose (delegated: user away)
- `destructive_fg_color` and `--destructive-fg-color` are added (both files / gtk-4 `:root`), so the label colour is the palette's, not the theme's white — decided: propose (delegated: user away)
- GTK 3 gets only the `@define-color` lines; no `:root` block, since GTK 3 has no CSS variables — decided: propose (delegated: user away)
- "No GTK colour outside colors.css" is met by using the palette's hex values; gtk.css keeps literal hex and does not import or generate from `colors.css` — decided: propose (delegated: user away)
- The terminal red `#e86a7a` in Ghostty, kitty, fish (`fish_color_error`), btop and gtksourceview stays; it is the ANSI palette, outside this ticket — decided: propose (delegated: user away)
- Verification on the running desktop (Nautilus/Nemo dialog) is the user's after install; apply verifies by grep and the gate — decided: propose (delegated: user away)

## Risks

- Lower label contrast on destructive buttons (about 4.2:1 vs 4.9:1 today).
  If it reads poorly, the fallback is the issue's other option: a darker red
  named in `colors.css` and used for `destructive_bg_color` only.
