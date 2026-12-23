# Volume groups: route the Test and Animation roles into a group

Ticket: FDRN-233 (GitHub issue #233)

## Why

WirePlumber applies `node.stream.default-media-role` only to streams with no
`media.role`. A stream whose role matches no loopback's `device.intended-roles`
gets no role target (`find-media-role-target.lua`, wireplumber 0.5.19, sets a
target only on an exact match) and links straight to the default device,
skipping every group volume.

pipewire-pulse turns the PulseAudio role `test` (the speaker test of pavucontrol
and gnome-control-center, some games) into `Test`, which no group lists. A
native client that sets `media.role=Animation` (e.g. `pw-play
--media-role=Animation`) misses every group too. PulseAudio's `animation` is
already fine: pipewire-pulse maps it to `Movie`, which is in Media.

## What Changes

- Add `"Test"` to the System group's `device.intended-roles`.
- Add `"Animation"` to the Media group's `device.intended-roles`.
- Update the comment at the top of the config to say that a stream whose role
  is in no group bypasses the group volumes.

## Capabilities

### New Capabilities
- `volume-groups`: streams with the Test and Animation roles play through a
  volume group.

## Impact

- `dotfiles/config/pipewire/pipewire.conf.d/60-volume-groups.conf` only.
  No new packages, no script changes. Takes effect after
  `systemctl --user restart pipewire wireplumber pipewire-pulse` or a re-login.

## Out of scope

- A WirePlumber rule or script that sends any unknown role to Media
  (follow-up, see design.md).
