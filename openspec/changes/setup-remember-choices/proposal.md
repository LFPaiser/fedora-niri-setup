# setup.sh: remember the user's choices and keep them on unattended re-runs

Ticket: FDRN-001 (GitHub issue #1, including its merged duplicate
"per-machine profile file that stores chosen setup.sh options")

## Why

`setup.sh` claims re-runs are safe, but a re-run without a terminal (`ssh -T`,
piped, cron, `</dev/null`) undoes earlier choices:

- No `--notifications=` flag and no TTY: setup.sh passes
  `--notifications=swaync` (`setup.sh:21,29`), and system.sh then runs
  `dnf -y remove mako` (`scripts/system.sh:90`) even if the user picked mako.
- No `--boot-menu=`/`--boot-remember=` flags and no TTY (or no other OS found):
  setup.sh passes nothing, system.sh falls back to `hidden`/`no`
  (`scripts/system.sh:23-24`) and rewrites `/etc/default/grub` (`:233-244`),
  undoing an earlier `show`/`yes`.
- `--gaming`/`--no-gaming` and `--cursors=` are forgotten the same way: a re-run
  without them reverts to the hardware default and skips extra cursors.

## What Changes

- setup.sh resolves every choice it forwards (notifications, boot menu, boot
  remember, gaming, cursors) in this order: explicit flag, then the saved
  choices file, then (where it prompts today, on a TTY) the prompt, then the
  machine's current state (notifications, boot menu, boot remember only), then
  today's default.
- Choices the user made (by flag or by answering a prompt) are saved to
  `${XDG_CONFIG_HOME:-$HOME/.config}/umbra/machine.conf`, a plain `key=value`
  file that setup.sh parses (never sources). A flag updates the saved value.
- With a saved value, setup.sh does not prompt for that choice.
- Without a saved value, the current state is used: mako when mako is installed
  and swaync is not; boot menu `show` when `/etc/default/grub` has
  `GRUB_TIMEOUT_STYLE=menu`; remember `yes` when it has `GRUB_SAVEDEFAULT=true`.
  A fresh install still gets swaync / hidden / no, as today. On a TTY the
  prompt's default answer is this current state.
- setup.sh validates the flag values it knows before saving anything, and
  `--cursors=none` clears a saved cursor choice.
- Header comment of setup.sh and README §2/§3 describe the saved choices.

## Capabilities

### New Capabilities
- `setup-choices`: setup.sh remembers the user's install choices per machine and
  re-applies them on later runs, attended or not.

## Impact

- `setup.sh` and `README.md` (§2, §3, the features table and a `tests/` line
  in the layout block), plus a new stubbed check, `tests/setup-choices.sh`,
  that installs nothing. `scripts/system.sh` and `scripts/user.sh` are
  unchanged: they stay flag-driven, and setup.sh now always passes them
  explicit notification and boot flags.
- New user file `~/.config/umbra/machine.conf`; nothing in `dotfiles/config`
  installs to that path.
- No new dependencies; the gate (shellcheck -S error) covers the script.
- Out of scope (follow-ups): weather city and machine type in the same file,
  per-machine niri `outputs.kdl`, and state-derived defaults when
  system.sh/user.sh are run directly without setup.sh.
