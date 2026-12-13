# Design: session-unit-restart

## Context

Evidence on main (45efd0f), Fedora 44, systemd 259:

- `dotfiles/config/systemd/user/swayidle.service` and `cliphist.service`:
  `Restart=on-failure`, no `RestartSec=`, no `StartLimit*`, no `OnFailure=`.
- `mako.service.d/restart.conf` adds only `Restart=on-failure`. Fedora's
  `/usr/lib/systemd/user/swaync.service` already has `Restart=on-failure`
  and nothing else; there is no swaync drop-in.
- `user.sh` copies every file under `dotfiles/config` to `~/.config`, runs
  `systemctl --user daemon-reload` and enables `waybar`, the chosen
  notification daemon, `swayidle` and `cliphist`. Both notification
  drop-ins get installed; a drop-in for a unit that is not installed is
  inert.
- `libnotify` (`notify-send`) is in `system.sh`'s package list.
- The only lock before sleep is swayidle's `before-sleep 'gtklock -d'`.
  `powermenu` Suspend runs `systemctl suspend` with no lock. #45 (open)
  routes locking through `loginctl lock-session`.

systemd semantics this relies on (systemd.unit(5), systemd.service(5)):
`StartLimitIntervalSec=`/`StartLimitBurst=` live in `[Unit]` and count every
start, automatic restarts included. With the default `RestartMode=normal`
(systemd >= 254) each automatic restart passes through `failed`/`inactive`,
so `OnFailure=` fires on every crash, not only when restarting stops.
`RestartMode=direct` sends the unit straight back to `activating` and skips
`OnSuccess=`/`OnFailure=` during automatic restarts (`ExecStopPost=` still
runs). With it, a unit enters `failed`, and so triggers `OnFailure=`, only
once restarting stops: when the start limit is hit or the exit is not one
`Restart=` covers.

## Goals / Non-Goals

Goals:
- A transient crash loop (Wayland not ready at login, a crash every few
  seconds) does not leave swayidle, cliphist or the notification daemon
  dead.
- Ten manual `systemctl --user kill -s SEGV swayidle` leave it running.
- A unit that can never start (bad `ExecStart`) gives up within a minute and
  shows a critical notification.

Non-Goals:
- A second locking path for suspend (#45).
- Restart policy for waybar or Fedora units other than the notification
  daemon.

## Design

Restart settings, the same for all four units:

```ini
[Unit]
StartLimitIntervalSec=60
StartLimitBurst=20
OnFailure=notify-failed@%n.service

[Service]
Restart=on-failure
RestartMode=direct
RestartSec=2
```

A unit that fails at once on every start (bad `ExecStart`) starts at 0, 2,
4 … s; the 21st start falls at about 40 s, inside the 60 s window, so it
enters `failed` and `OnFailure=` fires about 40 s after the first failure.
Ten manual kills are 11 starts, well under 20.

`dotfiles/config/systemd/user/notify-failed@.service`:

```ini
# Critical notification when a session service gives up restarting (OnFailure= of
# swayidle, cliphist and the notification daemon). %i is the failed unit's name.
[Unit]
Description=Notify that %i stopped

[Service]
Type=oneshot
ExecStart=/usr/bin/notify-send -u critical -a systemd "%i stopped" "It crashed repeatedly and will not restart by itself. Check: journalctl --user -u %i. Restart: systemctl --user restart %i"
```

It has no `[Install]` section and no `OnFailure=` of its own, so it never
loops and needs no enabling. For `swayidle.service` the body also has to say
the screen will not lock before suspend; rather than a per-unit template,
the one message names the unit and the user reads which one it is (see
Decisions).

Comment edits: `swayidle.service` and `cliphist.service` headers, the
`user.sh` "Session services" comment and `config.kdl:108-110` say the
services restart if they crash and that a critical notification appears when
one gives up. The `config.kdl` comment names the notification daemon
generically (swaync or mako), not mako alone. The header of
each drop-in says what it adds.

## Decisions

- Restart policy is a bounded burst (`StartLimitIntervalSec=60`,
  `StartLimitBurst=20`, `RestartSec=2`), not `StartLimitIntervalSec=0`:
  unlimited restarts never reach `failed`, so `OnFailure=` would never fire
  and the issue's second "Done when" (a permanently broken unit notifies)
  could not hold. — propose (delegated: user away)
- One template `notify-failed@.service` with one generic message naming the
  unit, `-u critical`; no per-unit wording. — propose (delegated: user away)
- Notification text in English, as the issue words it, though some other
  notifications in the repo are Portuguese. User-visible wording: recommendation,
  for the user to confirm. — propose (delegated: user away; user's call)
- A new `swaync.service.d/restart.conf` drop-in, shipped alongside the mako
  one, both always installed as today. — propose (delegated: user away)
- powermenu Suspend locking first is left out and deferred to #45: today
  `loginctl lock-session` does nothing (no `lock` handler until #45), and a
  direct `gtklock -d` before `systemctl suspend` would run a second gtklock
  next to swayidle's `before-sleep` one, behaviour not verified. Changes what
  Suspend does: recommendation, for the user to confirm. — propose
  (delegated: user away; user's call)
- Runtime checks (the SEGV loop, a bad `ExecStart`) are left for the user on
  the live session after `user.sh` installs the files; apply checks the
  units with `systemd-analyze --user verify` only and does not touch the
  running session. — propose (delegated: user away)
- `RestartMode=direct` in `[Service]` of all four units, so `OnFailure=`
  fires only when restarting stops (code review round 1: with the default
  `normal` every crash showed the "will not restart" notification;
  confirmed in systemd.service(5), systemd 259). — propose (delegated: user
  away)
- `config.kdl` Autostart comment fixed to cover swaync and to say a
  notification appears, not that the daemon notifies (review suggestion,
  cheap). — propose (delegated: user away)
- waybar stays out of scope; follow-up for the orchestrator if wanted. —
  propose (delegated: user away)

## Risks

- When the failed unit is the notification daemon itself, `notify-send` has
  nothing to talk to. swaync is D-Bus-activated as
  `org.freedesktop.Notifications`
  (`/usr/share/dbus-1/services/org.erikreider.swaync.service`,
  `SystemdService=swaync.service`), so `notify-send` asks systemd to start
  swaync.service; the unit has just hit its start limit, so systemd refuses
  that start and the activation fails (the same holds for mako if its
  package installs an activation file). Either way that one notification is
  lost; the failure is still in
  `journalctl --user`. Accepted: the daemon being dead is visible on its
  own (waybar's bell module errors, no notifications appear).
- `%n` expands to `swayidle.service`, so the instance is
  `notify-failed@swayidle.service.service`; valid, and `%i` gives back
  `swayidle.service`.
- `KillMode=process` on swayidle is unchanged: a restart still never kills
  an open lock screen.
