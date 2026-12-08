#!/usr/bin/env bash
# Stubbed check of setup.sh's saved choices (machine.conf): nothing is installed.
# setup.sh is copied into a temp tree whose scripts/system.sh and scripts/user.sh
# only log their arguments; sudo, rpm, efibootmgr and os-prober are stubs first in
# PATH; XDG_CONFIG_HOME and the grub file live in the temp tree.
# Run: tests/setup-choices.sh   (exit 0 when every check passes)
set -uo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fails=0 checks=0

mkdir -p "$t/bin" "$t/scripts"
sed "s|^grub_file=/etc/default/grub\$|grub_file=$t/grub|" "$repo/setup.sh" > "$t/setup.sh"
grep -q "^grub_file=$t/grub\$" "$t/setup.sh" || { echo "FAIL: grub_file line not found in setup.sh"; exit 1; }
for s in system user; do
    printf '#!/usr/bin/env bash\necho "%s: $*" >> "$STUB_LOG"\n' "$s" > "$t/scripts/$s.sh"
done
printf '#!/usr/bin/env bash\nexec "$@"\n' > "$t/bin/sudo"
# rpm -q: mako installed and swaync not when STUB_MAKO is set, else the reverse
cat > "$t/bin/rpm" <<'STUB'
#!/usr/bin/env bash
case "$*" in
    *" mako") [ -n "${STUB_MAKO:-}" ] ;;
    *" SwayNotificationCenter") [ -z "${STUB_MAKO:-}" ] ;;
    *) exit 1 ;;
esac
STUB
# efibootmgr -v: Fedora's entries, plus Windows' when STUB_EFI=windows; nothing
# when STUB_EFI is unset
cat > "$t/bin/efibootmgr" <<'STUB'
#!/usr/bin/env bash
[ -n "${STUB_EFI:-}" ] || exit 0
printf 'Boot0001* Fedora\tHD(1,GPT,x)/File(\\EFI\\fedora\\shimx64.efi)\n'
printf 'Boot0002* Fallback\tHD(1,GPT,x)/File(\\EFI\\BOOT\\BOOTX64.EFI)\n'
[ "$STUB_EFI" != windows ] || printf 'Boot0000* Windows Boot Manager\tHD(1,GPT,x)/File(\\EFI\\Microsoft\\Boot\\bootmgfw.efi)\n'
STUB
printf '#!/usr/bin/env bash\n[ -z "${STUB_OTHER_OS:-}" ] || echo "/dev/sda1:Windows Boot Manager:Windows:efi"\n' > "$t/bin/os-prober"
# chmod and mv: fail when STUB_FAIL names them, else the real command
for c in chmod mv; do
    # shellcheck disable=SC2016  # $@ is for the stub, not expanded here
    printf '#!/usr/bin/env bash\n[ "${STUB_FAIL:-}" != %s ] || exit 1\nexec %s "$@"\n' "$c" "$(command -v "$c")" > "$t/bin/$c"
done
# cat: when STUB_FAIL=cat2, its second call (save_choices' read, after
# load_saved's) prints its file's first line and fails, as an I/O error part way
cat > "$t/bin/cat" <<STUB
#!/usr/bin/env bash
if [ "\${STUB_FAIL:-}" = cat2 ]; then
    n=1; [ ! -f "\$STUB_LOG.cat" ] || n=\$(( \$(< "\$STUB_LOG.cat") + 1 ))
    echo "\$n" > "\$STUB_LOG.cat"
    if [ "\$n" = 2 ]; then head -n1 "\${@: -1}"; exit 1; fi
fi
exec $(command -v cat) "\$@"
STUB
chmod +x "$t/bin/"* "$t/scripts/"*

export PATH="$t/bin:$PATH" XDG_CONFIG_HOME="$t/config" STUB_LOG="$t/log"
conf=$t/config/umbra/machine.conf

# fresh: empty config dir, no grub file, no stub log, fresh machine state
fresh() { rm -rf "$t/config" "$t/grub" "$t/log" "$t/log.cat"; mkdir -p "$t/config/umbra"; unset STUB_MAKO STUB_OTHER_OS STUB_EFI STUB_FAIL; }
run() { bash "$t/setup.sh" "$@" </dev/null >"$t/out" 2>"$t/err"; }
# run in a pty (python3), answering each prompt with the lines of $answers
run_tty() {
    python3 - "$t/setup.sh" "$@" >"$t/out" 2>&1 <<'PY'
import os, pty, sys
answers = os.environ.get("ANSWERS", "").encode()
pid, fd = pty.fork()
if pid == 0:
    os.execvp("bash", ["bash"] + sys.argv[1:])
os.write(fd, answers)
out = b""
while True:
    try:
        data = os.read(fd, 4096)
    except OSError:
        break
    if not data:
        break
    out += data
sys.stdout.write(out.decode(errors="replace"))
sys.exit(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]))
PY
}
ok() { checks=$((checks + 1)); if "$@"; then :; else fails=$((fails + 1)); echo "FAIL [$name]: $*"; fi; }
forwarded() { grep -qxF "system: $1" "$t/log" && grep -qxF "user: $1" "$t/log"; }
no_temp() { [ -z "$(find "$t/config/umbra" -name 'machine.conf.*')" ]; }
mode644() { [ "$(stat -c %a "$conf")" = 644 ]; }

