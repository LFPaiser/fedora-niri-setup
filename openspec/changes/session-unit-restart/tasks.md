# Tasks: session-unit-restart

## 1. Failure notification
- [ ] 1.1 Add `dotfiles/config/systemd/user/notify-failed@.service` as in design.md (oneshot, `notify-send -u critical -a systemd`, no `[Install]`, no `OnFailure=`)

## 2. Restart policy
- [ ] 2.1 `swayidle.service`: in `[Unit]` add `StartLimitIntervalSec=60`, `StartLimitBurst=20`, `OnFailure=notify-failed@%n.service`; in `[Service]` add `RestartSec=2` after `Restart=on-failure`; keep `KillMode=process` and `ExecStopPost=`; update the header comment
- [ ] 2.2 `cliphist.service`: same settings; update the header comment
- [ ] 2.3 `mako.service.d/restart.conf`: add the `[Unit]` block and `RestartSec=2`; update its comment
- [ ] 2.4 Add `swaync.service.d/restart.conf` with the `[Unit]` block, `Restart=on-failure` and `RestartSec=2`, and a comment saying Fedora's unit has only `Restart=on-failure`

## 3. Comments
- [ ] 3.1 `scripts/user.sh` "Session services" comment and `dotfiles/config/niri/config.kdl:108-109`: services restart if they crash and notify when they give up

## 4. Verify
- [ ] 4.1 `systemd-analyze --user verify` on each new or changed unit, with the drop-ins applied (copy into a scratch `XDG_CONFIG_HOME` or use `--root`/unit paths; do not install into the live `~/.config` or touch the running session)
- [ ] 4.2 Run the Orca gate (`orca-lc gate`)
- [ ] 4.3 Leave the runtime checks for the user after `user.sh` installs the files: 10× `systemctl --user kill -s SEGV swayidle` leaves it active; a drop-in with a bad `ExecStart` on cliphist shows the critical notification within about a minute. Note them in the report
