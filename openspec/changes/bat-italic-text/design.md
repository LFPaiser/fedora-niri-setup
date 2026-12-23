# Design: bat-italic-text

## Context

- bat 0.26.1 (`bat --help`): `--italic-text <when>`, values `always` and
  `never` (the default).
- Checked with the repo theme in a temp `BAT_CONFIG_DIR`. bat prints a `# hi`
  comment as `ESC[38;2;230;214;198m#` (the Umbra punctuation colour `#e6d6c6`,
  `Umbra.tmTheme:20`) followed by `ESC[38;2;143;106;144m hi` (`#8f6a90`) by
  default. With `--italic-text=always` both codes gain `3;` (italic), so the
  theme already has the italic style and only the flag is missing.
- delta 0.20.1 with `--syntax-theme=Umbra` prints the same comment as
  `ESC[38;2;143;106;144m`, with no italic code. Its `--help` lists `italic`
  only for style strings that you write out, and it has no switch that keeps
  the theme's `fontStyle`.
- bat reads its config file as one argument per line. A line starting with
  `#` is a comment. A `#` later in the line is not a comment.

## Approach

Add one line, `--italic-text=always`, after `--style=...` in
`dotfiles/config/bat/config`. Put a comment line above it: the Umbra theme
italicises comments and `this`/`self`, and bat drops italics unless this flag
is set. Nothing else changes.

Once the config carries `--italic-text=always`, any `--italic-text` on the
command line makes bat exit with "the argument '--italic-text <when>' cannot be
used multiple times", so `--no-config` is the only way to turn italics off for
one run.

## Decisions

- Fix it in bat's config file, not with a `BAT_OPTS`-style variable or the fish
  abbreviation. That way every way of running bat gets it, and the theme and
  its settings stay in one place. — propose (delegated: user away)
- Use `always`, the only value that turns italics on. bat colours output only
  when it writes to a terminal, so piped output is not affected. — propose (delegated: user away)
- Leave delta alone. 0.20.1 ignores the theme's `fontStyle` and has no option
  to change that, and the issue says to leave it in that case. Writing
  `italic` into a delta style string would italicise whole lines, not just
  comments. — propose (delegated: user away)
- Do not handle terminals that cannot show italics (for example the Linux
  console). The setup ships Ghostty and kitty, which both render italics, and
  the issue asks for italics to be always on. — propose (delegated: user away)
- Do not add an automated test. The gate is shellcheck and Python syntax, and a
  test would need bat and a built theme cache. Instead, tasks.md 2.1 checks by
  hand that bat writes the italic code. — propose (delegated: user away)
- Do not change the README. Its shell row already says "bat (`cat`, Umbra
  theme)", which is still accurate. — propose (delegated: user away)