hand_edited='# my notes about this machine

gaming=yes
notifications=mako
# swaync stays off here
colour=red
cursors=fun'

name="no flags, hand-edited file: byte identical"
fresh; printf '%s' "$hand_edited" > "$conf"; cp "$conf" "$t/before"
ok run
ok cmp -s "$conf" "$t/before"
ok forwarded "--notifications=mako --boot-menu=hidden --boot-remember=no --gaming --cursors=fun"
ok grep -q 'line 6 ignored: colour=red' "$t/err"

name="value change: comments kept, key updated in place, new key appended"
fresh; printf '%s' "$hand_edited" > "$conf"
ok run --notifications=swaync --boot-menu=show
ok forwarded "--notifications=swaync --boot-menu=show --boot-remember=no --gaming --cursors=fun"
ok diff - "$conf" <<'EXP'
# my notes about this machine

gaming=yes
notifications=swaync
# swaync stays off here
colour=red
cursors=fun
boot_menu=show
EXP
ok mode644
ok no_temp

name="value change: junk and unsafe lines kept as they are"
fresh; printf 'notifications=$(touch %s/pwned)\n=x\njunk\nboot_menu=show me\n' "$t" > "$conf"
ok run --gaming
ok test ! -e "$t/pwned"
ok diff - "$conf" <<EXP
notifications=\$(touch $t/pwned)
=x
junk
boot_menu=show me
gaming=yes
EXP

name="bad value of a key being written: replaced in place, warning stops"
fresh; printf '# mine\nboot_menu=show me\nnotifications=bogus\ngaming=yes\nboot_menu=hidden\n' > "$conf"
ok run --boot-menu=show
ok diff - "$conf" <<'EXP'
# mine
boot_menu=show
notifications=bogus
gaming=yes
EXP
ok run
ok test "$(grep -c 'ignored' "$t/err")" = 1
ok grep -q 'line 3 ignored: notifications=bogus' "$t/err"

name="symlinked machine.conf: target rewritten, link and mode kept"
fresh; rm -rf "$t/real"; mkdir -p "$t/real"
printf 'notifications=mako\n' > "$t/real/machine.conf"; chmod 600 "$t/real/machine.conf"
ln -s "$t/real/machine.conf" "$conf"
ok run --gaming
ok test -L "$conf"
ok test "$(readlink "$conf")" = "$t/real/machine.conf"
ok diff - "$t/real/machine.conf" <<'EXP'
notifications=mako
gaming=yes
EXP
ok test "$(stat -c %a "$t/real/machine.conf")" = 600
ok test -z "$(find "$t/real" -name 'machine.conf.*')"

name="save fails: warned, install still runs, summary says so"
fresh; rm -rf "$t/config/umbra"; touch "$t/config/umbra"
ok run --gaming
ok grep -q "could not save choices to $conf" "$t/err"
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no --gaming"
ok grep -q '^choices: not saved' "$t/out"
ok grep -q '^All done' "$t/out"

# echo and printf fail while setup.sh's stdout is the temp file (a full disk),
# through exported functions, which bash runs in place of the builtins
# shellcheck disable=SC2329,SC2059  # run through export -f; printf passes its format on
fail_writes() {
    echo() { case $(readlink "/proc/$$/fd/1") in *machine.conf.*) return 1 ;; esac; builtin echo "$@"; }
    printf() { case $(readlink "/proc/$$/fd/1") in *machine.conf.*) return 1 ;; esac; builtin printf "$@"; }
    export -f echo printf
}
for step in write chmod mv; do
    name="save fails after mktemp ($step): file byte identical, no temp, warned, install runs"
    fresh; printf '%s' "$hand_edited" > "$conf"; cp "$conf" "$t/before"
    if [ "$step" = write ]; then
        (fail_writes; run --notifications=swaync); ok test $? = 0
    else
        export STUB_FAIL=$step; ok run --notifications=swaync; unset STUB_FAIL
    fi
    ok cmp -s "$conf" "$t/before"
    ok no_temp
    ok grep -q "could not save choices to $conf" "$t/err"
    ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no --gaming --cursors=fun"
    ok grep -q '^All done' "$t/out"
done

