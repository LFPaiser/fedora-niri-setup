# Tasks: setup-remember-choices

## 1. Arguments and saved file
- [x] 1.1 In `setup.sh`, replace the pass-through `args=("$@")` with one parse loop: `--notifications=`, `--boot-menu=`, `--boot-remember=`, `--gaming`/`--no-gaming`, `--cursors=` set `flag[key]` (last wins); every other argument goes unchanged into `rest`
- [x] 1.2 Validate the known flag values (notifications swaync|mako, boot-menu hidden|show, boot-remember yes|no, cursors options|fun|all|none); an invalid one exits 1 before any save or install: notifications, boot-menu and boot-remember with system.sh's wording; cursors with a new message in the same form (system.sh has no `--cursors` check and user.sh passes the value straight to cursors.sh)
- [x] 1.3 `load_saved`: read `${XDG_CONFIG_HOME:-$HOME/.config}/umbra/machine.conf` with a `while IFS= read -r line || [ -n "$line" ]` loop (so a last line without a trailing newline is still read), each line split at its first `=` into key and value by `split_line`, skipping blank and `#` lines; accept only the keys and values of the design.md table into `saved[key]`; warn (file + line) and ignore anything else; never `source`/`eval`
- [x] 1.4 `save_choices`: write the chosen keys (flag, prompt answer, or already saved; `cursors=none` drops the key) with the header comment, through a temp file in the same directory and `mv`, `mkdir -p` first, only when a value changed

## 2. Resolution
- [x] 2.1 Set `grub_file=/etc/default/grub` once near the top (one line, so 4.2 can point it elsewhere). Current-state helpers: notifications (`rpm -q mako` and `rpm -q SwayNotificationCenter`), boot menu (`grep -qx GRUB_TIMEOUT_STYLE=menu "$grub_file"`), boot remember (`grep -qx GRUB_SAVEDEFAULT=true "$grub_file"`); every helper reads `"$grub_file"`, never the literal path; a missing grub file reads as hidden/no
- [x] 2.2 Resolve each key in the order flag > saved > prompt > current state > default (design.md)
- [x] 2.3 Notification prompt: only on a TTY with no flag and no saved value; Enter picks the current state, labelled `(current)`
- [x] 2.4 Boot prompts: only on a TTY, with no flag and no saved value, and when `other_os` finds another OS (so `os-prober` is skipped when a value is saved); the remember sub-prompt is skipped when `--boot-remember` is given or saved; Enter picks the current state
- [x] 2.5 Call `save_choices` after resolution, before `sudo bash scripts/system.sh`
- [x] 2.6 Build the forwarded arguments: `rest`, then `--notifications=`, `--boot-menu=`, `--boot-remember=` always, `--gaming`/`--no-gaming` when set, `--cursors=` when set and not `none`; pass the same list to system.sh and user.sh

## 3. Docs
- [x] 3.1 `setup.sh` header: say choices are saved to `~/.config/umbra/machine.conf` and re-used, flags override and update them, `--cursors=none` clears the cursor choice; drop "swaync when unattended"
- [x] 3.2 `README.md`: §3 "Flags:" paragraph (README.md:118) gets the same facts, replacing "swaync when unattended"; §2 step 5 (README.md:78, "`setup.sh` asks instead") becomes "asks, unless already saved"; the notifications row of the features table (README.md:168, "asked when run in a terminal") becomes "asked once in a terminal, then saved". After the rebase onto main, #329 had replaced the "Flags:" paragraph with the "Flags & environment" table: the facts went into its notifications and cursors rows and a paragraph under the table

