# Tasks: session-unit-restart

## 1. Failure notification
- [x] 1.1 Add `dotfiles/config/systemd/user/notify-failed@.service` as in design.md (oneshot, `notify-send -u critical -a systemd`, no `[Install]`, no `OnFailure=`)

## 2. Restart policy
- [x] 2.1 `swayidle.service`: in `[Unit]` add `StartLimitIntervalSec=60`, `StartLimitBurst=20`, `OnFailure=notify-failed@%n.service`; in `[Service]` add `RestartSec=2` after `Restart=on-failure`; keep `KillMode=process` and `ExecStopPost=`; update the header comment
- [x] 2.2 `cliphist.service`: same settings; update the header comment
- [x] 2.3 `mako.service.d/restart.conf`: add the `[Unit]` block and `RestartSec=2`; update its comment
- [x] 2.4 Add `swaync.service.d/restart.conf` with the `[Unit]` block, `Restart=on-failure` and `RestartSec=2`, and a comment saying Fedora's unit has only `Restart=on-failure`

- [x] 2.5 Add `RestartMode=direct` after `Restart=on-failure` in `[Service]` of `swayidle.service`, `cliphist.service`, `mako.service.d/restart.conf` and `swaync.service.d/restart.conf`, so `OnFailure=` fires only once restarting stops (design.md, code review round 1)
- [x] 2.6 Unit headers of the four units: keep the RestartMode=direct / lost-notification why once, briefly, drop the numbers the settings show, and name the other three units that must stay in step, with design.md as the source (code review round 2)

## 3. Comments
- [x] 3.1 `scripts/user.sh` "Session services" comment and the `dotfiles/config/niri/config.kdl` Autostart comment: services restart if they crash, and what happens when they give up (wording settled by 3.2-3.4)

- [x] 3.2 `dotfiles/config/niri/config.kdl` Autostart comment: cover swaync as well as mako (say "the notification daemon"), and say a critical notification appears when a service gives up rather than that the service notifies
- [x] 3.3 `scripts/user.sh` "Session services" comment: only swayidle and cliphist show the critical notification; the notification daemon's own give-up is journal-only (code review round 2)
- [x] 3.4 `dotfiles/config/niri/config.kdl` Autostart comment: shorten to three lines, keeping 3.2's meaning (the notification daemon; a critical notification appears when swayidle or cliphist gives up) (code review round 2)

## 4. Verify
- [x] 4.1 `systemd-analyze --user verify` on each new or changed unit, with the drop-ins applied (copy into a scratch `XDG_CONFIG_HOME` or use `--root`/unit paths; do not install into the live `~/.config` or touch the running session)
- [x] 4.2 Run the Orca gate (`orca-lc gate`)
- [x] 4.3 Leave the runtime checks for the user after `user.sh` installs the files: 10× `systemctl --user kill -s SEGV swayidle` leaves it active; a drop-in with a bad `ExecStart` on cliphist shows the critical notification within about a minute. Note them in the report
- [x] 4.4 Rerun 4.1 (`systemd-analyze --user verify`) and the gate (4.2) after 2.5 and 3.2; extend the runtime checks noted for the user: during the 10× SEGV no notification appears
- [x] 4.5 Rerun 4.1 and the gate after 2.6 and 3.3-3.4 (code review round 2)

## 5. Artifacts
- [x] 5.1 `proposal.md` What Changes: add `RestartMode=direct`; `tasks.md`: drop 3.1's stale line reference and wording, list 4.4 after 4.3 (code review round 2)
