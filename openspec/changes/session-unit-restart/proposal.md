# Session units: keep retrying through a crash loop, notify when they give up

Ticket: FDRN-381 (GitHub issue #381)

## Why

`swayidle.service` and `cliphist.service` (ours) and the notification daemon
(Fedora's `swaync.service`, or `mako.service` with our
`mako.service.d/restart.conf`) restart with `Restart=on-failure` and the
systemd defaults: 100 ms between restarts, at most 5 starts in 10 s. A crash
loop (gtklock or idle-fade broken by an update, Wayland not ready at login)
spends those 5 starts in about half a second and leaves the unit `failed` for
the rest of the session. Nothing has `OnFailure=`, so nobody is told.

For swayidle that is a security problem: it is the only thing that locks
before sleep (`before-sleep 'gtklock -d'`). With it dead, a lid close or
powermenu Suspend resumes into an unlocked desktop.

## What Changes

- `swayidle.service`, `cliphist.service`: `RestartSec=2` and
  `RestartMode=direct` (so `OnFailure=` fires only once restarting stops);
  in `[Unit]` `StartLimitIntervalSec=60`, `StartLimitBurst=20`,
  `OnFailure=notify-failed@%n.service`.
- `mako.service.d/restart.conf`: the same restart and failure settings.
- New `swaync.service.d/restart.conf` with the same settings (Fedora's unit
  already has `Restart=on-failure`; the drop-in adds the rest).
- New `notify-failed@.service`: a oneshot that runs
  `notify-send -u critical` naming the unit that stopped and how to restart it.
- Comments that say these services "restart if they crash" (`user.sh`,
  `config.kdl`, the unit headers) say they also notify when they give up.

No new package (`libnotify` is already installed by `system.sh`), no change
to `user.sh`'s enable list: `notify-failed@` is pulled in by `OnFailure=` only.

## Out of scope

- powermenu Suspend locking first: deferred to #45, which adds the
  `loginctl lock-session` path the issue names (see design.md, Decisions).
- waybar's restart policy: not a safety unit; not asked by the issue.

## Impact

Files under `dotfiles/config/systemd/user/`, comments in
`scripts/user.sh` and `dotfiles/config/niri/config.kdl`. Takes effect after
`user.sh` installs the files and runs `systemctl --user daemon-reload`.
