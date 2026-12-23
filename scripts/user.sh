#!/usr/bin/env bash
# User part of the setup: dotfiles, fonts, cursor, wallpaper, theme settings,
# dev runtimes, editor and mpv extras. Run as your normal user. Safe to re-run;
# any existing config that differs is kept as <file>.bak-<timestamp>.
#   --cursors=options|fun|all   also install extra cursor themes (scripts/cursors.sh)
#   --notifications=swaync|mako which notification service to enable (default swaync)
#   --godot[=VERSION]           Godot editor, official build (default: latest stable;
#                               VERSION like 4.7.2 or 4.7.2-stable)
#   --godot-templates           also its export templates (Windows, Linux, ...; ~1 GB)
#   --discord-phoenix           build and install Discord Phoenix + its daily update check
set -euo pipefail

[ "$(id -u)" -ne 0 ] || { echo "run as your normal user, not root" >&2; exit 1; }
here=$(cd "$(dirname "$0")/.." && pwd)
stamp=$(date +%Y%m%d-%H%M%S)
export PATH="$HOME/.local/bin:$PATH"
cursors=
notif=swaync
godot=
godot_templates=no
discord_phoenix=
args=("$@")   # kept for the re-run command in report_failed
for arg in "$@"; do
    case "$arg" in
        --cursors=*) cursors=${arg#--cursors=} ;;
        --notifications=*) notif=${arg#--notifications=} ;;
        --godot) godot=latest ;;
        --godot=*) godot=${arg#--godot=}; godot=${godot%-stable} ;;
        --no-godot) godot= ;;
        --godot-templates) godot_templates=yes ;;
        --discord-phoenix) discord_phoenix=1 ;;
        --no-discord-phoenix) discord_phoenix= ;;
    esac
done
case "$godot" in
    ''|latest|[0-9]*.[0-9]*) ;;
    *) echo "--godot must be a version like 4.7.2" >&2; exit 1 ;;
esac

# setup.sh passes a status file in SETUP_STATUS and renders it as its install summary:
# one "<kind>\t<text>" line per step, failed optional step, and the finish.
note() { [ -z "${SETUP_STATUS:-}" ] || printf '%s\t%s\n' "$1" "$2" >> "$SETUP_STATUS"; }
step() { note step "$*"; printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }

install_file() { # src dst [mode]
    local src=$1 dst=$2 mode=${3:-644}
    mkdir -p "$(dirname "$dst")"
    if [ -e "$dst" ] && ! cmp -s "$src" "$dst"; then
        mv "$dst" "$dst.bak-$stamp"
        echo "  backed up $dst"
    fi
    install -m "$mode" "$src" "$dst"
}