## 4. Verification
- [x] 4.1 `orca-lc gate` passes; `shellcheck setup.sh` adds no new warnings over main
- [x] 4.2 Stubbed run of `setup.sh` (no install), committed as `tests/setup-choices.sh` (task 5.6; run it from the repo, exit 0 when every check passes): copy `setup.sh` into a temp tree whose `scripts/system.sh` and `scripts/user.sh` are stubs that print their arguments, put stub `sudo` (runs its arguments without root), `rpm`, `efibootmgr` and `os-prober` first in `PATH`, point `XDG_CONFIG_HOME` at a temp dir, and in the copy `sed` the `grub_file=/etc/default/grub` line to a temp grub file. Check, each with `</dev/null` unless noted:
  - no file, stub rpm says mako installed / swaync not, grub file with `GRUB_TIMEOUT_STYLE=menu` and `GRUB_SAVEDEFAULT=true` → stubs get `--notifications=mako --boot-menu=show --boot-remember=yes`, no file written
  - no file, fresh state → `--notifications=swaync --boot-menu=hidden --boot-remember=no`, no file written
  - `--notifications=mako --boot-menu=show --boot-remember=yes --gaming --cursors=fun`, then a run with no flags on a fresh-state stub → second run forwards `mako show yes --gaming --cursors=fun`
  - saved `notifications=mako`, run `--notifications=swaync` → forwarded and saved as swaync
  - `--cursors=none` with saved `cursors=fun` → key removed, no `--cursors=` forwarded
  - `--notifications=dunst` → exit 1, file unchanged, stubs not called
  - file containing `notifications=$(touch <tmp>/pwned)` and `colour=red` → two warnings, `<tmp>/pwned` not created
  - an unknown argument (e.g. `--foo`) is forwarded unchanged
  - TTY cases, run under a pty since `script` is not installed: `python3 -c 'import pty,sys; pty.spawn(sys.argv[1:])' ./setup.sh`, with stub `os-prober` reporting another OS so the boot prompts are reachable:
    - (a) saved file with `notifications=mako`, `boot_menu=show`, `boot_remember=yes` → no prompt is printed; stubs get `--notifications=mako --boot-menu=show --boot-remember=yes`
    - (b) no saved file, stub rpm says mako installed / swaync not, fresh grub file → the notification prompt labels mako `(current)`; Enter at every prompt forwards `--notifications=mako --boot-menu=hidden --boot-remember=no`, and machine.conf is written with `notifications=mako`
- [ ] 4.3 Manual, for the user on a VM (not required for merge): the issue's Done when — choose mako + `show`/`yes`, then `./setup.sh </dev/null`; `rpm -q mako` still succeeds and `/etc/default/grub` is byte-identical before and after (`sha256sum`)