name="first save, header write fails: no file, no temp, warned, install runs"
fresh
(fail_writes; run --notifications=swaync); ok test $? = 0
ok test ! -e "$conf"
ok no_temp
ok grep -q "could not save choices to $conf" "$t/err"
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no"
ok grep -q '^choices: not saved' "$t/out"
ok grep -q '^All done' "$t/out"

name="save fails reading machine.conf part way: file byte identical, no temp, warned, install runs"
fresh; printf '%s' "$hand_edited" > "$conf"; cp "$conf" "$t/before"
export STUB_FAIL=cat2; ok run --notifications=swaync; unset STUB_FAIL
ok test "$(< "$t/log.cat")" = 2
ok cmp -s "$conf" "$t/before"
ok no_temp
ok grep -q "could not save choices to $conf" "$t/err"
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no --gaming --cursors=fun"
ok grep -q '^choices: not saved' "$t/out"
ok grep -q '^All done' "$t/out"

# a root run reads a mode-000 file, so this case needs a normal user
if [ "$(id -u)" != 0 ]; then
    name="unreadable machine.conf: warned, nothing loaded or saved, install runs"
    fresh; printf '%s' "$hand_edited" > "$conf"; cp "$conf" "$t/before"; chmod 000 "$conf"
    ok run --boot-menu=show
    ok grep -q "could not read $conf; saved choices ignored and not saved this run" "$t/err"
    ok forwarded "--notifications=swaync --boot-menu=show --boot-remember=no"
    ok test "$(stat -c %a "$conf")" = 0
    chmod 644 "$conf"
    ok cmp -s "$conf" "$t/before"
    ok no_temp
    ok test "$(grep -c 'could not save choices' "$t/err")" = 0
    ok grep -q '^choices: not saved' "$t/out"
    ok grep -q '^All done' "$t/out"
fi

name="dangling symlinked machine.conf: new file at the target, header, 644"
fresh; rm -rf "$t/real"; mkdir -p "$t/real"
ln -s "$t/real/machine.conf" "$conf"
ok run --gaming
ok test -L "$conf"
ok diff - "$t/real/machine.conf" <<'EXP'
# Choices made with setup.sh; edit, delete a line, or pass the flag again.
gaming=yes
EXP
ok test "$(stat -c %a "$t/real/machine.conf")" = 644
ok test -z "$(find "$t/real" -name 'machine.conf.*')"

name="--cursors=none drops the saved key, keeps the rest"
fresh; printf '%s\n' "$hand_edited" > "$conf"
ok run --cursors=none
ok diff - "$conf" <<'EXP'
# my notes about this machine

gaming=yes
notifications=mako
# swaync stays off here
colour=red
EXP
ok forwarded "--notifications=mako --boot-menu=hidden --boot-remember=no --gaming"

name="--cursors=none with no file: no file"
fresh
ok run --cursors=none
ok test ! -e "$conf"
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no"

name="unattended first run: no flags, no file, fresh state"
fresh
ok run
ok test "$(wc -l < "$t/log")" = 2
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no"
ok test ! -e "$conf"

name="bad flag: exit 1, no file, stubs not called"
fresh
run --notifications=dunst; ok test $? = 1
ok grep -qx -- '--notifications must be swaync or mako' "$t/err"
ok test ! -e "$conf"
ok test ! -e "$t/log"
for bad in --boot-menu=x:'--boot-menu must be hidden or show' --boot-remember=x:'--boot-remember must be yes or no' \
           --cursors=x:'--cursors must be options, fun, all or none'; do
    fresh; run "${bad%%:*}"; ok test $? = 1
    ok grep -qx -- "${bad#*:}" "$t/err"
    ok test ! -e "$t/log"
done

name="bad flag with a saved file: exit 1, file byte identical, stubs not called"
fresh; printf '%s' "$hand_edited" > "$conf"; cp "$conf" "$t/before"
run --notifications=dunst; ok test $? = 1
ok cmp -s "$conf" "$t/before"
ok no_temp
ok test ! -e "$t/log"

name="first save: new file, mode 644, no temp left, re-used next run"
fresh
ok run --notifications=mako --boot-menu=show --boot-remember=yes --gaming --cursors=fun
ok diff - "$conf" <<'EXP'
# Choices made with setup.sh; edit, delete a line, or pass the flag again.
notifications=mako
boot_menu=show
boot_remember=yes
gaming=yes
cursors=fun
EXP
ok mode644
ok no_temp
rm -f "$t/log"
ok run
ok forwarded "--notifications=mako --boot-menu=show --boot-remember=yes --gaming --cursors=fun"

name="nothing chosen: current state forwarded, no file"
fresh; export STUB_MAKO=1; printf 'GRUB_TIMEOUT_STYLE=menu\nGRUB_SAVEDEFAULT=true\n' > "$t/grub"
ok run
ok forwarded "--notifications=mako --boot-menu=show --boot-remember=yes"
ok test ! -e "$conf"

