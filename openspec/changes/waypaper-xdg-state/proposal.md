# Waypaper: keep the chosen wallpaper out of the repo-managed config.ini

Ticket: FDRN-157 (GitHub issue #157)

## Why

Waypaper (the picker, `waypaper --wallpaper`, and so `set-wallpaper` and the Nemo
action) saves the chosen wallpaper into `~/.config/waypaper/config.ini`
(`wallpaper = …`, `dotfiles/config/waypaper/config.ini:11`), because
`use_xdg_state = False` (`:29`). That file is installed from the repo by
`scripts/user.sh`'s config loop (`scripts/user.sh:83-93`, `install_file` at
`:45-53`). After a wallpaper change the live file differs from the repo, so the
next run of `user.sh` (or `setup.sh`) backs it up as `config.ini.bak-<stamp>` and
reinstalls the repo version. The next login's `waypaper --restore`
(`dotfiles/config/niri/config.kdl:114`) then brings back the default wallpaper.

## What Changes

- `dotfiles/config/waypaper/config.ini`: `use_xdg_state = True`. Waypaper 2.9 then
  writes the wallpaper, monitors, backend and folder to
  `${XDG_STATE_HOME:-~/.local/state}/waypaper/state.ini`, a file the repo does not
  manage, and its own saves leave config.ini byte-identical (checked in a scratch
  HOME, see design.md).
- `scripts/user.sh`, wallpaper step: when `state.ini` does not exist yet, write a
  seed one (`backend = awww`, `folder = ~/Pictures/Wallpapers`, `monitors = All`,
  `wallpaper = ~/Pictures/Wallpapers/umbra-construction-v2.png`). An existing
  `state.ini` is never touched. Without the seed, Waypaper 2.9 falls back to
  `~/Pictures` as the picker folder on the first run with state enabled.
- Comments and docs that say the choice is saved in `config.ini` now name
  `state.ini`: the Nemo action's header comment and the README wallpaper bullet (§7).

## Out of scope

- `dotfiles/local-bin/set-wallpaper` is not changed. Its comment ("Waypaper saves
  it") stays true, and draft PR #408 (FDRN-158) rewrites that file.
- Picker *settings* changed in the GUI (fill, sort, transitions, …) still go into
  `config.ini` and are still reset by a re-run. The ticket is only about the chosen
  wallpaper (follow-up noted to the orchestrator).
- No migration of a wallpaper already saved in an existing `config.ini`: see
  design.md.

## Impact

- Files: `dotfiles/config/waypaper/config.ini`, `scripts/user.sh`,
  `dotfiles/local-share/nemo/actions/set-wallpaper.nemo_action`, `README.md`.
- No new packages, flags or files in the repo.