prepare_gitconfig() { # ~/.gitconfig takes --global writes; rescue what landed in the managed file
    local xdg=$HOME/.config/git/config new=$HOME/.gitconfig.new keys=$HOME/.gitconfig.keys
    local entry key value rc=0
    [ -e "$HOME/.gitconfig" ] && return 0
    # Build under a temporary name: ~/.gitconfig appears only once the copy is
    # complete, so a run that stops partway migrates again next time.
    rm -f "$new" "$keys"
    : > "$new"
    if [ -f "$xdg" ]; then
        # --get-regexp exits 1 when nothing matches; any other exit is an error.
        git config --file "$xdg" -z --get-regexp '^(user|credential)\.' > "$keys" || rc=$?
        if [ "$rc" -gt 1 ]; then
            echo "  reading $xdg failed (git config exit $rc)" >&2
            rm -f "$new" "$keys"
            return "$rc"
        fi
        # -z prints each entry as key\nvalue\0; a valueless key (bare `useHttpPath`,
        # implicit true) has no \n, so it is copied as true, while `helper =` stays empty.
        while IFS= read -r -d '' entry; do
            key=${entry%%$'\n'*}; value=${entry#*$'\n'}
            [ "$value" = "$entry" ] && value=true
            git config --file "$new" --add "$key" "$value"
        done < "$keys"
        rm -f "$keys"
    fi
    mv "$new" "$HOME/.gitconfig"
}

fetch() { curl -fsSL --retry 3 "$@"; }

# Optional (network) steps run through try: a failure is recorded and the script goes
# on; report_failed lists them at the end. errexit is ignored inside if/||/&&, so the
# step runs in a plain subshell with errexit back on and stops at its first failure.
# Inside a step, a command that can fail never sits left of && or ||, and a temp path
# is removed by an EXIT trap of the step's subshell; that path is a plain variable,
# not local, since the trap runs after the function returned.
failed=()
try() { # name cmd...: run an optional step; a failure is recorded, not fatal
    local name=$1 rc; shift
    set +e
    ( set -e; "$@" )
    rc=$?
    set -e
    [ "$rc" -eq 0 ] || { failed+=("$name"); note failed "$name"; echo "  $name failed: continuing"; }
}
report_failed() { # print failed steps and the re-run command; exit 1 if any
    [ "${#failed[@]}" -eq 0 ] && return 0
    step "Some steps failed"
    printf '  - %s\n' "${failed[@]}"
    printf 'Fix the cause (network, niri config) and re-run:\n  %q' "$here/scripts/user.sh"
    [ "${#args[@]}" -eq 0 ] || printf ' %q' "${args[@]}"
    printf '\n'
    exit 1
}

prepare_gitconfig
step "Config files -> ~/.config"
render=$(mktemp); trap 'rm -f "$render"' EXIT
(cd "$here/dotfiles/config" && find . -type f) | while read -r f; do
    src=$here/dotfiles/config/$f
    mode=644; [ -x "$src" ] && mode=755   # waybar scripts stay executable
    # Some configs (gtklock) need absolute paths: @HOME@ becomes your home dir.
    if grep -q '@HOME@' "$src"; then
        sed "s|@HOME@|$HOME|g" "$src" > "$render"
        src=$render
    fi
    install_file "$src" "$HOME/.config/${f#./}" "$mode"
done
for f in "$here"/dotfiles/local-bin/*; do
    install_file "$f" "$HOME/.local/bin/$(basename "$f")" 755
done
# ~/.local/share bits (Nemo right-click actions)
(cd "$here/dotfiles/local-share" && find . -type f) | while read -r f; do
    src=$here/dotfiles/local-share/$f
    if grep -q '@HOME@' "$src"; then
        sed "s|@HOME@|$HOME|g" "$src" > "$render"
        src=$render
    fi
    install_file "$src" "$HOME/.local/share/${f#./}"
done
mkdir -p ~/Pictures/Screenshots ~/Pictures/Wallpapers

# Session services and the gsettings calls below need the user bus, also when
# DBUS_SESSION_BUS_ADDRESS is unset.
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ] && [ -S "/run/user/$(id -u)/bus" ]; then
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"
    export DBUS_SESSION_BUS_ADDRESS
fi

step "Session services (systemd --user)"
# waybar, the notification daemon (swaync or mako), swayidle and cliphist start with
# the session and restart if they crash (units: Fedora's for waybar/swaync/mako, ours
# in dotfiles/config/systemd/user). When swayidle or cliphist gives up restarting, a
# critical notification appears (OnFailure=notify-failed@, pulled in, not enabled); the
# notification daemon's own give-up only reaches the journal.
# Both notification configs are installed; only the chosen daemon is (system.sh
# removes the other).
systemctl --user daemon-reload 2>/dev/null &&
    systemctl --user enable waybar.service "$notif.service" swayidle.service cliphist.service ||
    echo "  no user session bus: run 'systemctl --user enable waybar $notif swayidle cliphist' after login"

step "Check niri config"
try "niri validate" niri validate

step "Font: JetBrainsMono Nerd Font"
# Extracted into a temp dir and moved into place only when complete, so a failed
# download leaves no font directory behind and the re-run fetches it again. The temp
# dir sits next to the target, so the final mv is a rename, never a partial copy.
install_font() {
    local font_dir=~/.local/share/fonts/JetBrainsMonoNerd
    [ ! -d "$font_dir" ] || return 0
    mkdir -p "$(dirname "$font_dir")"
    tmp=$(mktemp -d "$(dirname "$font_dir")/.font.XXXXXX"); trap 'rm -rf "$tmp"' EXIT
    mkdir "$tmp/font"
    fetch https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz |
        tar -xJ -C "$tmp/font" --wildcards '*.ttf'
    mv "$tmp/font" "$font_dir"
}
try "font" install_font
fc-cache -f >/dev/null

step "Cursor: Layan-White-Umbra"
# The theme itself is installed system-wide by system.sh (/usr/share/icons); here it is
# only selected for this user (niri, GTK and XCURSOR_THEME name it as well).
mkdir -p ~/.icons/default
printf '[Icon Theme]\nInherits=Layan-White-Umbra\n' > ~/.icons/default/index.theme

if [ -n "$cursors" ]; then
    step "Extra cursors: $cursors"
    try "extra cursors" bash "$here/scripts/cursors.sh" "$cursors"
fi

step "Wallpaper: Umbra + awww + Waypaper"
# default: Umbra; second option: Fedora's own night wallpaper, converted below
default_wallpaper=umbra-construction-v2.png
install_file "$here/wallpapers/$default_wallpaper" ~/Pictures/Wallpapers/"$default_wallpaper"
fedora=$(rpm -E %fedora)
src=$(ls /usr/share/backgrounds/f"$fedora"/default/*night*.jxl 2>/dev/null | head -1 || true)
if [ -n "$src" ] && [ ! -f ~/Pictures/Wallpapers/fedora-"$fedora"-night.png ]; then
    djxl "$src" ~/Pictures/Wallpapers/fedora-"$fedora"-night.png >/dev/null || true
fi
# ".current" is what the lock screen shows; Waypaper re-points it on every change.
[ -e ~/Pictures/Wallpapers/.current ] || ln -s ~/Pictures/Wallpapers/"$default_wallpaper" ~/Pictures/Wallpapers/.current
# Waypaper keeps the chosen wallpaper in its state file (use_xdg_state); seed it once,
# never overwrite: without it Waypaper falls back to ~/Pictures as the picker folder.
waypaper_state="${XDG_STATE_HOME:-$HOME/.local/state}/waypaper/state.ini"
if [ ! -e "$waypaper_state" ]; then
    mkdir -p "$(dirname "$waypaper_state")"
    # shellcheck disable=SC2088  # literal "~", as Waypaper itself writes it
    printf '[State]\nbackend = awww\nfolder = ~/Pictures/Wallpapers\nmonitors = All\nwallpaper = ~/Pictures/Wallpapers/%s\n' "$default_wallpaper" > "$waypaper_state"
fi
# awww (successor of swww) draws the wallpaper; not packaged, so build it.
install_awww() {
    ! command -v awww-daemon >/dev/null || return 0
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    git clone -q --depth 1 https://codeberg.org/LGFae/awww.git "$tmp/awww"
    cd "$tmp/awww"   # the step's own subshell
    cargo build --release --locked -q
    install -m 755 "$tmp/awww/target/release/awww" "$tmp/awww/target/release/awww-daemon" ~/.local/bin/
}
try "awww" install_awww
# Waypaper: wallpaper picker GUI (Super+Shift+W), in its own venv.
install_waypaper() {
    if [ ! -x ~/.local/share/waypaper-venv/bin/waypaper ]; then
        python3 -m venv --system-site-packages ~/.local/share/waypaper-venv
        ~/.local/share/waypaper-venv/bin/pip install -q waypaper
    fi
    ln -sf ~/.local/share/waypaper-venv/bin/waypaper ~/.local/bin/waypaper
}
try "waypaper" install_waypaper

step "Icons: Papirus-Dark with violet folders"
# A user icon theme on top of Papirus-Dark that only recolours the folders.
bash "$here/scripts/papirus-umbra.sh" violet

step "GTK / GNOME app theme (dark, Papirus violet folders, Layan-White-Umbra cursor, Inter)"
gs() { gsettings set org.gnome.desktop.interface "$@"; }
gs color-scheme prefer-dark
gs gtk-theme adw-gtk3-dark
gs icon-theme Papirus-Dark-Umbra
gs cursor-theme Layan-White-Umbra
gs cursor-size 24
gs font-name 'Inter 11'
gs document-font-name 'Inter 11'
gs monospace-font-name 'JetBrainsMono Nerd Font 11'
gsettings set org.gnome.desktop.wm.preferences button-layout ':'

step "Flatpak apps: same theme (gtk.css, fontconfig, adw-gtk3 runtime)"
# Already forwarded by flatpak itself: icons and cursors (/run/host/{user-,}share/icons, so
# Papirus-Dark-Umbra and Layan-White-Umbra just work), host fonts, XCURSOR_*, and the
# gsettings theme/colour scheme via the settings portal. Missing: the Umbra gtk.css and the
# fontconfig aliases, so those two dirs are shared read-only.
# GTK_THEME is deliberately NOT set: it forces the theme on libadwaita (GTK4) apps too and
# breaks them; GTK3 apps get adw-gtk3-dark from the runtime extension (system.sh) instead.
if command -v flatpak >/dev/null; then
    flatpak override --user --filesystem=xdg-config/gtk-3.0:ro --filesystem=xdg-config/gtk-4.0:ro \
        --filesystem=xdg-config/fontconfig:ro
    # Electron/Qt flatpaks ignore gtk.css; keep the cursor explicit for apps that skip the portal.
    flatpak override --user --env=XCURSOR_THEME=Layan-White-Umbra --env=XCURSOR_SIZE=24
    # the adw-gtk3-dark runtime itself is installed system-wide by system.sh
    flatpak info org.gtk.Gtk3theme.adw-gtk3-dark >/dev/null 2>&1 ||
        echo "  adw-gtk3 flatpak theme missing: re-run system.sh"
else
    echo "  flatpak not installed: skipped"
fi

step "mise: tools from ~/.config/mise/config.toml (Node, Python, Go, Rust, starship, lazygit...)"
install_mise() {
    if ! command -v mise >/dev/null; then
        fetch https://mise.run | sh
    fi
    mise install -y
}
try "mise" install_mise

step "btop: Umbra theme, 1 s updates"
# btop rewrites btop.conf on exit, so only these lines are ours. update_ms: btop's
# window is always open on the "sistema" workspace, and faster refreshes cost CPU there.
btop_set() {   # key, value (as written in btop.conf)
    if grep -q "^$1 = " ~/.config/btop/btop.conf; then
        sed -i "s/^$1 = .*/$1 = $2/" ~/.config/btop/btop.conf
    else
        echo "$1 = $2" >> ~/.config/btop/btop.conf
    fi
}
touch ~/.config/btop/btop.conf
btop_set color_theme '"umbra"'
btop_set update_ms 1000

