#!/usr/bin/env bash
# Fedora + niri setup. Run from your normal user account (not with sudo):
#   ./setup.sh               auto: gaming tools only on real hardware
#   ./setup.sh --gaming      force gaming tools
#   ./setup.sh --no-gaming   skip gaming tools
#   --cursors=options|fun|all   also install extra cursor themes (scripts/cursors.sh);
#                               the default cursor is always installed; --cursors=none
#                               clears a saved cursor choice
#   --notifications=swaync|mako notification daemon; asked when run in a terminal,
#                               else the installed one is kept. The other one is removed.
#   --boot-menu=hidden|show     GRUB menu: hidden (boots after 1 s, Esc shows it) or shown
#                               every boot (5 s); asked only when another OS is installed
#   --boot-remember=yes|no      boot the last chosen entry (e.g. Windows) next time;
#                               asked together with --boot-menu
#   --godot[=VERSION] | --no-godot  Godot editor, official build in ~/.local (default:
#                               latest stable); asked when run in a terminal, off when unattended
#   --godot-templates           also Godot's export templates (~1 GB; asked with --godot)
# The gaming, notification, cursor and boot choices (flags and answers) are saved to
# ~/.config/umbra/machine.conf and re-used on later runs, attended or not, without
# asking again; Godot is not saved and is asked on each run in a terminal. A flag
# overrides and updates the saved value; edit or delete the file to change one by hand.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
grub_file=/etc/default/grub

# Allowed values of each saved choice, for the flags and for machine.conf. The
# gaming flags are --gaming/--no-gaming; --cursors=none clears the cursor choice.
declare -A allowed=(
    [notifications]='swaync mako'
    [boot_menu]='hidden show'
    [boot_remember]='yes no'
    [gaming]='yes no'
    [cursors]='options fun all'
)
# valid KEY VALUE: KEY is a saved choice and VALUE one of its allowed values.
valid() {
    local v vals
    [[ $1 =~ ^[a-z_]+$ ]] && [ -n "${allowed[$1]+set}" ] || return 1
    read -ra vals <<<"${allowed[$1]}"
    for v in "${vals[@]}"; do [ "$v" = "$2" ] && return 0; done
    return 1
}
# or_list A B C: "A, B or C"
or_list() {
    local out=$1; shift
    while [ $# -gt 1 ]; do out+=", $1"; shift; done
    [ $# -eq 0 ] || out+=" or $1"
    echo "$out"
}

flag_notifications='' flag_boot_menu='' flag_boot_remember='' flag_gaming='' flag_cursors=''
rest=()
for arg in "$@"; do
    case "$arg" in
        --gaming) flag_gaming=yes ;;
        --no-gaming) flag_gaming=no ;;
        --notifications=*|--boot-menu=*|--boot-remember=*|--cursors=*)
            name=${arg%%=*} value=${arg#*=}
            key=${name#--} key=${key//-/_}
            if valid "$key" "$value" || [ "$arg" = --cursors=none ]; then
                printf -v "flag_$key" '%s' "$value"
            else
                read -ra vals <<<"${allowed[$key]}"
                [ "$key" != cursors ] || vals+=(none)
                echo "$name must be $(or_list "${vals[@]}")" >&2; exit 1
            fi ;;
        *) rest+=("$arg") ;;
    esac
done

# Choices saved by earlier runs: key=value lines, read as data (never sourced).
conf=${XDG_CONFIG_HOME:-$HOME/.config}/umbra/machine.conf
saved_notifications='' saved_boot_menu='' saved_boot_remember='' saved_gaming='' saved_cursors=''
load_saved() {
    local key value n=0
    [ -f "$conf" ] || return 0
    while IFS='=' read -r key value || [ -n "$key" ]; do
        n=$((n + 1))
        case "$key" in '#'*) continue ;; esac
        [ -z "$key$value" ] && continue
        if valid "$key" "$value"; then
            printf -v "saved_$key" '%s' "$value"
        else
            echo "warning: $conf line $n ignored: $key${value:+=$value}" >&2
        fi
    done < "$conf"
}
load_saved

