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
#   --discord-phoenix | --no-discord-phoenix  Discord Phoenix (Discord's unreleased client,
#                               built locally with a patch that removes its access gate);
#                               asked when run in a terminal, off when unattended
# The gaming, notification, cursor and boot choices (flags and answers) are saved to
# ~/.config/umbra/machine.conf and re-used on later runs, attended or not, without
# asking again; Godot and Discord Phoenix are not saved and are asked on each run in a
# terminal. A flag overrides and updates the saved value; edit or delete the file to
# change one by hand.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
grub_file=/etc/default/grub

# The saved choices, in machine.conf order, and the allowed values of each, for the
# flags and for machine.conf. The gaming flags are --gaming/--no-gaming.
# flag[], saved[] and chosen[] are keyed by these names.
keys=(notifications boot_menu boot_remember gaming cursors)
declare -A allowed=(
    [notifications]='swaync mako'
    [boot_menu]='hidden show'
    [boot_remember]='yes no'
    [gaming]='yes no'
    [cursors]='options fun all'
)
# A flag value that clears the key's saved choice: accepted as a flag only,
# never saved or forwarded.
declare -A clears=([cursors]=none)
# clearing KEY VALUE: VALUE is KEY's clearing flag value.
clearing() { [ -n "${clears[$1]:-}" ] && [ "$2" = "${clears[$1]}" ]; }
# known KEY: KEY is a saved choice (checked as a plain word before the lookup).
known() { [[ $1 =~ ^[a-z_]+$ ]] && [ -n "${allowed[$1]+set}" ]; }
# valid KEY VALUE: KEY is a saved choice and VALUE one of its allowed values.
valid() {
    local v vals
    known "$1" || return 1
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

declare -A flag=() saved=() chosen=()
rest=()
for arg in "$@"; do
    case "$arg" in
        --gaming) flag[gaming]=yes ;;
        --no-gaming) flag[gaming]=no ;;
        --notifications=*|--boot-menu=*|--boot-remember=*|--cursors=*)
            name=${arg%%=*} value=${arg#*=}
            key=${name#--} key=${key//-/_}
            if valid "$key" "$value" || clearing "$key" "$value"; then
                flag[$key]=$value
            else
                read -ra vals <<<"${allowed[$key]} ${clears[$key]:-}"
                echo "$name must be $(or_list "${vals[@]}")" >&2; exit 1
            fi ;;
        *) rest+=("$arg") ;;
    esac
done

# split_line LINE: sets the caller's key and value to LINE's text before and after
# its first = (value keeps any later =; a line without = is all key).
# load_saved and save_choices read machine.conf lines through it.
split_line() {
    key=${1%%=*} value=
    [ "$key" = "$1" ] || value=${1#*=}
}

# read_file FILE VAR: FILE's whole content, trailing newlines included, into the
# caller's VAR; non-zero when FILE cannot be opened or read to the end (cat's
# status, which a read loop's redirection or an I/O error mid-read would not give).
read_file() {
    local -n _content=$2
    _content=$(cat -- "$1" && echo .) && _content=${_content%.}
}

# load_saved FILE: the valid key=value lines of FILE into saved[]; anything else is
# warned about and ignored. Read as data, never sourced. An existing FILE that
# cannot be read is warned about and loads nothing, and sets conf_unread so it
# is not saved over this run.
conf_unread=
load_saved() {
    local file=$1 line key value n=0 content
    [ -f "$file" ] || return 0
    if ! read_file "$file" content; then
        conf_unread=1
        echo "warning: could not read $file; saved choices ignored and not saved this run" >&2
        return 0
    fi
    while IFS= read -r line || [ -n "$line" ]; do
        n=$((n + 1))
        split_line "$line"
        case "$key" in '#'*) continue ;; esac
        [ -z "$key$value" ] && continue
        if valid "$key" "$value"; then
            saved[$key]=$value
        else
            echo "warning: $file line $n ignored: $key${value:+=$value}" >&2
        fi
    done < <(printf '%s' "$content")
}
conf=${XDG_CONFIG_HOME:-$HOME/.config}/umbra/machine.conf
load_saved "$conf"

# current KEY: the machine's state for notifications, boot_menu and boot_remember,
# used when nothing is chosen (a missing grub file reads as hidden/no).
current() {
    case $1 in
        notifications)
            if rpm -q mako >/dev/null 2>&1 && ! rpm -q SwayNotificationCenter >/dev/null 2>&1; then
                echo mako
            else
                echo swaync
            fi ;;
        boot_menu)
            if grep -qx GRUB_TIMEOUT_STYLE=menu "$grub_file" 2>/dev/null; then echo show; else echo hidden; fi ;;
        boot_remember)
            if grep -qx GRUB_SAVEDEFAULT=true "$grub_file" 2>/dev/null; then echo yes; else echo no; fi ;;
    esac
}