step "Firefox: userChrome.css, userContent.css, user.js"
# Goes into the default-release profile, which exists only after Firefox's first start.
# The Umbra theme comes from AMO through the system policy (scripts/system.sh).
ff_profile=
for ff_dir in ~/.config/mozilla/firefox ~/.mozilla/firefox; do
    [ -f "$ff_dir/profiles.ini" ] || continue
    rel=$(sed -n '/^\[Install/,/^$/s/^Default=//p' "$ff_dir/profiles.ini" | head -1)
    [ -n "$rel" ] || rel=$(sed -n 's/^Path=\(.*default-release\)$/\1/p' "$ff_dir/profiles.ini" | head -1)
    [ -n "$rel" ] && [ -d "$ff_dir/$rel" ] && { ff_profile=$ff_dir/$rel; break; }
done
if [ -n "$ff_profile" ]; then
    install_file "$here/dotfiles/firefox/user.js" "$ff_profile/user.js"
    install_file "$here/dotfiles/firefox/chrome/userChrome.css" "$ff_profile/chrome/userChrome.css"
    install_file "$here/dotfiles/firefox/chrome/userContent.css" "$ff_profile/chrome/userContent.css"
else
    echo "  no Firefox profile yet: open Firefox once, close it, and re-run scripts/user.sh"
