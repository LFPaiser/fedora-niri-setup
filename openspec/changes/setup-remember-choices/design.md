# Design: setup-remember-choices

## Context

Before this change, `setup.sh` forwards its own arguments to `scripts/system.sh` (as root)
and `scripts/user.sh`, adding `--notifications=` and, when another OS is found
on a TTY, `--boot-menu=`/`--boot-remember=` from prompts. Both sub-scripts parse
flags with hard defaults (`system.sh:21-36`, `user.sh:13-20`). system.sh applies
the notification choice by removing the other daemon (`:89-93`) and the boot
choice by rewriting `/etc/default/grub` lines (`:233-244`) on every run.

Facts checked on a Fedora 44 install:
- `/etc/default/grub` is `root:root 0644`, readable by setup.sh without sudo.
- Fedora's stock file has `GRUB_DEFAULT=saved` and no `GRUB_TIMEOUT_STYLE` or
  `GRUB_SAVEDEFAULT` line; after system.sh with `hidden`/`no` it has
  `GRUB_TIMEOUT_STYLE=hidden` (and `GRUB_SAVEDEFAULT=false`). Only system.sh's
  `show` writes `GRUB_TIMEOUT_STYLE=menu`, only `remember=yes` writes
  `GRUB_SAVEDEFAULT=true`.
- `scripts/cursors.sh` skips themes already installed, so forwarding a saved
  `--cursors=` on every run costs no re-download.
- `dotfiles/config` has no `umbra/` directory; user.sh never writes
  `~/.config/umbra/machine.conf`.

## Approach

### Saved choices file

Path: `${XDG_CONFIG_HOME:-$HOME/.config}/umbra/machine.conf`, owned by the user,
mode 0644 when setup.sh creates it; a rewrite keeps an existing file's mode, and
when the path is a symlink the rewrite goes to the file it points to
(`readlink -f`), so the link stays. One `key=value` per line, `#` comments allowed:

```
# Choices made with setup.sh; edit, delete a line, or pass the flag again.
notifications=mako
boot_menu=show
boot_remember=yes
gaming=yes
cursors=fun
```

| key | values | flag |
|---|---|---|
| `notifications` | `swaync` `mako` | `--notifications=` |
| `boot_menu` | `hidden` `show` | `--boot-menu=` |
| `boot_remember` | `yes` `no` | `--boot-remember=` |
| `gaming` | `yes` `no` | `--gaming` / `--no-gaming` |
| `cursors` | `options` `fun` `all` | `--cursors=` (`none` removes the key) |

Read with a `while IFS= read -r line` loop, each line split at its first `=`
into key and value by `split_line` (shared with the writer), by parameter
expansion: the value keeps every later `=` (`notifications=mako=` has the value
`mako=`, which is not valid), and a line without `=` is all key. A known key with a valid
value sets `saved[key]`; anything else (unknown key, bad value, junk) prints a
one-line warning naming the file and line and is ignored. The file is never
sourced, so its content cannot run code. An existing file that cannot be read
(e.g. mode 000, or an I/O error) does not stop setup: it warns "could not read
<path>; saved choices ignored and not saved this run", the run goes on as if
nothing were saved, and the file is not written this run (setup.sh does not
rewrite a file it could not read); the install summary says the choices were
not saved.

Written only when a value changed, through a temp file in the same directory
and `mv`, keeping the user's edits: `#` comments, blank lines, key order and the
lines the reader ignored stay as they are; a valid `key=value` line takes the
key's new value, or is dropped when the key has no chosen value (later lines
for the same key are dropped too); a known key's line with a bad value (e.g.
`boot_menu=show me`) counts as that key's line when the key has a chosen value,
so it takes the new value in place and its warning stops repeating, and stays
as it is otherwise; a key the file lacks is added at the end. A
new file starts with the header comment above. The write happens after
resolution and before `sudo bash scripts/system.sh` runs, so a failure later in
the install keeps what the user chose. The writer reads the existing file whole
before it creates the temp file; a failed read (the file cannot be opened, or
an I/O error stops the read part way) fails the save like a failed write, so
the file is never rewritten from a partial read. A failed write (e.g. an
unwritable `~/.config`) or read does not stop the install: setup.sh warns "could not save choices
to …", leaves no temp file, runs system.sh and user.sh with this run's choices,
and the install summary says the choices were not saved. Only keys with a
**chosen** value are written: one that came from a flag, from a prompt answer,
or was already saved. Values derived from the machine state or from today's
defaults are not saved, so they are derived again next time (and a later
dual-boot still triggers the boot prompt).

### Resolution in setup.sh

setup.sh parses its own arguments in one loop (last one wins, like system.sh):
the five known flags set `flag[key]`; every other argument goes unchanged into
`rest`. An invalid value for a known flag exits 1 with the same message
system.sh gives, before anything is saved or installed.

Per key, first hit wins; the result is `chosen[key]`, empty when nothing was
chosen (steps 4 and 5 are derived, not chosen):

1. `flag[key]` (also saved)
2. `saved[key]`
3. prompt, only where it prompts today: notifications on a TTY; boot menu and
   remember on a TTY when `other_os` finds another OS (saved)