# emit_choice KEY: inside save_choices, print KEY=new value once per rewrite
# (nothing when KEY has no value) and mark KEY written; non-zero when the write
# fails.
emit_choice() {
    [ -n "${written[$1]:-}" ] || [ -z "${new[$1]}" ] || echo "$1=${new[$1]}" || return 1
    written[$1]=1
}

# save_choices FILE NEW OLD: write the NEW[] choices (flag, prompt answer or already
# saved; empty means not chosen) to FILE when one differs from OLD[], the values
# FILE held; when none differs FILE is left as it is. A rewrite keeps FILE's
# comments, blank lines, order and the lines load_saved ignored, as they are; a
# valid key=value line takes the key's new value, or is dropped when it has none
# (as are later lines for the same key); a known key's line with a bad value
# takes the key's new value too when it has one, so its warning stops; keys FILE
# lacks are added at the end. Atomic: temp file + mv, written to the file a
# symlinked FILE points to (so the link stays), with an existing file's mode or
# 644 for a new one. Returns non-zero, leaving FILE untouched and no temp file,
# when any step fails, reading FILE included; each step, every write to the temp
# file included, is checked here since set -e does not apply to a call under
# `if` and a { } group returns only its last command's status.
save_choices() {
    local file=$1 key value line changed='' tmp werr='' exists='' content=''
    local -n new=$2 old=$3
    local -A written=()
    for key in "${keys[@]}"; do
        [ "${new[$key]}" = "${old[$key]:-}" ] || changed=1
    done
    [ -n "$changed" ] || return 0
    mkdir -p "$(dirname "$file")" && file=$(readlink -f "$file") || return 1
    if [ -f "$file" ]; then
        exists=1
        read_file "$file" content || return 1
    fi
    tmp=$(mktemp "$file.XXXXXX") || return 1
    {
        if [ -n "$exists" ]; then
            while IFS= read -r line || [ -n "$line" ]; do
                split_line "$line"
                if valid "$key" "$value" || { known "$key" && [ -n "${new[$key]}" ]; }; then
                    emit_choice "$key" || werr=1
                else
                    printf '%s\n' "$line" || werr=1
                fi
            done < <(printf '%s' "$content")
        else
            echo "# Choices made with setup.sh; edit, delete a line, or pass the flag again." || werr=1
        fi
        for key in "${keys[@]}"; do emit_choice "$key" || werr=1; done
    } > "$tmp" && [ -z "$werr" ] &&
        if [ -f "$file" ]; then chmod --reference="$file" "$tmp"; else chmod 644 "$tmp"; fi &&
        mv "$tmp" "$file" && return 0
    rm -f "$tmp"
    return 1
}

# Each choice: flag, then saved, then the prompt (TTY only), then the current
# state, then today's default. chosen[] holds what gets saved; a clears[] flag
# value leaves the key unchosen.
for key in "${keys[@]}"; do
    chosen[$key]=${flag[$key]:-${saved[$key]:-}}
    ! clearing "$key" "${flag[$key]:-}" || chosen[$key]=
done

# pick KEY TITLE "VALUE  description"...: numbered menu on the terminal; sets
# chosen[KEY] to the VALUE answered, or to current KEY (labelled "(current)") on
# Enter or any other answer.
pick() {
    local key=$1 cur opt ans n=0
    local -a opts=("${@:3}")
    cur=$(current "$key")
    echo "$2"
    for opt in "${opts[@]}"; do
        n=$((n + 1))
        if [ "${opt%% *}" = "$cur" ]; then echo "  $n) $opt (current)"; else echo "  $n) $opt"; fi
    done
    read -rp "Choose [1/$n]: " ans
    case $ans in [1-9]) [ "$ans" -gt "$n" ] || cur=${opts[ans - 1]%% *} ;; esac
    chosen[$key]=$cur
}