fi

step "bat + delta: Umbra syntax theme"
# git settings, delta and aliases live in ~/.config/git/config (installed above);
# bat and delta only see themes/Umbra.tmTheme after the cache is rebuilt.
command -v bat >/dev/null && bat cache --build >/dev/null

step "tealdeer: tldr page cache"
# ~/.config/tealdeer/config.toml (installed above) has auto_update on, so a failed
# download here is retried by the next tldr call.
try "tldr cache" tldr --update

step "fish: fisher + plugins (dotfiles/config/fish/fish_plugins: done)"
# fisher is not packaged, so it is fetched once; "fisher update" then installs everything
# listed in fish_plugins (fisher itself too) and updates the rest.
install_fisher() {
    command -v fish >/dev/null || return 0
    tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
    if ! fish -c 'type -q fisher'; then
        fetch -o "$tmp" https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish
    fi
    fish -c "type -q fisher || source '$tmp'; fisher update"
}
try "fisher" install_fisher

step "mpv: uosc interface + thumbnails"
# thumbfast goes to a temp file first: curl keeps a partial file when a transfer
# drops, and the re-run would take it for installed. The temp file sits next to the
# target (a dotfile, only there while the step runs), so the final mv is a rename.
install_mpv_scripts() {
    tmp=$(mktemp -d); tf=; trap 'rm -rf "$tmp" "$tf"' EXIT
    if [ ! -f ~/.config/mpv/scripts/uosc/main.lua ]; then
        fetch -o "$tmp/uosc.zip" https://github.com/tomasklaen/uosc/releases/latest/download/uosc.zip
        unzip -oq "$tmp/uosc.zip" -d ~/.config/mpv
    fi
    if [ ! -f ~/.config/mpv/scripts/thumbfast.lua ]; then
        mkdir -p ~/.config/mpv/scripts
        tf=$(mktemp ~/.config/mpv/scripts/.thumbfast.XXXXXX)
        fetch -o "$tf" https://raw.githubusercontent.com/po5/thumbfast/master/thumbfast.lua
        chmod 644 "$tf"   # mktemp makes it 600; curl -o used to give 644
        mv "$tf" ~/.config/mpv/scripts/thumbfast.lua
    fi
}
try "mpv uosc + thumbfast" install_mpv_scripts