name="saved file is data: no code runs, bad lines warned"
fresh; printf 'notifications=$(touch %s/pwned)\n=x\nboot_menu=show me\n' "$t" > "$conf"
ok run
ok test ! -e "$t/pwned"
ok test "$(grep -c 'ignored' "$t/err")" = 3
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no"

name="a value with a later = is not cut at it: notifications=mako= warned, ignored"
fresh; printf 'notifications=mako=\n' > "$conf"
ok run
ok grep -q 'line 1 ignored: notifications=mako=$' "$t/err"
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no"
ok run --gaming
ok diff - "$conf" <<'EXP'
notifications=mako=
gaming=yes
EXP

name="--no-gaming forwarded: by flag (and saved), then from saved gaming=no"
fresh
ok run --no-gaming
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no --no-gaming"
ok grep -qx 'gaming=no' "$conf"
fresh; printf 'gaming=no\n' > "$conf"
ok run
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no --no-gaming"

name="unknown arguments, Godot and Discord Phoenix flags forwarded unchanged"
fresh
ok run --foo --godot=4.7.2 --discord-phoenix
ok forwarded "--foo --godot=4.7.2 --discord-phoenix --notifications=swaync --boot-menu=hidden --boot-remember=no"

name="tty, Discord Phoenix flags: its prompt skipped, flag forwarded"
for f in --discord-phoenix --no-discord-phoenix; do
    fresh
    ANSWERS=$'\n\n\n' ok run_tty "$f"
    ok test "$(grep -c 'Install Discord Phoenix' "$t/out")" = 0
    ok forwarded "$f --notifications=swaync --boot-menu=hidden --boot-remember=no"
done

name="tty, saved choices: no prompt but Godot's and Discord Phoenix's"
fresh; export STUB_OTHER_OS=1
printf 'notifications=mako\nboot_menu=show\nboot_remember=yes\n' > "$conf"
ANSWERS=$'\n\n' ok run_tty
ok grep -q 'Godot' "$t/out"
ok grep -q 'Install Discord Phoenix' "$t/out"
ok test "$(grep -c 'Choose \[' "$t/out")" = 0
ok forwarded "--notifications=mako --boot-menu=show --boot-remember=yes"

name="tty, Enter everywhere: current state picked and saved"
fresh; export STUB_MAKO=1 STUB_OTHER_OS=1
ANSWERS=$'\n\n\n\n\n' ok run_tty
ok grep -q 'mako .*(current)' "$t/out"
ok grep -q 'hidden .*(current)' "$t/out"
ok forwarded "--notifications=mako --boot-menu=hidden --boot-remember=no"
ok diff - "$conf" <<'EXP'
# Choices made with setup.sh; edit, delete a line, or pass the flag again.
notifications=mako
boot_menu=hidden
boot_remember=no
EXP

name="tty, answers: 1 = swaync, 2 = show, y = remember, Godot yes without templates, Discord Phoenix yes"
fresh; export STUB_MAKO=1 STUB_OTHER_OS=1
ANSWERS=$'1\ny\nn\ny\n2\ny\n' ok run_tty
ok forwarded "--godot --discord-phoenix --notifications=swaync --boot-menu=show --boot-remember=yes"

name="tty, UEFI entry outside \\EFI\\fedora: boot prompts asked (no os-prober hit)"
fresh; export STUB_EFI=windows
ANSWERS=$'\n\n\n2\ny\n' ok run_tty
ok grep -q 'Another operating system was found' "$t/out"
ok forwarded "--notifications=swaync --boot-menu=show --boot-remember=yes"

name="tty, UEFI entries only \\EFI\\fedora and \\EFI\\BOOT: no boot prompt"
fresh; export STUB_EFI=fedora
ANSWERS=$'\n\n\n' ok run_tty
ok test "$(grep -c 'Another operating system' "$t/out")" = 0
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=no"

for ans in 9 0 x; do
    name="tty, notification answer $ans (out of range or not a number): current state kept"
    fresh; export STUB_MAKO=1
    ANSWERS="$ans"$'\n\n\n' ok run_tty
    ok forwarded "--notifications=mako --boot-menu=hidden --boot-remember=no"
    ok grep -qx 'notifications=mako' "$conf"
done

name="tty, boot remember currently yes: [Y/n] (current: yes), Enter keeps yes"
fresh; export STUB_OTHER_OS=1; printf 'GRUB_SAVEDEFAULT=true\n' > "$t/grub"
ANSWERS=$'\n\n\n\n\n' ok run_tty
ok grep -qF '[Y/n] (current: yes)' "$t/out"
ok forwarded "--notifications=swaync --boot-menu=hidden --boot-remember=yes"
ok grep -qx 'boot_remember=yes' "$conf"

echo "$checks checks, $fails failed"
[ "$fails" -eq 0 ]
