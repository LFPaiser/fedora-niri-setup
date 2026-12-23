# Design: notify-escape-markup

## Context

- `dotfiles/local-bin/copy-path:5-6` (`#!/bin/sh`): the body is `$1` when there
  is one path, and `"$# caminhos"` otherwise.
- `dotfiles/local-bin/set-wallpaper` (`#!/bin/sh`, as rewritten by FDRN-158):
  `name=$(basename "$1")` goes into the success body and into the `fail()`
  messages that name the file (`awww-daemon parou ao aplicar $name`,
  `awww não mostra $name`).
- `dotfiles/local-bin/record:21`: the body is `${file##*/}`, with `file` built by
  the script as `Recording YYYY-MM-DD HH-MM-SS.mp4`. It never holds `&<>`.
- Nemo calls both scripts (`dotfiles/local-share/nemo/actions/*.nemo_action`).
- mako (`dotfiles/config/mako/config`) and swaync both parse bodies as Pango
  markup. In text content (as opposed to attributes) only `&`, `<` and `>` need
  escaping.

## Design

Each of the two scripts defines the same one-line function near the top:

```sh
esc() { printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }
```

`&` is replaced first, so the entities the next two substitutions produce are
not escaped twice. The function is POSIX sh, like both scripts.

- copy-path: `msg=$(esc "$1")` on the one-path branch. The `wl-copy` line is
  untouched.
- set-wallpaper: `name=$(esc "$(basename "$1")")` is computed once, before the
  awww and waypaper calls, and every body that names the file uses `$name`: the
  success `notify-send` and the `fail()` messages. The path passed to waypaper,
  `img` (`realpath`) and the `*"image: $img"` match keep the raw path.

Titles are fixed strings and stay as they are.

## Verification

- `esc 'a & b <c>.txt'` prints `a &amp; b &lt;c&gt;.txt` (source the function in
  sh and run it).
- Manual: copy the path of a file named `a & b <c>.txt` in Nemo (or run
  `copy-path '/tmp/a & b <c>.txt'`). The notification shows the full path, and
  `wl-paste` prints the raw path. Do the same with `set-wallpaper` on an image
  with `&` in its name.
- `orca-lc gate` (shellcheck -S error) passes.

## Decisions

- `esc()` is defined inline in each script that uses it, not in a shared helper file, so nothing new gets installed — propose (delegated: user away)
- Call sites in scope: copy-path (single-path body) and both set-wallpaper bodies (success and failure); `record` is skipped because it names its files itself (`Recording <date>.mp4`), so the name never holds `&<>`, even though the issue's file list names it — propose (delegated: user away)
- Escape only `&`, `<`, `>`, with sed as the issue proposes; quotes do not matter in Pango text content — propose (delegated: user away)
- Only the notification body is escaped: titles are fixed strings, and the clipboard and waypaper still get the raw path — propose (delegated: user away)
- No new test file: verify with a shell check of `esc` and a manual notification check — propose (delegated: user away). Since the rebase, set-wallpaper is covered by `tests/set-wallpaper.sh` (from FDRN-158), which now has cases for a name with `&`, `<` and `>`; copy-path has no harness and is still checked by hand — orchestrator (verifier finding)
- `calc`'s `Copied: $last` body is out of scope (not a file name); it goes to the orchestrator as a possible follow-up — propose (delegated: user away)