step "Nemo as the default file manager"
# the inode/directory association is in mimeapps.list (installed above)
# apps that ask D-Bus to "show this file in a folder" get Nemo too
mkdir -p ~/.local/share/dbus-1/services
printf '[D-BUS Service]\nName=org.freedesktop.FileManager1\nExec=/usr/bin/nemo --no-default-window\n' \
    > ~/.local/share/dbus-1/services/org.freedesktop.FileManager1.service
gsettings set org.cinnamon.desktop.default-applications.terminal exec ghostty 2>/dev/null || true
gsettings set org.cinnamon.desktop.default-applications.terminal exec-arg -e 2>/dev/null || true    # Nemo: "Open in Terminal", Terminal=true apps

step "GNOME Text Editor: Umbra colours, JetBrains Mono"
gsettings set org.gnome.TextEditor style-scheme umbra 2>/dev/null || true
gsettings set org.gnome.TextEditor use-system-font false 2>/dev/null || true
gsettings set org.gnome.TextEditor custom-font 'JetBrains Mono 11' 2>/dev/null || true

step "Launcher: hide helper apps from fuzzel"
mkdir -p ~/.local/share/applications
for app in htop kbd-layout-viewer5 gkbd-keyboard-display org.fcitx.Fcitx5 \
           fcitx5-wayland-launcher org.fcitx.fcitx5-qt6-gui-wrapper; do
    [ -f "/usr/share/applications/$app.desktop" ] || continue
    printf '[Desktop Entry]\nType=Application\nName=%s\nNoDisplay=true\n' "$app" \
        > ~/.local/share/applications/$app.desktop
done
fc-cache -f >/dev/null   # fontconfig aliases (sans = Inter, mono = JetBrainsMono)

