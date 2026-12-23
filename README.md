# Fedora + niri setup

Everything needed to set up a themed niri desktop on Fedora, on real hardware or in a VirtualBox VM for testing.

- **Desktop:** Fedora 44 + [niri](https://github.com/YaLTeR/niri), a scrollable-tiling Wayland compositor.
- **Look:** **Umbra**, a warm plum + amber palette taken from the bundled wallpaper
  (`wallpapers/umbra-construction-v2.png`), used everywhere: niri, a custom waybar, Ghostty, Kitty, fuzzel,
  swaync (or mako), GTK 4 / libadwaita apps, Firefox (the Umbra theme on AMO) and the lock screen. Login is a text greeter
  (greetd + tuigreet); the lock screen (gtklock) shows the darkened wallpaper, clock + date and a password field.
- **Uses:** development, gaming (on real hardware), browsing and video.

One command (`./setup.sh`) installs and configures everything. It is safe to
re-run. If a config file of yours differs from the repo's, the old one is kept
as `<file>.bak-<date>`.

```
setup.sh                  entry point (run as your user, asks for sudo once)
scripts/                  installer steps: scripts/system.sh (root), scripts/user.sh (user),
                          scripts/cursor-recolor.py, scripts/cursors.sh,
                          scripts/papirus-umbra.sh, scripts/gen-emoji.py;
                          VM only: scripts/build-ks-iso.sh rebuilds oemdrv-ks.iso from
                          ks/ks.cfg (--check compares them)
scripts/packages/         package names system.sh installs, one file per step;
                          checked by ci/packages.sh; read.sh is the reader both use
system-files/             system config copied into place: firefox-policies.json,
                          greetd-config.toml, umbra-vtrgb.service and vtrgb
dotfiles/                 config/, local-bin/, local-share/, firefox/ and the rest of the
                          dotfiles copied into $HOME (@HOME@ is replaced with your home dir)
docs/                     extra documentation (apps.md, ...)
wallpapers/               default wallpaper (the Umbra palette is derived from it;
                          Fedora's own night wallpaper is set up as the second option)
ks/                       VM only: unattended install (wipes the disk!) and oemdrv-ks.iso
tests/                    stubbed checks that install nothing: tests/setup-choices.sh (saved choices),
                          tests/cursor-recolor.sh (atomic cursor theme build),
                          tests/packages.sh (the package lists' reader, system.sh's helpers, ci/packages.sh)
ci/                       CI checks, runnable locally: ci/shellcheck.sh (every shell script),
                          ci/packages.sh (every package name resolves on Fedora),
                          ci/packages-report.sh (the weekly run's issue; --dry-run)
vm_ed25519                VM only (optional, not committed): SSH key for the test VM
```

Planned work and known bugs are tracked in [GitHub issues](https://github.com/LFPaiser/fedora-niri-setup/issues)
(labelled by type, `area:*` component, `priority:*` and `hw` for real-hardware-only items);
`TODO.md` keeps the older checklist.

---

## 1. Before installing (on Windows)

These steps assume dual-boot with Windows. Check that the storage controller
is in AHCI mode (not Intel RST/RAID) in the BIOS/UEFI setup; otherwise the
Fedora installer may not see the drives.

1. **Back up** anything important on the drive you will shrink.
2. **Make room.** Recommended: in *Disk Management* (`diskmgmt.msc`), right-click
   a partition with enough free space → *Shrink Volume* → about **100 GB**. Leave
   the space *unallocated*.
   - Alternative: if the PC has a second drive, give Linux the whole drive after
     moving its data. This is the cleanest option, since Windows and Linux never
     share a disk.
3. **Turn off Fast Startup:** Control Panel → Power Options → *Choose what the
   power buttons do* → untick *Turn on fast startup*. With it on, Windows keeps
   its disks "half-mounted" and the clock can go wrong.
4. **BitLocker:** if `C:` is encrypted, save its recovery key first
   (`manage-bde -protectors -get C:` in an admin terminal). Changing boot
   entries can make Windows ask for it once.
5. **Secure Boot can stay on.** The script signs the NVIDIA driver for you (see §3).
6. **Create the USB stick** with [Fedora Media Writer](https://fedoraproject.org/workstation/download):
   choose **Fedora Workstation 44**. It has a graphical installer that handles
   dual-boot well. GNOME stays installed as a fallback session (pick it in the
   greeter with F3), but `setup.sh` replaces GDM with greetd + tuigreet.
7. **Get this folder onto the PC.** Copy it to a second USB stick, or
   `git clone` this repository after installing.
   Leave out the `vm_ed25519` key, if you made one; it only belongs to the test VM.

## 2. Install Fedora

1. Reboot with the USB plugged in and press the boot-menu key at the vendor logo
   (often **F12**, F11, F8 or Esc). If nothing happens, enable the boot menu in
   the BIOS/UEFI setup (often F2 or Del).
2. Choose *Start Fedora Workstation Live* → *Install Fedora*.
3. **Installation destination:** pick the disk with the free space. Choose
   *Automatic* storage and **do not** tick "reclaim space" or delete anything.
   Fedora will use only the unallocated space (btrfs).
4. Create your user, tick *Make this user administrator*, and finish.
5. Reboot. The GRUB menu offers both Fedora and Windows Boot Manager, but it is
   hidden by default: the default entry boots after 1 s, and pressing **Esc** repeatedly
   right after power-on shows it. When another OS is found, `setup.sh` asks instead, unless already saved:
   hidden or shown every boot (5 s), and whether to remember the last choice
   (`--boot-menu=hidden|show`, `--boot-remember=yes|no`; set up by `scripts/system.sh`).

## 3. Run the setup

Connect to the internet, open a terminal in GNOME and run:

```bash
cd ~/fedora-niri-setup        # wherever you put the folder
chmod +x setup.sh scripts/*.sh
./setup.sh
```

On real hardware it automatically:

- adds RPM Fusion, the Ghostty COPR, the VS Code repo and Flathub, then updates everything;
- installs niri and the whole desktop (see §5), themes, fonts, CLI tools, dev tools and full codecs;
- installs **GPU drivers** for the GPUs it finds:
  - Intel: `intel-media-driver` (hardware video decoding);
  - AMD: the RPM Fusion "freeworld" Mesa VA-API/VDPAU drivers;
  - NVIDIA: `akmod-nvidia` plus CUDA, VA-API and suspend support, with the GPU powering off when idle to save battery;
- installs **LibreOffice** (documents, spreadsheets, presentations) from Flathub;
- installs **gaming** tools: Steam, GameMode, MangoHud, gamescope, Heroic (Epic/GOG) and ProtonUp-Qt;
- replaces GDM with **greetd + tuigreet** (a text login that starts niri) and makes fish your shell;
- sets the keyboard to **Brazilian ABNT2** (US as second layout) on the console, login and desktop;
- keeps the system language in **English** but uses **Brazilian formats** (dates, 24h clock, R$, A4,
  metric); numbers keep the decimal point, which shell scripts rely on;
- installs **fcitx5** (input method: ABNT2/US plus Japanese, Chinese, Korean) and makes **Nemo** the file manager;
- installs **herdr**, **Claude Code** and **Orca** (see §4);
- builds **awww** (the wallpaper daemon, successor of swww) and installs the **Waypaper** picker.

**Secure Boot + NVIDIA:** the script asks you to choose a one-time password.
On the next reboot a blue *MOK management* screen appears. Choose **Enroll MOK →
Continue → Yes**, type that password, then reboot. Without this step the
NVIDIA driver won't load while Secure Boot is on.

Wait ~5 minutes after the script finishes (the NVIDIA module builds in the
background), then **reboot**. Check with `nvidia-smi`, which should list your NVIDIA GPU.

### Flags & environment

Every option parsed by `setup.sh`, `scripts/system.sh` and `scripts/user.sh` is listed here.
Pass flags to `./setup.sh`; set environment variables before running it.

| Flag | Values | Effect |
|---|---|---|
| `--gaming`, `--no-gaming` | flags | Force or skip the gaming tools; by default they are installed only on real hardware |
| `--notifications=` | `swaync` \| `mako` | Notification daemon; asked when run in a terminal, else the installed one is kept |
| `--cursors=` | `options` \| `fun` \| `all` \| `none` | Extra cursor themes (see [Customizing](#7-customizing)); the default cursor is always installed. `none` clears a saved cursor choice |
| `--boot-menu=` | `hidden` \| `show` | GRUB menu; asked only when another OS is installed |
| `--boot-remember=` | `yes` \| `no` | Boot the last chosen entry next time; asked together with `--boot-menu` |
| `--godot[=VERSION]`, `--no-godot` | version, e.g. `4.7.2` (default: latest stable) | Godot editor (official build); asked when run in a terminal, skipped when unattended. See below |
| `--godot-templates` | flag | Also install Godot's export templates (~1 GB); asked together with `--godot` |
| `--discord-phoenix`, `--no-discord-phoenix` | flags | Build and install **Discord Phoenix** (see [What you get](#5-what-you-get)); asked when run in a terminal, skipped when unattended |

The choices you make for `--gaming`/`--no-gaming`, `--notifications`, `--cursors`, `--boot-menu` and
`--boot-remember` (flags and answers) are saved to `~/.config/umbra/machine.conf` and re-used on
later runs, attended or not, without asking again (Godot and Discord Phoenix are not saved). A flag overrides and updates the saved value;
you can edit or delete the file.

`--godot` installs the **Godot** game engine editor in `~/.local/opt/godot/<version>`, with
`godot` on `PATH`, a launcher entry and the `project.godot` file type. Re-run with another
`--godot=VERSION` to switch; older versions stay installed. The official build is used instead
of Flathub's because it reports `<version>.stable.official` (projects can pin that) and it reaches
external editors and SDKs without a sandbox.

| Environment variable | Value | Effect |
|---|---|---|
| `ORCA_DIR` | path (default `~/.local/src/orca-stable`) | Where Orca is cloned and updated (see [After the first login](#4-after-the-first-login)) |
| `SATTY_UPDATE` | any non-empty value | Fetch the latest Satty release again even if it is already installed |
| `TARGET_USER` | user name | Which user `scripts/system.sh` configures when it is not run through sudo (normally supplied by `setup.sh`) |

### What gets downloaded and run

`setup.sh` fetches code from the internet. Run it only on a network you trust.

- **As root (`scripts/system.sh`):** package repositories (RPM Fusion, the Ghostty COPR, VS Code and Flathub) and their packages, plus the Layan cursor tarball from the `master` branch of `vinceliuice/Layan-cursors`.
- **As your user (`scripts/user.sh`):** `https://mise.run` is piped to `sh` and `https://claude.ai/install.sh` is piped to `bash` (see [#297](https://github.com/LFPaiser/fedora-niri-setup/issues/297)). Release files are fetched from GitHub for JetBrainsMono Nerd Font, uosc, herdr, fastfetch and Satty, and `awww` is cloned from Codeberg; herdr is dropped into `~/.local/bin` without a checksum (see [#6](https://github.com/LFPaiser/fedora-niri-setup/issues/6)). Orca is cloned from GitHub and its `install.sh` is run. With `--discord-phoenix`, `Vendicated/DiscordPhoenixPatcher` is cloned from GitHub and run with Node, and it downloads Discord's client from Discord.

To skip optional parts: `--no-gaming` skips the gaming tools, `--notifications=mako` picks mako instead of swaync, `--cursors=options|fun|all` adds extra cursor themes, and `ORCA_DIR` moves the Orca checkout. The default cursor theme is always installed.

## 4. After the first login

```bash
passwd                                    # if you used a temporary password
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
ssh-keygen -t ed25519                     # then:
gh auth login                             # uploads the key to GitHub
```

- **Orca (first launch):** update the stable checkout before the first session,
  then sign in to Claude Code:
  ```bash
  cd ~/.local/src/orca-stable && git pull && ./install.sh   # same command updates Orca later
  claude                                                     # log in once
  herdr                                                      # agent workspaces
  ```
  `install.sh` re-links `orca-lc`, the hooks, skills and agents into `~/.claude`.
  To keep Orca elsewhere, set `ORCA_DIR=/path` before running `setup.sh`.
- **Firefox:** sign in to sync. uBlock Origin and the Umbra theme install themselves on first
  start; then close Firefox and re-run `scripts/user.sh` to add userChrome.css/user.js to the profile.
- **VS Code:** turn on Settings Sync (Accounts menu) with the same account as your other machines;
  it brings themes, icons, extensions and profiles.
- **Steam:** Settings → Compatibility → *Enable Steam Play for all titles*
  (Proton). Use ProtonUp-Qt to add GE-Proton for problem games.
- **Run games on the NVIDIA GPU.** The desktop itself runs on the Intel GPU,
  which is good for battery. In Steam → game → Properties → Launch options:
  ```
  __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia gamemoderun mangohud %command%
  ```
  For other apps: `switcherooctl launch <app>`. Check which GPU a game uses
  in the MangoHud overlay (Right Shift+F12 toggles it).
- **Monitors:** run `niri msg outputs`, then set mode/scale in
  `~/.config/niri/config.kdl` (there is a commented `output` example). On many
  hybrid-graphics laptops the HDMI port is wired to the NVIDIA GPU, so an
  external screen needs the NVIDIA driver working.

## 5. What you get

| Area | Choice |
|---|---|
| Login | greetd + tuigreet (remembers the last user, shows the time) |
| Compositor | niri, rounded corners, thin shadows, gradient focus ring, overview with wallpaper backdrop |
| Bar | **waybar**, 4 interchangeable presets (default: *faixa*, a thin floating band). Workspaces, window title with app icon, clock + calendar (day and month in Portuguese), weather (5 sources with automatic fallback; expected rain in mm next to the temperature on rainy days), media, CPU/RAM/uptime, dnf updates (click to pick which), GitHub notifications, clipboard, input method, Wi-Fi menu, Bluetooth, battery, volume, notifications (bell + count; click: notification center, right-click: do-not-disturb, middle: clear all), stay-awake, power menu |
| Input method | **fcitx5**: ABNT2 + US layouts, plus Japanese (Mozc), Chinese (Pinyin) and Korean (Hangul). Candidate window in the Umbra theme (`dotfiles/local-share/fcitx5/themes/umbra`, same card as the notifications) |
| Terminal | **Ghostty**, one process for all windows (Kitty as fallback on Super+Alt+T, same image protocol and split keys; Foot for emergencies). Default for `Terminal=true` apps and Nemo via `xdg-terminal-exec`. Bar pop-ups (volume, network, weather, updates) open floating |
| Launcher / notifications / lock | fuzzel / **swaync** by default, or mako (`setup.sh --notifications=mako`; asked once in a terminal, then saved). swaync pauses a notification while the mouse is over it and keeps a notification center; clicking a notification runs its default action, its × only closes it. Both play a sound through the Notifications volume group, silent in do-not-disturb and for low urgency / gtklock + swayidle (after 1 h idle the screen dims to 60% black with `idle-fade`, locks 1 min later, screens off 30 min after the lock) |
| Volume/brightness pop-up | wob, via `~/.local/bin/osd` |
| Volume groups | **Media**, **Notifications**, **System**, **Calls**: each its own volume in front of the master (PipeWire loopbacks + WirePlumber role routing; apps that set no role are Media). **wiremix** (middle-click the volume icon) adjusts groups and single apps |
| Screen recording / annotation | `~/.local/bin/record` (wf-recorder, H.264 + AAC, with the computer's sound) / satty |
| Mic and recorder icons | in the bar's audio group (volume, mic, recorder; brightness, do-not-disturb and stay-awake sit with the power button): mic muted (crossed out) / on / **in use** (red, apps in the tooltip); recorder idle (click: screen, right: area) / **recording** (red timer, click stops) |
| Clipboard | cliphist history (Super+Shift+V): last 200 items, password-manager copies skipped; Shift+Del deletes an item, Ctrl+Shift+Del clears all |
| Emoji / calculator | fuzzel pickers: emoji by English or Portuguese name, typed into the focused window with wtype (Super+Ctrl+Space); quick calculator on qalc (Super+Ctrl+=) |
| Theme | Umbra (custom), adw-gtk3-dark + an Umbra `gtk-4.0/gtk.css`, Papirus-Dark icons with violet folders (`scripts/papirus-umbra.sh`), Layan white cursor with an Umbra amber → lilac outline, Inter + JetBrainsMono Nerd Font; Qt apps via qt6ct; login screen and text console in Umbra colours |
| Wallpaper | awww + Waypaper (Super+Shift+W), optional slideshow |
| Files | **Nemo** (default for folders; Nautilus kept for GNOME dialogs). Right-click: "Abrir no terminal" (Ghostty), "Definir como wallpaper" (through Waypaper, the lock screen follows), "Copiar caminho", and compress/extract (`nemo-fileroller`). Actions live in `dotfiles/local-share/nemo/actions` |
| Text editor | **GNOME Text Editor** with the Umbra colour scheme (`dotfiles/local-share/gtksourceview-5/styles/umbra.xml`, Ghostty colours) and JetBrains Mono 11 |
| "sistema" workspace | Super+0 / Super+': fastfetch + live journal warnings + btop, opened at login. fastfetch has its own Umbra config (`fastfetch/config.jsonc`: Portuguese labels with icons, amber bars). The distro logo is animated in two Umbra colours (a random pair each time), paused while the workspace is not on screen. The three windows run in Foot (`foot/sistema.ini`): it costs a fraction of software-rendered Ghostty's CPU in the VM. btop updates once a second |
| Agents | **herdr** (agent workspaces) + **Claude Code** + **Orca** (stable checkout in `~/.local/src/orca-stable`) |
| Shell | fish + Starship prompt (mise; Umbra, two lines: blocks with folder · git · project language, slow-command time and clock on the right; `❯` turns red on failure), zoxide (`z`), fzf (Ctrl+R/Ctrl+T), fisher + the `done` plugin (desktop notification when a command over 10 s ends while another niri window has focus; interactive programs excluded), eza (`ls`/`ll`/`la`/`tree`, Umbra theme), file colours via vivid `LS_COLORS` (mise; Umbra), bat (`cat`, Umbra theme), lazygit (mise; `lg`, Umbra, diffs through delta; `|` toggles side by side), btop. Shortcuts are fish `abbr` (expand on Space: `ll`, `cat`, `lg`, git `g` `gs` `gd` `ga` `gc` `gp` `gl` `gsw`, `!!`), plus `mkcd` and `extract` functions and the direnv hook |
| Git | `~/.config/git/config`: delta (mise) as pager (Umbra syntax colours, line numbers, changed words highlighted; `n`/`N` jump between files), `git ds` for a side-by-side diff (`git dss` for a commit), zdiff3 conflicts, rerere, histogram diffs, push without `-u`; aliases `st` `sw` `co` `br` `ci` `amend` `unstage` `undo` `last` `lg` (graph log). Identity stays in `~/.gitconfig` |
| Dev | VS Code (themes, extensions and profiles via its Settings Sync), gcc/cmake, **mise** ([`config.toml`](dotfiles/config/mise/config.toml) is the source of truth): runtimes Node LTS, Python 3.13, Go 1.26, Rust; CLI tools starship, lazygit, delta, vivid, direnv, shellcheck, gitleaks, and the npm CLIs codegraph and openspec (used by Orca). The prompt, git's pager and file colours come from mise. `mise upgrade` updates them within the pinned versions; per project: `mise use node@22`. Also uv, gh, Podman + Toolbox + Distrobox, Docker (+ Compose, Buildx), optional **Godot** (`--godot`) |
| Video | full codecs (RPM Fusion ffmpeg), **mpv** with the uosc interface + thumbnails (Umbra colours, Inter font), yt-dlp (`mpv <youtube-url>` works) |
| Browser | Firefox + uBlock Origin |
| Office | **LibreOffice** (Flathub): Writer (documents), Calc (spreadsheets), Impress (presentations) |
| Chat (opt-in) | **Discord Phoenix** (`setup.sh --discord-phoenix`; asked when run in a terminal): Discord's unreleased native client, downloaded from Discord and patched locally by [Vendicated/DiscordPhoenixPatcher](https://github.com/Vendicated/DiscordPhoenixPatcher) to remove its access gate and turn on Experiments. Not the regular Discord app, and modified clients break Discord's terms, so signing in carries some account risk. Patcher in `~/src/DiscordPhoenixPatcher`, app in `~/.local/opt/discord-phoenix` (launcher entry "Discord (Phoenix)"). It never updates itself: a daily timer runs `discord-phoenix-update check` and, when there is an update, shows an urgent notification rating the patcher change ✅ SAFE (patch code unchanged since the installed build), ⚠️ UNKNOWN (changed, not reviewed) or ⛔ UNSAFE (runs programs, new hosts, reads env/home files, rewritten history: review first). Clicking it updates (old build kept); `discord-phoenix-update status`, `review` and `rollback` by hand. Files in `dotfiles/discord-phoenix` |
| Gaming (real HW) | Steam + Proton, GameMode, MangoHud, gamescope, Heroic, ProtonUp-Qt |

**Docker and root equivalence.** The default install starts `docker` and adds the target user to the `docker` group (`scripts/system.sh`, "Development" step). Group membership lets any process started by that user launch a privileged container and become root without a password: it is effectively root access, and it bypasses the password prompt you expect from `sudo`. The same step installs rootless Podman, Toolbox and Distrobox, so prefer `podman` for everyday containers. If you do not need rootful Docker or Compose against the Docker daemon, remove the account from the `docker` group and log out and back in for the change to take effect.

## 6. Keyboard cheat sheet

`Super` is the Windows key. **Super+/** shows the full list on screen.

| Keys | Action |
|---|---|
| Super+T | Ghostty terminal |
| Super+Shift+T | Foot terminal (emergency: CPU-rendered, works when the GPU/Ghostty breaks) |
| Super+Alt+T | Kitty terminal (fallback) |
| Super+A (or Space) | app launcher |
| Super+B / Super+E | Firefox / Files (Nemo) |
| Super+; | VS Code |
| Super+Shift+W | wallpaper picker (Waypaper) |
| Super+Shift+V | clipboard history |
| Super+Ctrl+Space | emoji picker (search in English or Portuguese; copies and types it) |
| Super+Ctrl+= | calculator (qalc: `2+2`, `15% of 80`, `5 km to mi`; Enter on empty copies the result) |
| Super+N / Super+Shift+N | dismiss the notification / all of them (they stay in the history) · Super+Ctrl+N opens the notification center (mako: brings the last one back) |
| Super+Q | close window |
| Super+O | overview of all windows/workspaces |
| Super+' | toggle the "sistema" workspace (fastfetch + btop, opened at login) · Super+0 goes there |
| Super+←→↑↓ or H/J/K/L | move focus (↑↓ continue into the workspace above/below) |
| Super+Ctrl+arrows / HJKL | move the window/column (↑↓ also across workspaces) |
| Super+Shift+↑↓ | move the whole workspace up / down |
| Super+1…9 | go to workspace · Super+Ctrl+1…9 move window there (Super+0 is "sistema") |
| Super+U / Super+I | workspace down / up · Super+Tab previous workspace |
| Super+R | cycle column width (⅓, ½, ⅔, full) |
| Super+F / Super+Enter | maximize column / true fullscreen (covers the bar; any app) |
| Super+C | center column |
| Super+- / Super+= | narrower / wider |
| Super+V | float / tile window |
| Super+W | tabbed column |
| Super+[ / Super+] | merge window into neighbour column / split out |
| Print or Super+Shift+S | screenshot (select area; copied + saved to ~/Pictures/Screenshots) |
| Ctrl+Print / Alt+Print | screenshot of the whole screen / the focused window |
| Shift+Print | screenshot of an area, opened in **satty** to annotate (Enter: copy + save) |
| Super+Alt+R / Super+Alt+Shift+R | start/stop recording the screen / an area (red timer in the bar; ~/Videos/Recordings) |
| Super+Alt+L | lock (type the password, Enter to unlock) |
| Super+P or Ctrl+Alt+Delete | power menu (lock, log out, suspend, reboot, shut down) |
| Super+Shift+E | exit niri (asks for confirmation) |
| Super+Shift+P | turn the monitors off |
| Super+Esc | give shortcuts back to niri when an app (VM, game) grabs them |
| Super+Shift+Space | switch keyboard layout ABNT2 ↔ US (fcitx5) |
| Super+Alt+Space | toggle the Asian input method (Shift+Super+Alt+Space cycles Mozc/Pinyin/Hangul) |
| Media keys / Super+F9–F12 | play-pause / volume down, mute, up |
| Super+Shift+F10–F12 | Media group only: mute, down, up (scrolling on the playing track does the same) |

Ghostty: Ctrl+Shift+Enter splits; Ctrl+Shift+H/J/K/L moves between splits;
Ctrl+Shift+Alt+H/J/K/L resizes; Ctrl+Shift+Z zooms a split; Ctrl+Shift+= evens them out;
Ctrl+Shift+T opens a tab.

## 7. Customizing

What is still left to tune (problems to fix and ideas, by priority) is tracked in
[TODO.md](TODO.md).

- **Wallpaper:** put images in `~/Pictures/Wallpapers/` and press **Super+Shift+W**
  (Waypaper) to pick one; it applies immediately with a fade and is restored at
  login. The choice is kept in `~/.local/state/waypaper/state.ini`, which re-running
  setup does not touch. Waypaper also points `~/Pictures/Wallpapers/.current` at it, which the lock
  screen uses. From a terminal: `awww img myimage.jpg`. A slideshow can be turned on in Waypaper.
- **niri:** `~/.config/niri/config.kdl` reloads live on save; run `niri validate`
  to check it.
- **Bar:** presets live in `~/.config/waybar/presets/` (*faixa*, *solida*,
  *refinada*, *minimal*). Try one with `~/.config/waybar/scripts/try refinada`
  and keep it with `try refinada --fixar`. Shared pieces: `modules.jsonc`
  (module settings), `colors.css` (palette), `common.css` (state colours) and
  `scripts/`. Ideas for more modules: `~/.config/waybar/CANDIDATOS.md`.
  Reload with `pkill -SIGUSR2 waybar`. Right-click on the Bluetooth icon turns
  Blueman's tray applet off at login (and back on).
- **Weather location:** defaults to Liberdade, São Paulo. Create
  `~/.config/waybar/weather.local` (not part of the repo) with your
  `WEATHER_NAME`, `WEATHER_LAT`, `WEATHER_LON` and `WEATHER_CPTEC_ID`; the
  format is at the top of `waybar/scripts/weather.sh`. Right-click the weather
  to cycle sources (Open-Meteo, INPE + Open-Meteo, CPTEC/INPE, MET Norway,
  wttr.in); if one is down, the next one is used automatically.
- **Different theme:** Umbra colours are spread across many files. List the files that
  carry the palette from a checkout with
  `git grep -l -i -E '#(26082f|e0a050|c58bd6)' -- dotfiles system-files`, then edit the
  colour definitions in those files. Ghostty also has a theme in `ghostty/themes/Umbra`
  (select it with `theme = ...` in `ghostty/config.ghostty`; list the built-in options
  with `ghostty +list-themes`). Re-run `./setup.sh` after changing files in this repo.
- **"sistema" workspace logo:** `sistema logo umbra` (default: colour wave),
  `sistema logo spin` (fastfetch's 3D spinning logo) or `sistema logo fastfetch`
  (static). The choice is remembered. `spin` needs fastfetch 2.69+: until Fedora ships
  it, `user.sh` installs upstream's build in `~/.local/opt/fastfetch` and drops it once
  Fedora catches up. The colour pairs are at the top of `~/.local/bin/fastfetch-umbra`.
- **Cursor:** the default, Layan-White-Umbra, is built by `system.sh` into
  `/usr/share/icons` and set as the system default (Adwaita is its fallback): it downloads
  [Layan](https://github.com/vinceliuice/Layan-cursors) and recolours its outline with
  `scripts/cursor-recolor.py SRC DST NAME COLOUR [COLOUR2]` (one colour, or a diagonal
  gradient between two). The same script makes other colours of any Xcursor theme.
  More themes, optional: `scripts/cursors.sh options` (everyday ones: Catppuccin
  Mocha in 9 colours, Graphite, Vimix, Layan and its Umbra recolours, Bibata, Breeze,
  Bluecurve, Notwaita, Kanagawa, XCursor Pro, WhiteSur, Qogir, ...), `scripts/cursors.sh fun`
  (Banana, Miku, NieR, PopCat, Retrosmart 8-bit, WarCraft III) or `all`;
  `scripts/cursors.sh list` shows them all. Each is downloaded from its own project.
  To switch theme, change `xcursor-theme` in `niri/config.kdl`,
  `gtk-cursor-theme-name` in `gtk-3.0/settings.ini`, the `Inherits` name in
  `~/.icons/default/index.theme` (written by `scripts/user.sh`) and in
  `/usr/share/icons/default/index.theme` (written by `scripts/system.sh`, needs
  sudo), and the Flatpak `XCURSOR_THEME` override set by `scripts/user.sh`; then
  run `gsettings set org.gnome.desktop.interface cursor-theme NAME`.
- **Lock screen:** `~/.config/gtklock/style.css` (look) and `layout.ui` (which
  widgets show; the Unlock button and "Password:" label are hidden). Test with `gtklock`.
- **A fancier bar/shell (real hardware only):** [Noctalia](https://github.com/noctalia-dev/noctalia-shell)
  and [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell) are
  complete, animated niri shells. They replace waybar, the notification daemon and the OSD. They were
  not used here because they need a real GPU to feel smooth. To try one,
  install it, turn off the bar and notifications with
  `systemctl --user disable --now waybar swaync` (or `mako`) and remove the `osd` line from
  `spawn-at-startup`.
- **Caps Lock as Esc (tap) / Ctrl (hold):** install `keyd` from COPR
  (`dnf copr enable alternateved/keyd`) and map `capslock = overload(control, esc)`.
- **More apps (Flathub):** `flatpak install flathub com.discordapp.Discord com.spotify.Client com.obsproject.Studio`.
  `user.sh` themes Flatpak apps too: user-level overrides share `gtk-3.0`/`gtk-4.0`/`fontconfig` read-only (Umbra `gtk.css`, font aliases) and set the cursor, and it installs the `adw-gtk3-dark` Flatpak theme. Icons, cursor and fonts are forwarded by Flatpak itself; `GTK_THEME` is intentionally unset (it breaks libadwaita apps). Electron apps ignore `gtk.css`. Undo with `flatpak override --user --reset`.

### Language policy

User-facing UI strings are written in Portuguese. Documentation, issue titles and bodies, code comments and commit messages are written in English. File and directory names are English.

Mixed strings to be fixed by their component owners:

- `dotfiles/config/niri/config.kdl:203-256` mixes "App launcher" and "Power menu" with "Arquivos: Nemo" and "Fechar janela em foco"
- `dotfiles/config/waybar/modules.jsonc:168` says "Power menu (Super+P)" while `dotfiles/config/waybar/scripts/github.sh:3` says "gh: sem acesso"
- `TODO.md` and `dotfiles/config/waybar/CANDIDATOS.md` are Portuguese notes; new work belongs in English GitHub issues

## 8. Troubleshooting

| Problem | Fix |
|---|---|
| Black screen / no niri after login | In tuigreet press F3 to pick another session (e.g. GNOME), or switch to a TTY (Ctrl+Alt+F2). Then check `journalctl --user -b -u niri`. |
| Bar, notifications, idle lock or clipboard history gone | They are systemd user services and restart on their own after a crash. Check with `systemctl --user status waybar swaync swayidle cliphist` (or `mako`); restart one with `systemctl --user restart waybar`. |
| No wallpaper | Check `pgrep awww-daemon`; run `awww-daemon & waypaper --restore`. |
| `nvidia-smi` fails after reboot | Wait for `akmods` to finish (`sudo akmods --force`), or Secure Boot key not enrolled: `mokutil --import /etc/pki/akmods/certs/public_key.der` and reboot. |
| Game runs on Intel GPU | Use the launch options in §4; `switcherooctl list` shows the GPUs. |
| Bar/terminal icons are boxes | `fc-cache -f` and check `fc-list | grep JetBrainsMono`. |
| Windows missing from GRUB | `sudo grub2-mkconfig -o /boot/grub2/grub.cfg` |
| Clock wrong in Windows after using Linux | In Linux: `timedatectl set-local-rtc 1` (or make Windows use UTC). |
| Laptop fans / keyboard RGB | Often not handled by stock Linux on gaming laptops. Look for community projects for your model, such as `nbfc-linux` (fan control). |

## 9. The test VM (VirtualBox on Windows)

### Verification status

Recorded against **Fedora 44** in the VirtualBox VM on **2026-11-28**. Where the VM has
no equivalent device, real-hardware behaviour is deliberately left unmarked; the
remaining checks are the `[HW]` items in `TODO.md`.

| Feature | VM | Real hardware | Notes |
| --- | --- | --- | --- |
| Kickstart install, ABNT2 keyboard, `en_US.UTF-8`, UTC | Verified | Not verified | `ks/ks.cfg` + `oemdrv-ks.iso` |
| niri, greetd/tuigreet, fish, themes and fonts | Verified | Not verified | — |
| Chrony clock sync, SSH access | Verified | Not verified | — |
| Ghostty with software rendering | Verified | Not needed | VM OpenGL is 4.1; a real GPU provides 4.3 |
| GPU drivers (NVIDIA/MOK, AMD freeworld, PRIME offload) | n/a | Untested | no GPU in the VM; `TODO.md [HW]` |
| Gaming (Steam, GameMode, MangoHud, gamescope) | Not testable | Untested | `setup.sh` skips it in the VM |
| Laptop power, touchpad, monitor scaling/refresh, audio names, firmware | n/a | Untested | `TODO.md [HW]` |

This table is a status record, not a promise: update it when a hardware ticket closes.

- Attach `oemdrv-ks.iso` to the VM next to the Fedora install ISO. The unattended
  installer reads `ks/ks.cfg` from it (volume label `OEMDRV`). It **wipes the VM disk**;
  never boot that ISO on real hardware.
- The kickstart creates the user `user` (password `changeme`) with a Brazilian ABNT2 keyboard (US second),
  `en_US.UTF-8` and UTC. Edit `ks/ks.cfg` to change them (the user name appears
  twice: the `user` line and `KS_USER` in `%post`), then rebuild the ISO with
  `scripts/build-ks-iso.sh` (needs `xorriso`); `scripts/build-ks-iso.sh --check`
  tells whether the committed ISO matches `ks/ks.cfg`.
- SSH (with a NAT port forward 2222 → 22): `ssh -p 2222 user@127.0.0.1`. For
  key login, create `vm_ed25519` with `ssh-keygen -t ed25519 -f vm_ed25519`, put
  the public key in the `sshkey` line of `ks/ks.cfg`, and use `ssh -i vm_ed25519 ...`.
- The Windows hypervisor is off (`bcdedit /set hypervisorlaunchtype off`) so
  VirtualBox uses VT-x. With it on, VirtualBox falls back to a slow mode and the
  guest freezes. Re-enable for WSL2: admin `bcdedit /set hypervisorlaunchtype auto`, reboot.
- The VM has no real GPU (no Vulkan), so gaming was not testable there and
  `setup.sh` skips it automatically. Copy/paste with Windows doesn't work under niri.
- The VM's virtual GPU only offers OpenGL 4.1 and Ghostty needs 4.3, so in a VM
  `setup.sh` adds `/usr/local/bin/ghostty`, which runs it with software rendering.
  Real hardware doesn't need this. Every Ghostty redraw is then CPU work, which is why
  the always-on "sistema" windows run in Foot.
- `journalctl -b -p warning` in the VM shows `vmwgfx ... seems to be running on an
  unsupported hypervisor`, `This configuration is likely broken` and repeated
  `[drm:vmw_msg_ioctl [vmwgfx]] *ERROR* Failed to open channel.` These are expected
  VirtualBox VMSVGA quirks, not a broken install (`lspci -k` shows the VMware SVGA II
  Adapter using `vmwgfx`). Use the **VMSVGA** display controller with **3D acceleration
  enabled** and at least 128 MB of video memory; none of these messages appear on
  real hardware.
- Clock off by a few seconds at boot (`chronyd: System clock wrong by N seconds`, then
  stepped): VirtualBox starts the guest clock from the Windows host clock, and Windows
  only syncs it now and then. Chrony corrects it a few seconds after boot. The guest
  additions are already installed (VM only). To shrink the offset, resync the host: admin
  `w32tm /resync`. Real hardware has its own RTC and doesn't need any of this.

**VM-only rule:** anything that exists only because of VirtualBox (guest additions,
software-rendered Ghostty, clock notes above) goes inside the `if [ "$virt" = oracle ]`
block of `scripts/system.sh` and is documented in this section. It must never run on
real hardware.