# The machine's current state, used when nothing is chosen (a missing grub file
# reads as hidden/no).
current_notifications() {
    if rpm -q mako >/dev/null 2>&1 && ! rpm -q SwayNotificationCenter >/dev/null 2>&1; then
        echo mako
    else
        echo swaync
    fi
}
current_boot_menu() {
    if grep -qx GRUB_TIMEOUT_STYLE=menu "$grub_file" 2>/dev/null; then echo show; else echo hidden; fi
}
current_boot_remember() {
    if grep -qx GRUB_SAVEDEFAULT=true "$grub_file" 2>/dev/null; then echo yes; else echo no; fi
}

# Write the chosen values (chosen_<key>: flag, prompt answer or already saved;
# empty means not chosen) when one differs from the saved value. Comparing values,
# not text, leaves a hand-edited file (comments, order) untouched when nothing
# changed. Atomic: temp file + mv.
save_choices() {
    local content tmp
    [ "$chosen_notifications|$chosen_boot_menu|$chosen_boot_remember|$chosen_gaming|$chosen_cursors" = \
      "$saved_notifications|$saved_boot_menu|$saved_boot_remember|$saved_gaming|$saved_cursors" ] && return 0
    content=$(
        echo "# Choices made with setup.sh; edit, delete a line, or pass the flag again."
        [ -z "$chosen_notifications" ] || echo "notifications=$chosen_notifications"
        [ -z "$chosen_boot_menu" ] || echo "boot_menu=$chosen_boot_menu"
        [ -z "$chosen_boot_remember" ] || echo "boot_remember=$chosen_boot_remember"
        [ -z "$chosen_gaming" ] || echo "gaming=$chosen_gaming"
        [ -z "$chosen_cursors" ] || echo "cursors=$chosen_cursors"
    )
    mkdir -p "$(dirname "$conf")"
    tmp=$(mktemp "$conf.XXXXXX")
    printf '%s\n' "$content" > "$tmp"
    chmod 644 "$tmp"
    mv "$tmp" "$conf"
}

# Each choice: flag, then saved, then the prompt (TTY only), then the current
# state, then today's default. chosen_<key> holds what gets saved.
notif=${flag_notifications:-$saved_notifications}
chosen_notifications=$notif
if [ -z "$notif" ] && [ -t 0 ]; then
    cur=$(current_notifications)
    mark_swaync='' mark_mako=''
    [ "$cur" = mako ] && mark_mako=' (current)' || mark_swaync=' (current)'
    echo "Notification daemon:"
    echo "  1) swaync  pauses on hover, notification center with history$mark_swaync"
    echo "  2) mako    minimal and lighter; Super+Ctrl+N brings back the last one$mark_mako"
    read -rp "Choose [1/2]: " ans
    case $ans in 1) notif=swaync ;; 2) notif=mako ;; *) notif=$cur ;; esac
    chosen_notifications=$notif
fi
[ -n "$notif" ] || notif=$(current_notifications)

# Godot answers are added to the forwarded arguments; Godot flags stay in rest.
godot_args=()
case " $* " in
    *" --godot "*|*" --godot="*|*" --no-godot "*) ;;
    *)
        if [ -t 0 ]; then
            read -rp "Install the Godot game engine (official build, latest stable)? [y/N]: " ans
            case $ans in
                [yYsS]*)
                    godot_args+=(--godot)
                    case " $* " in *" --godot-templates "*) ;; *)
                        read -rp "  Also its export templates, to export for Windows/Linux (~1 GB)? [y/N]: " ans
                        case $ans in [yYsS]*) godot_args+=(--godot-templates) ;; esac
                    esac ;;
            esac
        fi ;;
esac

