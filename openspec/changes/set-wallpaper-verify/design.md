# Design: set-wallpaper-verify

## Facts checked (2026-12-13, this VM: awww 0.12.1, waypaper 2.9)

- Waypaper's `--wallpaper` thread is non-daemon, so the process returns only
  after `awww img` has returned; its exit status is ignored and Waypaper
  exits 0. It then saves the config and runs `post_command` either way.
- When `awww-daemon` is not running, Waypaper `Popen`s it and immediately runs
  `awww img` — a race. Checking the daemon only afterwards would make the
  result depend on that race.
- `awww query` exits 1 with `Socket file ... not found` when no daemon
  answers. Its text output is one line per output:
  `: <name>: <w>x<h>, scale: <s>, currently displaying: image: <path>`.
- awww stores the canonical path: setting `~/Pictures/Wallpapers/.current`
  (a symlink) reports the target's absolute path.
- `awww query` reports the new image right after `awww img` returns, even
  during a 2 s fade.
- `awww img` on a file it cannot decode exits 1 and the output keeps the
  previous image.

## Script shape

```sh
#!/bin/sh
# (header comment updated)
PATH="$HOME/.local/bin:$PATH"; export PATH
[ -f "$1" ] || exit 1
name=$(basename "$1")
fail() {
    notify-send -a Wallpaper -u critical 'Wallpaper não alterado' "$1"
    exit 1
}
awww query >/dev/null 2>&1 || fail "awww-daemon não está rodando"
img=$(realpath -- "$1")
waypaper --wallpaper "$1" >/dev/null 2>&1
shown=$(awww query 2>/dev/null) || fail "awww-daemon parou ao aplicar $name"
[ -n "$shown" ] || fail "awww não listou nenhuma saída"
# every output line must end with "image: <img>"
printf '%s\n' "$shown" | grep -qvF -- "image: $img" && fail "awww não mostra $name"
notify-send -a Wallpaper -i preferences-desktop-wallpaper 'Wallpaper alterado' "$name"
```

The suffix test may be written with `case`/`while read` instead of
`grep -v`, as long as an output line that does not show `$img` fails it.
Exact message bodies are apply's call within the meaning above.

## Test

`tests/set-wallpaper.sh`, same style as `tests/setup-choices.sh`: a temp
`HOME` with `.local/bin` stubs for `waypaper` (logs its call, optionally
calls the awww stub's "set" mode), `awww` (`query` prints lines from a state
file or exits 1 when `STUB_DAEMON` is unset) and `notify-send` (logs
urgency, title, body). Cases: applied, daemon down (waypaper not called),
image not applied, symlinked path applied, missing file. The repo's gate
has no test runner (`testCommand` is empty); apply runs it by hand.
Creating it needs `orca-lc test-lock on` in apply, with the reason in the
commit body.

## Decisions

- Verify after Waypaper with `awww query` (issue's first option), not call `awww img` directly and only save state through Waypaper — decided: propose (delegated: user away)
- Also check `awww query` before calling Waypaper and stop with the critical notification if the daemon does not answer, so the result does not depend on Waypaper's own daemon-launch race and Waypaper does not save a wallpaper it did not apply — decided: propose (delegated: user away; flagged to orchestrator as user-visible: the action no longer starts a stopped daemon)
- Compare against `realpath` of the argument and require every output to show it (Waypaper sets monitor "All") — decided: propose (delegated: user away)
- Parse `awww query`'s text output with shell tools, not `--json` + `jq` — decided: propose (delegated: user away)
- One check right after Waypaper returns, no polling: `awww query` reports the new image immediately, fade included — decided: propose (delegated: user away)
- Prepend `~/.local/bin` to `PATH` in the script — decided: propose (delegated: user away)
- Add stubbed `tests/set-wallpaper.sh` — decided: propose (delegated: user away)
- Rolling back Waypaper's saved config and `.current` when awww rejects the image is out of scope; sent to the orchestrator as a follow-up — decided: propose (delegated: user away)

## Risks

- A future awww changes the `query` text format: the check would report a
  false failure, visible at once. The test pins the format checked above.