4. current state (`notifications`, `boot_menu`, `boot_remember` only):
   - notifications: `mako` when `rpm -q mako` succeeds and
     `rpm -q SwayNotificationCenter` fails, else `swaync`
   - boot_menu: `show` when `grep -qx GRUB_TIMEOUT_STYLE=menu /etc/default/grub`,
     else `hidden`
   - boot_remember: `yes` when `grep -qx GRUB_SAVEDEFAULT=true /etc/default/grub`,
     else `no`
5. today's default: gaming unset (system.sh's hardware auto-detect), cursors unset

The prompt's default answer (Enter) becomes the step-4 value instead of the
hard-coded option 1, and its label reads `(current)` instead of `(default)`.
Answering a boot prompt only when another OS exists, and the
`--boot-remember` sub-prompt being skipped when that flag is given, stay as
today; a saved `boot_remember` skips that sub-prompt too.

The forwarded arguments are `rest`, then the Godot prompt's answers
(`godot_args`: `--godot`, `--godot-templates`; Godot is not a saved choice),
then `--notifications=`, `--boot-menu=` and
`--boot-remember=` always (so system.sh's own defaults are never reached through
setup.sh), `--gaming`/`--no-gaming` when gaming is set, and `--cursors=` when
cursors is set. `--cursors=none` is never forwarded (user.sh would hand `none`
to cursors.sh).

The grub path is one line, `grub_file=/etc/default/grub`, so the stubbed check
in tasks.md can point it at a temp file. The whole thing stays inside setup.sh as a few small functions (`load_saved`,
`current KEY` for the machine state, `save_choices`); no new file under
`scripts/`.

### What stays the same

- system.sh and user.sh: flags, defaults and behaviour unchanged.
- First run on a fresh install, attended: same prompts, same defaults
  (current state of a fresh install = swaync / hidden / no).
- First run unattended: same result as today (swaync / hidden / no).

## Decisions

- Persist notifications, boot menu, boot remember, gaming and cursors; weather city and machine type stay out (follow-ups) — decided: propose (recommended; user delegated)
- Saved file first, current machine state as fallback when nothing is saved (covers machines set up before this change) — decided: propose (recommended; user delegated)
- Resolution lives only in setup.sh; system.sh/user.sh stay flag-driven and always get explicit notification/boot flags from setup.sh — decided: propose (recommended; user delegated)
- File path `${XDG_CONFIG_HOME:-$HOME/.config}/umbra/machine.conf`, user-owned, as the merged duplicate proposed (not `/etc`) — decided: propose (recommended; user delegated)
- Format `key=value`, parsed against a whitelist of keys and values, never sourced — decided: propose (recommended; user delegated)
- Precedence flag > saved > prompt (TTY, where it prompts today) > current state > today's default — decided: propose (recommended; user delegated)
- A saved value suppresses its prompt; to change a choice, pass the flag (which re-saves it) or edit/delete the file; no new `--ask` flag — decided: propose (recommended; user delegated)
- Save only chosen values (flag, prompt answer, already saved), never derived ones — decided: propose (recommended; user delegated)
- Write the file after resolution and before system.sh runs, atomically, only when it changed — decided: propose (recommended; user delegated)
- A rewrite keeps the file's comments, blank lines, key order and ignored lines, updating known keys in place and appending new ones — decided by: user, 2026-12-10, via review
- Godot is not saved: its prompt is asked on each run in a terminal and is off when unattended; its answers are only forwarded — decided by: apply, accepted by user 2026-12-10
- A known key's line with a bad value is replaced in place by the key's chosen value on a rewrite (so the warning stops); bad lines of keys not being written stay as they are — decided by: user, 2026-12-10, via review
- A symlinked machine.conf is rewritten at its resolved target (`readlink -f`) so the link survives; a rewrite keeps an existing file's mode, a new file gets 644 — decided by: user, 2026-12-10, via review
- A failing save warns ("could not save choices to …") and the install continues to system.sh, user.sh and the install summary, which notes it — decided by: user, 2026-12-10, via review
- A line is split strictly at its first `=`, so a trailing or later `=` stays in the value (`notifications=mako=` is warned and ignored, not read as `mako`) — decided by: user, 2026-12-10, via review
- An existing machine.conf that cannot be read is warned about and ignored (setup goes on as if nothing were saved), and is not saved over this run; the summary says the choices were not saved — decided by: user, 2026-12-10, via review (skip saving: apply's pick within the handoff's preference)
- A failed read of the existing machine.conf while saving (open fails, or an I/O error part way) fails the save like a failed write: the file is left untouched, no temp file stays, the "could not save choices" warning and summary line follow — decided by: user, 2026-12-10, via review
- Prompt default answer = current state, labelled `(current)` — decided: propose (recommended; user delegated)
- Validate known flag values in setup.sh before saving; `--cursors=none` clears the saved cursor choice and is not forwarded — decided: propose (recommended; user delegated)
- One OpenSpec change, one PR; the merged duplicate's weather/machine-type/outputs part is not split into a second change here but sent to the orchestrator as follow-ups — decided: propose (recommended; user delegated)

## Risks

- Another OS added after a run that saved `boot_menu`: no boot prompt any more.
  Only chosen values are saved, so this happens only after the user already
  answered the prompt or passed the flag once; passing the flag changes it.
- A user who edits `/etc/default/grub` by hand to `GRUB_TIMEOUT_STYLE=menu`
  without using setup.sh gets `show` derived, which is the state they set.
- setup.sh still runs `sudo os-prober` for `other_os` only on a TTY with no
  saved boot choice; with a saved choice that probe is skipped.
