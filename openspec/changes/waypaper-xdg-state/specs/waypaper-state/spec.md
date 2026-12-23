## ADDED Requirements

### Requirement: The chosen wallpaper survives a re-run of setup
The repo's Waypaper config SHALL set `use_xdg_state = True`, so that Waypaper keeps
the chosen wallpaper in `${XDG_STATE_HOME:-~/.local/state}/waypaper/state.ini`, a
file `scripts/user.sh` never overwrites. A wallpaper change through Waypaper
(picker, `--wallpaper`, `set-wallpaper`, the Nemo action) SHALL NOT change
`~/.config/waypaper/config.ini`.

#### Scenario: Re-run after a wallpaper change
- **WHEN** the user picks another wallpaper and then re-runs `scripts/user.sh`
- **THEN** no `~/.config/waypaper/config.ini.bak-*` is created
- **AND** `state.ini` still names the chosen wallpaper, so `waypaper --restore` at the next login shows it

### Requirement: Waypaper state is seeded on first setup
`scripts/user.sh` SHALL create
`${XDG_STATE_HOME:-$HOME/.local/state}/waypaper/state.ini` when it does not exist,
with `backend = awww`, `folder = ~/Pictures/Wallpapers`, `monitors = All` and
`wallpaper = ~/Pictures/Wallpapers/umbra-construction-v2.png` under `[State]`. It
SHALL NOT modify an existing `state.ini`.

#### Scenario: Fresh install
- **WHEN** `scripts/user.sh` runs and no `state.ini` exists
- **THEN** `state.ini` is created with the four seed keys
- **AND** the Waypaper picker opens on `~/Pictures/Wallpapers`

#### Scenario: Existing state
- **WHEN** `scripts/user.sh` runs and `state.ini` already names another wallpaper
- **THEN** `state.ini` is unchanged
