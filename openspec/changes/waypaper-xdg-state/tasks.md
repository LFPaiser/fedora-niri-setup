# Tasks: waypaper-xdg-state

## 1. Config and seed
- [x] 1.1 `dotfiles/config/waypaper/config.ini:29`: `use_xdg_state = False` → `use_xdg_state = True`; change nothing else in the file (keep `wallpaper =` as the default)
- [x] 1.2 `scripts/user.sh`, wallpaper step after the `.current` line (`:164`): when `"${XDG_STATE_HOME:-$HOME/.local/state}/waypaper/state.ini"` does not exist, `mkdir -p` its directory and write `[State]` with `backend = awww`, `folder = ~/Pictures/Wallpapers`, `monitors = All`, `wallpaper = ~/Pictures/Wallpapers/umbra-construction-v2.png` (literal `~`, as Waypaper writes it), plus a one-line comment on why (Waypaper falls back to ~/Pictures without it); never overwrite an existing file

## 2. Docs
- [x] 2.1 `dotfiles/local-share/nemo/actions/set-wallpaper.nemo_action:2-4`: "saved in waypaper/config.ini" → "saved in Waypaper's state file"
- [x] 2.2 `README.md` §7 wallpaper bullet (~`:287-290`): say the choice is kept in `~/.local/state/waypaper/state.ini`, which re-running setup does not touch
- [x] 2.3 Do not edit `dotfiles/local-bin/set-wallpaper` (draft PR #408 owns it)

## 3. Verification
- [ ] 3.1 `orca-lc gate` passes
- [ ] 3.2 Scratch HOME (not committed): run the seed lines with `HOME`/`XDG_STATE_HOME` pointed at a temp dir. A missing file gets the seed; with an existing `state.ini` holding another wallpaper, the file is byte-identical afterwards. Then, with Waypaper's venv python (`-I`), `Config().read(); read_state()` on the rendered config.ini and the seed shows `image_folder_list == [~/Pictures/Wallpapers]`
- [ ] 3.3 State the manual done-when for the user in the PR body: change wallpaper, re-run `scripts/user.sh`, log out/in → chosen wallpaper restored, no `config.ini.bak-*`