# Another OS next to Fedora (UEFI entry outside \EFI\fedora, or os-prober finds one)?
other_os() {
    efibootmgr -v 2>/dev/null | grep -oiE '\\EFI\\[^\\]+\\' | grep -viqE '\\EFI\\(fedora|BOOT)\\' && return
    command -v os-prober >/dev/null && [ -n "$(sudo os-prober 2>/dev/null)" ]
}
boot_menu=${flag_boot_menu:-$saved_boot_menu}
boot_remember=${flag_boot_remember:-$saved_boot_remember}
chosen_boot_menu=$boot_menu
chosen_boot_remember=$boot_remember
if [ -z "$boot_menu" ] && [ -t 0 ] && other_os; then
    cur=$(current_boot_menu)
    mark_hidden='' mark_show=''
    [ "$cur" = show ] && mark_show=' (current)' || mark_hidden=' (current)'
    echo "Another operating system was found. GRUB boot menu:"
    echo "  1) hidden  boots Fedora after 1 s; press Esc right after power-on for the menu$mark_hidden"
    echo "  2) show    the menu appears every boot, 5 s to choose$mark_show"
    read -rp "Choose [1/2]: " ans
    case $ans in 1) boot_menu=hidden ;; 2) boot_menu=show ;; *) boot_menu=$cur ;; esac
    chosen_boot_menu=$boot_menu
    if [ -z "$boot_remember" ]; then
        cur=$(current_boot_remember)
        echo "Remember the last choice? (if you booted Windows, it boots by default next time)"
        [ "$cur" = yes ] && hint='[Y/n] (current: yes)' || hint='[y/N] (current: no)'
        read -rp "  $hint: " ans
        case $ans in [yYsS]*) boot_remember=yes ;; [nN]*) boot_remember=no ;; *) boot_remember=$cur ;; esac
        chosen_boot_remember=$boot_remember
    fi
fi
[ -n "$boot_menu" ] || boot_menu=$(current_boot_menu)
[ -n "$boot_remember" ] || boot_remember=$(current_boot_remember)

# No current state for these: unset leaves system.sh's hardware auto-detect
# (gaming) and no extra cursors. --cursors=none clears a saved choice.
chosen_gaming=${flag_gaming:-$saved_gaming}
case $flag_cursors in
    none) chosen_cursors='' ;;
    '') chosen_cursors=$saved_cursors ;;
    *) chosen_cursors=$flag_cursors ;;
esac

# Saved before installing, so a failure later keeps what was chosen.
save_choices

args=("${rest[@]}" "${godot_args[@]}" "--notifications=$notif" "--boot-menu=$boot_menu" "--boot-remember=$boot_remember")
case $chosen_gaming in
    yes) args+=(--gaming) ;;
    no) args+=(--no-gaming) ;;
esac
[ -z "$chosen_cursors" ] || args+=("--cursors=$chosen_cursors")

# user.sh writes what it ran and what failed into $status (see note() there); the
# install summary at the end is rendered from it.
status=$(mktemp); trap 'rm -f "$status"' EXIT
sys_rc=0 user_rc=0
sudo bash "$here/scripts/system.sh" "${args[@]}" || sys_rc=$?
if [ "$sys_rc" -eq 0 ]; then
    SETUP_STATUS="$status" bash "$here/scripts/user.sh" "${args[@]}" || user_rc=$?
fi

printf '\n\033[1;36m==> %s\033[0m\n' "Install summary"
finished=
grep -q '^finished'$'\t' "$status" && finished=1
if [ "$sys_rc" -ne 0 ]; then
    echo "system.sh: failed (exit $sys_rc)"
    echo "user.sh: not run"
else
    echo "system.sh: completed"
    echo "user.sh:"
    # one line per step user.sh started, FAILED under the step it belongs to; the
    # lines after "finished" are user.sh's own failure summary, not steps
    awk -F'\t' '$1 == "finished" { exit }
                $1 == "step"     { printf "  ran     %s\n", $2 }
                $1 == "failed"   { printf "  FAILED  %s\n", $2 }' "$status"
    if [ -z "$finished" ] && [ "$user_rc" -ne 0 ]; then
        echo "user.sh stopped during the last step above (exit $user_rc); the steps after it did not run"
    fi
fi

echo
if [ "$sys_rc" -eq 0 ] && [ "$user_rc" -eq 0 ]; then
    echo "All done. Reboot (or log out and back in) to start the themed niri session."
elif [ "$sys_rc" -eq 0 ] && [ -n "$finished" ]; then
    echo "Not complete: fix the cause and re-run the command user.sh printed above."
else
    echo "Not complete: fix the cause and re-run ./setup.sh."
fi
exit $(( sys_rc ? sys_rc : user_rc ))