# The official build, not Flathub's: it reports "<version>.stable.official", which
# projects can pin, and it reaches external editors and SDKs without a sandbox.
# Each version lives in ~/.local/opt/godot/<version>; ~/.local/bin/godot points at the
# one installed last. Re-run with another --godot=VERSION to switch.
install_godot() {
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    if [ "$godot" = latest ]; then
        godot=$(fetch https://api.github.com/repos/godotengine/godot/releases/latest |
            sed -n 's/.*"tag_name": *"\([^"]*\)-stable".*/\1/p')
        [ -n "$godot" ] || { echo "  could not read the latest Godot version"; return 1; }
    fi
    gd_url=https://github.com/godotengine/godot/releases/download/$godot-stable
    gd_dir=~/.local/opt/godot/$godot
    if [ ! -x "$gd_dir/godot" ]; then
        fetch -o "$tmp/godot.zip" "$gd_url/Godot_v$godot-stable_linux.x86_64.zip"
        unzip -oq "$tmp/godot.zip" -d "$tmp"
        mkdir -p "$gd_dir"
        install -m 755 "$tmp/Godot_v$godot-stable_linux.x86_64" "$gd_dir/godot"
        gd_raw=https://raw.githubusercontent.com/godotengine/godot/$godot-stable
        fetch -o "$gd_dir/icon.png" "$gd_raw/main/app_icon.png" || echo "  no icon fetched"
        # MIME type for project.godot, so file managers open it with Godot
        if fetch -o "$tmp/godot-mime.xml" "$gd_raw/misc/dist/linux/org.godotengine.Godot.xml"; then
            install -Dm644 "$tmp/godot-mime.xml" ~/.local/share/mime/packages/org.godotengine.Godot.xml
            update-mime-database ~/.local/share/mime 2>/dev/null || true
        fi
    fi
    ln -sf "$gd_dir/godot" ~/.local/bin/godot
    mkdir -p ~/.local/share/applications
    cat > ~/.local/share/applications/godot.desktop <<EOF
[Desktop Entry]
Type=Application
Name=Godot $godot
GenericName=Game engine
Comment=Godot Engine editor (official build)
Exec=$HOME/.local/bin/godot %f
Icon=$gd_dir/icon.png
Categories=Development;IDE;
MimeType=application/x-godot-project;
StartupWMClass=Godot
EOF
    # Templates go where the editor looks for them:
    # ~/.local/share/godot/export_templates/<version>.stable
    tpl_dir=~/.local/share/godot/export_templates/$godot.stable
    if [ "$godot_templates" = yes ] && [ ! -f "$tpl_dir/version.txt" ]; then
        echo "  downloading the export templates (~1 GB; also Editor > Manage Export Templates)"
        fetch -o "$tmp/templates.tpz" "$gd_url/Godot_v$godot-stable_export_templates.tpz"
        unzip -oq "$tmp/templates.tpz" -d "$tmp"
        mkdir -p "$tpl_dir"
        cp -a "$tmp"/templates/. "$tpl_dir"/
    fi
    godot --headless --version 2>/dev/null | tail -n 1 | sed 's/^/  /'
}
if [ -n "$godot" ]; then
    step "Godot (official build) + export templates: $godot_templates"
    try "godot" install_godot
fi

if [ -n "$discord_phoenix" ]; then
    step "Discord Phoenix (patched build in ~/.local/opt, daily update check)"
    # Vendicated/DiscordPhoenixPatcher, cloned to ~/src and run with mise's Node (24+). The
    # first build uses the patcher commit pinned in discord-phoenix-update (REVIEWED_COMMIT);
    # after that a daily timer checks for updates and rates each one SAFE/UNKNOWN/UNSAFE
    # in a notification. A failed build is recorded and the setup goes on; retry with
    # discord-phoenix-update install.
    dp=$here/dotfiles/discord-phoenix
    install_file "$dp/discord-phoenix-update" ~/.local/bin/discord-phoenix-update 755
    install_file "$dp/discord-phoenix-update.service" ~/.config/systemd/user/discord-phoenix-update.service
    install_file "$dp/discord-phoenix-update.timer" ~/.config/systemd/user/discord-phoenix-update.timer
    sed "s|@HOME@|$HOME|g" "$dp/discord-phoenix.desktop" > "$render"
    install_file "$render" ~/.local/share/applications/discord-phoenix.desktop
    try "discord phoenix" discord-phoenix-update install
    systemctl --user daemon-reload 2>/dev/null &&
        systemctl --user enable discord-phoenix-update.timer ||
        echo "  no user session bus: run 'systemctl --user enable --now discord-phoenix-update.timer' after login"
fi