## 5. Rebase onto main and review follow-ups (PR #350)
- [x] 5.1 After the rebase onto main (FDRN-002 install summary, #207 Godot prompt): the Godot prompt answers go into `godot_args` and are forwarded with `rest` and the resolved choices (the rebased parse loop had replaced the `args` array they were appended to); Godot is not saved (not a key of the design.md table), and the setup.sh header says so
- [x] 5.2 `save_choices`: when a value changed, keep the file's `#` comments, blank lines, key order and ignored lines; update known keys in place, drop a key whose chosen value is empty, append new keys at the end; still atomic and still untouched when no value changed; design.md "Saved choices file" and `## Decisions` say edits survive a rewrite
- [x] 5.3 One key list drives init, load, save and forward of the five choices; `save_choices` takes what it writes from that list, not from five named globals
- [x] 5.4 Allowed values defined once in setup.sh and used by both the argument loop and `load_saved`
- [x] 5.5 One prompt helper for the notification and boot-menu prompts; behaviour unchanged (`(current)` label, Enter = current, TTY only, os-prober skipped when set, remember sub-prompt rules)
- [x] 5.6 `tests/setup-choices.sh`: the stubbed check of 4.2 as a committed script (stub sudo, rpm, efibootmgr, os-prober, system.sh and user.sh; `XDG_CONFIG_HOME` in a temp dir) covering: no flags + hand-edited file → byte identical; value change → comments kept + key updated; `--cursors=none` with no file → no file; bad flag → exit 1, no file; mode 644, no temp left; passes `shellcheck -S error`; README.md's layout block gets a `tests/` line naming it

## 6. Review of cb6abe1 (PR #350): the should-fix findings
- [x] 6.1 Forwarding loops over the key list (task 5.3): each key forwards its chosen value, else its current state; gaming as `--gaming`/`--no-gaming`, every other key as `--key=value`; an empty value forwards nothing
- [x] 6.2 `tests/setup-choices.sh`: the "saved `notifications=mako`, run `--notifications=swaync`" case (4.2, spec "Flag overrides and updates the saved value") also checks what is forwarded, not only what is saved
- [x] 6.3 `tests/setup-choices.sh`: a bad flag (`--notifications=dunst`) against an existing hand-edited machine.conf exits 1 and leaves the file byte identical, with no temp file left and the stubs not called (4.2, spec "Bad flag value")

## 7. Review of cb6abe1 (PR #350): the suggestions (user: "go for all", 2026-12-10)
- [x] 7.1 Task 5.6 names README.md's `tests/` layout line, so that line is asked for
- [x] 7.2 proposal.md Impact names `tests/setup-choices.sh` and README's `tests/` line
- [x] 7.3 design.md and tasks 1.1/1.3 describe the `flag[]`/`saved[]`/`chosen[]` arrays, not `flag_<key>`/`saved_<key>`
- [x] 7.4 design.md Context and Resolution: no line count, Godot answers (`godot_args`) in the forwarded arguments, `current` instead of `state_<key>`/`current_state`
- [x] 7.5 design.md `## Decisions`: Godot is not saved
- [x] 7.6 A known key with a bad value (e.g. `boot_menu=show me`): on a rewrite the chosen value replaces that line in place (it counts as the key's line), so the warning stops repeating; bad lines of keys not being written stay as they are; tested; recorded in design.md
- [x] 7.7 A symlinked machine.conf: the rewrite goes to the resolved target (`readlink -f`), so the link survives; an existing file keeps its mode, a new one gets 644; tested; recorded in design.md
- [x] 7.8 A failing `save_choices` does not stop the install: setup.sh warns "could not save choices to …", runs system.sh and user.sh, and the install summary says the choices were not saved; tested; recorded in design.md
- [x] 7.9 `pick` reads the answer from a local array, not `${!ans%% *}`
- [x] 7.10 The `--cursors=none` clearing value is defined in one place
- [x] 7.11 `save_choices` writes a key's line through one helper, not two copies of the emit line
- [x] 7.12 `load_saved` and `save_choices` split a line with one shared helper
- [x] 7.13 The boot-remember prompt keeps its `cur`/`hint`/`ans` local (a function)
- [x] 7.14 `tests/setup-choices.sh`: the exact unattended first run (no flags, no file, fresh state) forwards swaync/hidden/no and nothing else, and writes no file
- [x] 7.15 `tests/setup-choices.sh`: the efibootmgr branch of `other_os` (an entry outside `\EFI\fedora`, and one inside it only)
- [x] 7.16 `tests/setup-choices.sh`: `--no-gaming` is forwarded, by flag and from a saved `gaming=no`

## 8. Verifier findings at 516103a (PR #350)
- [x] 8.1 `save_choices`: a failing write to the temp file (header, kept line or key line) fails the save, so the temp file is removed, machine.conf is left untouched and the "could not save choices" warning is shown; the `{ … } > "$tmp"` group alone returns only its last command's status
- [x] 8.2 `tests/setup-choices.sh`: a write, `chmod` or `mv` failure after `mktemp` leaves machine.conf byte identical and no temp file, warns, and the install runs; a dangling symlinked machine.conf gets a new file at the target with the header and mode 644; `pick` with an out-of-range or non-numeric answer keeps the current state; `ask_remember` with current yes shows `[Y/n] (current: yes)` and Enter keeps yes
- [x] 8.3 design.md "Saved choices file" and task 1.3 describe the `IFS= read -r line` loop with `split_line`, not an `IFS='=' read -r key value` loop

## 9. Verifier suggestions at e4777e1 (PR #350; user: "go for all", 2026-12-10)
- [x] 9.1 `save_choices`: the existing machine.conf is read whole (`read_file`, cat's status checked) before the temp file is made; a failed open or an I/O error part way fails the save like a failed write: file untouched, no temp file, the "could not save choices" warning and summary line
- [x] 9.2 `load_saved`: an existing but unreadable machine.conf does not abort setup under `set -e`: it warns that the file could not be read, so its saved choices are ignored and nothing is saved this run; the run continues as if nothing were saved, `save_choices` is not called (it must not rewrite a file it could not read), and the install summary says the choices were not saved
- [x] 9.3 `split_line` splits strictly at the first `=` by parameter expansion (`${line%%=*}`, `${line#*=}`), so `notifications=mako=` has the value `mako=` (invalid: warned and ignored); a line without `=` is all key
- [x] 9.4 `tests/setup-choices.sh`: the header write failing on a first save (no existing file); a failed read in `save_choices` (9.1); an unreadable machine.conf (9.2); `notifications=mako=` (9.3)
