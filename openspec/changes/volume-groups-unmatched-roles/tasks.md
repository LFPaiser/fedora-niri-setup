# Tasks: volume-groups-unmatched-roles

- [ ] 1. In `dotfiles/config/pipewire/pipewire.conf.d/60-volume-groups.conf`, add `"Animation"` to the Media group's `device.intended-roles`.
- [ ] 2. In the same file, add `"Test"` to the System group's `device.intended-roles`.
- [ ] 3. In the header comment of that file, add: a stream whose role no group lists skips the groups and plays straight to the output, so a new role must be added to a group's list.
- [ ] 4. Verify on a running session, after `systemctl --user restart pipewire wireplumber pipewire-pulse` with the edited config in place, by running each command below and checking with `pw-link -l` while it plays (results go in the commit body):
  - `pw-play --media-role=Test /usr/share/sounds/freedesktop/stereo/bell.oga` → `group.system`
  - `pw-play --media-role=Animation /usr/share/sounds/freedesktop/stereo/bell.oga` → `group.media`
  - `paplay --property=media.role=test /usr/share/sounds/freedesktop/stereo/bell.oga` → `group.system`
  - `pw-play --media-role=Notification /usr/share/sounds/freedesktop/stereo/bell.oga` → `group.notifications` (unchanged)