step "herdr (terminal workspace manager for coding agents)"
install_herdr() {
    if ! command -v herdr >/dev/null; then
        fetch -o ~/.local/bin/herdr "https://github.com/herdrdev/herdr/releases/latest/download/herdr-linux-$(uname -m)"
        chmod 755 ~/.local/bin/herdr
    fi
}
try "herdr" install_herdr

# The "sistema" workspace can use the 3D spinning logo (--logo-type spin), new in fastfetch
# 2.69. Until Fedora ships that, use upstream's build in ~/.local (ahead of /usr/bin in PATH);
# once Fedora's is new enough, drop the local copy and use the official package again.
FASTFETCH_MIN=2.69
step "fastfetch >= $FASTFETCH_MIN"
install_fastfetch() {
    sys_ff=$(rpm -q --qf '%{VERSION}' fastfetch 2>/dev/null || echo 0)
    if [ "$(printf '%s\n' "$FASTFETCH_MIN" "$sys_ff" | sort -V | head -1)" = "$FASTFETCH_MIN" ]; then
        if [ -d ~/.local/opt/fastfetch ]; then
            echo "  Fedora's fastfetch $sys_ff is new enough: removing the upstream copy"
            rm -rf ~/.local/opt/fastfetch ~/.local/bin/fastfetch
        fi
    elif ! ~/.local/bin/fastfetch --version 2>/dev/null | grep -q .; then
        echo "  Fedora has $sys_ff: installing upstream's latest release in ~/.local/opt/fastfetch"
        tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
        fetch "https://github.com/fastfetch-cli/fastfetch/releases/latest/download/fastfetch-linux-$( [ "$(uname -m)" = aarch64 ] && echo aarch64 || echo amd64).tar.gz" |
            tar -xz -C "$tmp"
        rm -rf ~/.local/opt/fastfetch
        mkdir -p ~/.local/opt
        mv "$tmp"/fastfetch-linux-*/usr ~/.local/opt/fastfetch
        ln -sf ~/.local/opt/fastfetch/bin/fastfetch ~/.local/bin/fastfetch
    fi
}
try "fastfetch" install_fastfetch

step "satty (screenshot annotation, Shift+Print)"
# Not packaged by Fedora: upstream's release binary in ~/.local/bin. Re-run with
# SATTY_UPDATE=1 to fetch the latest release again.
install_satty() {
    if ! command -v satty >/dev/null || [ -n "${SATTY_UPDATE:-}" ]; then
        tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
        fetch https://github.com/Satty-org/Satty/releases/latest/download/satty-x86_64-unknown-linux-gnu.tar.gz |
            tar -xz -C "$tmp"
        install -Dm755 "$tmp/satty" ~/.local/bin/satty
        install -Dm644 "$tmp/completions/satty.fish" ~/.config/fish/completions/satty.fish
    fi
}
try "satty" install_satty
mkdir -p ~/Videos/Recordings

step "Claude Code + Orca (stable checkout)"
install_claude() {
    if ! command -v claude >/dev/null; then
        fetch https://claude.ai/install.sh | bash
    fi
}
try "claude code" install_claude
# Orca lives in its own "stable" checkout; orca-lc and the Claude hooks/skills
# link into it, so updating Orca is a git pull + install.sh there.
ORCA_DIR=${ORCA_DIR:-$HOME/.local/src/orca-stable}
install_orca() {
    if [ ! -d "$ORCA_DIR/.git" ]; then
        mkdir -p "$(dirname "$ORCA_DIR")"
        git clone -q https://github.com/Umbra-Productions-Development/Orca.git "$ORCA_DIR"
    fi
    cd "$ORCA_DIR"   # the step's own subshell
    ./install.sh
}
try "orca" install_orca

step "User part done"
echo "Weather in the bar defaults to Liberdade, São Paulo. To use your city, create"
# shellcheck disable=SC2088  # the ~ is text for the reader, not a path
echo "~/.config/waybar/weather.local (see the top of ~/.config/waybar/scripts/weather.sh)."
# Order matters: setup.sh's summary reads the status file up to "finished", so
# report_failed (its "Some steps failed" step line and the exit 1) must come after.
note finished ""
report_failed
