# Tasks: setup-remember-choices

## 1. Arguments and saved file
- [x] 1.1 In `setup.sh`, replace the pass-through `args=("$@")` with one parse loop: `--notifications=`, `--boot-menu=`, `--boot-remember=`, `--gaming`/`--no-gaming`, `--cursors=` set `flag_<key>` (last wins); every other argument goes unchanged into `rest`
- [x] 1.2 Validate the known flag values (notifications swaync|mako, boot-menu hidden|show, boot-remember yes|no, cursors options|fun|all|none); an invalid one exits 1 before any save or install: notifications, boot-menu and boot-remember with system.sh's wording; cursors with a new message in the same form (system.sh has no `--cursors` check and user.sh passes the value straight to cursors.sh)
- [x] 1.3 `load_saved`: read `${XDG_CONFIG_HOME:-$HOME/.config}/umbra/machine.conf` with a `while IFS='=' read -r key value || [ -n "$key" ]` loop (so a last line without a trailing newline is still read), skipping blank and `#` lines; accept only the keys and values of the design.md table into `saved_<key>`; warn (file + line) and ignore anything else; never `source`/`eval`
- [x] 1.4 `save_choices`: write the chosen keys (flag, prompt answer, or already saved; `cursors=none` drops the key) with the header comment, through a temp file in the same directory and `mv`, `mkdir -p` first, only when the content changed

## 2. Resolution
- [x] 2.1 Set `grub_file=/etc/default/grub` once near the top (one line, so 4.2 can point it elsewhere). Current-state helpers: notifications (`rpm -q mako` and `rpm -q SwayNotificationCenter`), boot menu (`grep -qx GRUB_TIMEOUT_STYLE=menu "$grub_file"`), boot remember (`grep -qx GRUB_SAVEDEFAULT=true "$grub_file"`); every helper reads `"$grub_file"`, never the literal path; a missing grub file reads as hidden/no
- [x] 2.2 Resolve each key in the order flag > saved > prompt > current state > default (design.md)
- [x] 2.3 Notification prompt: only on a TTY with no flag and no saved value; Enter picks the current state, labelled `(current)`
- [ ] 2.4 Boot prompts: only on a TTY, with no flag and no saved value, and when `other_os` finds another OS (so `os-prober` is skipped when a value is saved); the remember sub-prompt is skipped when `--boot-remember` is given or saved; Enter picks the current state
- [ ] 2.5 Call `save_choices` after resolution, before `sudo bash scripts/system.sh`
- [ ] 2.6 Build the forwarded arguments: `rest`, then `--notifications=`, `--boot-menu=`, `--boot-remember=` always, `--gaming`/`--no-gaming` when set, `--cursors=` when set and not `none`; pass the same list to system.sh and user.sh

## 3. Docs
- [ ] 3.1 `setup.sh` header: say choices are saved to `~/.config/umbra/machine.conf` and re-used, flags override and update them, `--cursors=none` clears the cursor choice; drop "swaync when unattended"
- [ ] 3.2 `README.md`: §3 "Flags:" paragraph (README.md:118) gets the same facts, replacing "swaync when unattended"; §2 step 5 (README.md:78, "`setup.sh` asks instead") becomes "asks, unless already saved"; the notifications row of the features table (README.md:168, "asked when run in a terminal") becomes "asked once in a terminal, then saved"

## 4. Verification
- [ ] 4.1 `orca-lc gate` passes; `shellcheck setup.sh` adds no new warnings over main
- [ ] 4.2 Stubbed run of `setup.sh` (no install): from the session scratchpad, copy `setup.sh` into a temp tree whose `scripts/system.sh` and `scripts/user.sh` are stubs that print their arguments, put stub `sudo` (runs its arguments without root), `rpm`, `efibootmgr` and `os-prober` first in `PATH`, point `XDG_CONFIG_HOME` at a temp dir, and in the copy `sed` the `grub_file=/etc/default/grub` line to a temp grub file. Check, each with `</dev/null` unless noted:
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