if [ -z "${chosen[notifications]}" ] && [ -t 0 ]; then
    pick notifications "Notification daemon:" \
        "swaync  pauses on hover, notification center with history" \
        "mako    minimal and lighter; Super+Ctrl+N brings back the last one"
fi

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

# The Discord Phoenix answer is added to the forwarded arguments, after Godot's; its
# flags stay in rest.
discord_args=()
case " $* " in
    *" --discord-phoenix "*|*" --no-discord-phoenix "*) ;;
    *)
        if [ -t 0 ]; then
            echo "Discord Phoenix: Discord's unreleased client, downloaded from Discord and patched"
            echo "locally to remove its access gate. Modified clients break Discord's terms, so"
            echo "signing in carries some risk to your account. A daily check offers updates."
            read -rp "Install Discord Phoenix? [y/N]: " ans
            case $ans in [yYsS]*) discord_args+=(--discord-phoenix) ;; esac
        fi ;;
esac

# Another OS next to Fedora (UEFI entry outside \EFI\fedora, or os-prober finds one)?
other_os() {
    efibootmgr -v 2>/dev/null | grep -oiE '\\EFI\\[^\\]+\\' | grep -viqE '\\EFI\\(fedora|BOOT)\\' && return
    command -v os-prober >/dev/null && [ -n "$(sudo os-prober 2>/dev/null)" ]
}

# ask_remember: the yes/no boot_remember prompt; sets chosen[boot_remember], the
# current state on Enter or any other answer.
ask_remember() {
    local cur hint ans
    cur=$(current boot_remember)
    echo "Remember the last choice? (if you booted Windows, it boots by default next time)"
    if [ "$cur" = yes ]; then hint='[Y/n] (current: yes)'; else hint='[y/N] (current: no)'; fi
    read -rp "  $hint: " ans
    case $ans in [yYsS]*) cur=yes ;; [nN]*) cur=no ;; esac
    chosen[boot_remember]=$cur
}
if [ -z "${chosen[boot_menu]}" ] && [ -t 0 ] && other_os; then
    pick boot_menu "Another operating system was found. GRUB boot menu:" \
        "hidden  boots Fedora after 1 s; press Esc right after power-on for the menu" \
        "show    the menu appears every boot, 5 s to choose"
    [ -n "${chosen[boot_remember]}" ] || ask_remember
fi

# Saved before installing, so a failure later keeps what was chosen. A failed
# save does not stop the install: it is warned about here and in the summary.
# A machine.conf load_saved could not read is not saved over (warned there).
save_failed=
if [ -n "$conf_unread" ]; then
    save_failed=1
elif ! save_choices "$conf" chosen saved; then
    save_failed=1
    echo "warning: could not save choices to $conf; they apply to this run only" >&2
fi

# Forwarded: rest, Godot and Discord Phoenix answers, then each key in keys order:
# its chosen value, else its current state (notifications and boot only; gaming and
# cursors have none, so unset leaves system.sh's hardware auto-detect and no extra
# cursors).
# Gaming goes as --gaming/--no-gaming, every other key as --key=value.
args=("${rest[@]}" "${godot_args[@]}" "${discord_args[@]}")
for key in "${keys[@]}"; do
    value=${chosen[$key]:-$(current "$key")}
    case $key=$value in
        *=) ;;
        gaming=yes) args+=(--gaming) ;;
        gaming=no) args+=(--no-gaming) ;;
        *) args+=("--${key//_/-}=$value") ;;
    esac
done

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
[ -z "$save_failed" ] || echo "choices: not saved to $conf; pass the flags again next run"

echo
if [ "$sys_rc" -eq 0 ] && [ "$user_rc" -eq 0 ]; then
    echo "All done. Reboot (or log out and back in) to start the themed niri session."
elif [ "$sys_rc" -eq 0 ] && [ -n "$finished" ]; then
    echo "Not complete: fix the cause and re-run the command user.sh printed above."
else
    echo "Not complete: fix the cause and re-run ./setup.sh."
fi
exit $(( sys_rc ? sys_rc : user_rc ))
