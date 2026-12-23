# Design: waypaper-xdg-state

## Context

Facts from Waypaper 2.9 (`~/.local/share/waypaper-venv/lib/python3.14/site-packages/waypaper/`):

- `config.py` `read()` reads `wallpaper`, `monitors`, `backend` and `folder` from
  `config.ini`. `read_state()` runs after it only when `use_xdg_state` is true and
  reads `[State]` from `user_state_path("waypaper")/state.ini` (platformdirs, so it
  honours `XDG_STATE_HOME`).
- `read_state()` keeps config.ini's wallpaper when the state has none
  (`fallback=""`). Its folder is a different matter: it falls back to
  `user_pictures_path()` (`~/Pictures`), *not* to config.ini's
  `folder = ~/Pictures/Wallpapers`. A missing `state.ini` therefore points the
  picker at `~/Pictures`, and the first save writes `folder = ~/Pictures` into the
  state. This was reproduced in a scratch HOME.
- `__main__.py`: `--wallpaper`, `--restore` and `--random` call only
  `save_state_file()` when `use_xdg_state` is true, so config.ini is not written.
- The GUI calls `cf.save()`, which still rewrites config.ini. With
  `use_xdg_state = True` it skips `wallpaper`, `monitors`, `backend` and `folder`
  and rewrites the other keys from their current values. In a scratch HOME with the
  repo file (`@HOME@` rendered, `use_xdg_state = True`), `read(); read_state();
  save()` left config.ini byte-identical, also after a wallpaper change.
- `post_command` (the `.current` symlink for gtklock) still runs on every change,
  whatever `use_xdg_state` says.
- The live `~/.config/waypaper/config.ini` on the dev machine is identical to the
  rendered repo file, so it holds no custom choice to carry over.

## Approach

1. In `dotfiles/config/waypaper/config.ini`, set `use_xdg_state = True`. Keep the
   `wallpaper = …umbra-construction-v2.png` line: it is the default when the state
   has no wallpaper.
2. In `scripts/user.sh`'s wallpaper step, next to the `.current` line, seed
   `"${XDG_STATE_HOME:-$HOME/.local/state}/waypaper/state.ini"` only when it does
   not exist (`mkdir -p` the directory, `printf` four keys under `[State]`):

   ```
   [State]
   backend = awww
   folder = ~/Pictures/Wallpapers
   monitors = All
   wallpaper = ~/Pictures/Wallpapers/umbra-construction-v2.png
   ```

   This follows the same never-overwrite pattern as the `.current` symlink. It does
   not use `install_file`, which would back up and reset the user's choice.
3. Docs: in `set-wallpaper.nemo_action:2-4`, "saved in waypaper/config.ini" becomes
   "saved in Waypaper's state file". README §7's wallpaper bullet says the choice is
   kept in `~/.local/state/waypaper/state.ini`, which re-running setup leaves alone.

## Overlap

Draft PR #408 (FDRN-158, branch `fdrn-158/work`, unmerged) changes
`dotfiles/local-bin/set-wallpaper` (an awww-daemon check). It also notes that
config.ini and `.current` are not rolled back when awww rejects an image. This
change leaves `set-wallpaper` alone and takes on none of #408's concerns. After
this change, #408's rollback note concerns `state.ini` instead of `config.ini`.
Built on origin/main.

## Verification

- `orca-lc gate` (shellcheck over `user.sh`).
- Scratch-HOME run of the seed snippet: a missing `state.ini` gets the seed, and an
  existing one is left byte-identical.
- The ticket's done-when, manual on a session: change the wallpaper, re-run
  `scripts/user.sh`, log out and back in. The chosen wallpaper is restored and no
  `~/.config/waypaper/config.ini.bak-*` is created.

## Decisions

- Move the selection out with Waypaper's own `use_xdg_state = True` rather than
  excluding config.ini from `install_file` or installing it only when missing.
  Waypaper supports it natively and config.ini stays repo-managed — decided:
  propose (delegated: user away)
- Seed `state.ini` from `user.sh` when it is missing, because without it Waypaper
  2.9 resets the picker folder to `~/Pictures`. The seed is written inline with
  `printf` in the wallpaper step, never overwrites, and honours `XDG_STATE_HOME`.
  No new dotfiles directory for a single file — decided: propose (delegated: user
  away)
- Keep `wallpaper = …` in config.ini as the default when the state has no
  wallpaper — decided: propose (delegated: user away)
- No migration of a wallpaper already saved in an existing config.ini. The seed
  uses the default. The user's own machine has no custom choice (live file ==
  repo), and an older install that has one keeps it in the `config.ini.bak-*`
  that user.sh writes — decided: propose (delegated: user away)
- Leave `dotfiles/local-bin/set-wallpaper` untouched. Its comment stays accurate,
  and #408 rewrites the file — decided: propose (delegated: user away)
- GUI settings (fill, sort, transitions) still reset on re-run: out of scope here,
  sent as a follow-up — decided: propose (delegated: user away)
- No new test file. The gate is shellcheck, test edits are locked, and the check is
  a scratch-HOME run plus the manual done-when — decided: propose (delegated: user
  away)
- One OpenSpec change, one PR — decided: propose (delegated: user away)
