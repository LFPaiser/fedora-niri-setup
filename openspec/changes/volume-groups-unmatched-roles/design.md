# Design: volume-groups-unmatched-roles

## Context

`dotfiles/config/pipewire/pipewire.conf.d/60-volume-groups.conf` defines four
loopback sinks, each with `device.intended-roles`: Media (`:18`), Notifications
(`:39`), System (`:60`), Calls (`:81`).
`dotfiles/config/wireplumber/wireplumber.conf.d/60-volume-groups.conf` sets
`node.stream.default-media-role = "Multimedia"` for streams with no role.

The pipewire-pulse role map (pipewire 1.6.12, `module-protocol-pulse`) is
video→Movie, music→Music, game→Game, event→Notification,
phone→Communication, animation→Movie, production→Production,
a11y→Accessibility, test→Test. The binary contains no `Animation` string. So
from PulseAudio clients only `Test` is unmatched. `Animation` comes from native
clients only.

## Approach

Two list edits:

- Media: `[ "Multimedia", "Music", "Movie", "Game", "Production", "Animation" ]`
- System: `[ "Event", "Alert", "Accessibility", "Assistant", "Test" ]`

The header comment gains one sentence: a role that no group lists skips the
groups and goes straight to the output. That way the next person who adds a
role knows to add it to a list.

## Verification

Manual, on a running session after restarting pipewire, wireplumber and
pipewire-pulse:

- `pw-play --media-role=Test /usr/share/sounds/freedesktop/stereo/bell.oga`
  links to `group.system`.
- `pw-play --media-role=Animation …` links to `group.media`.
- `paplay --property=media.role=test …` links to `group.system`.

`pw-link -l` or `pw-dump` shows the link while the sound plays.
`pw-play --media-role=Notification` still links to `group.notifications`.

There is no automated test: the gate runs shellcheck and `tests/setup-choices.sh`,
and nothing in the repo runs PipeWire.

## Decisions

- Test goes to System, not Media: a speaker test is a system sound, next to Event and Alert. propose (delegated: user away)
- Animation goes to Media, not System: pipewire-pulse already sends PulseAudio `animation` to `Movie` (Media), so native and pulse animation streams end up in the same group. propose (delegated: user away)
- No catch-all rule for unknown roles in this change: WirePlumber 0.5 has no setting for it, it needs a custom Lua hook (more than the ticket's S), and the two known gaps are closed by the list edits. Sent to the orchestrator as a follow-up. propose (delegated: user away)
- Verification is manual, as the issue's "Done when" asks. No new test harness. propose (delegated: user away)
- README's volume-groups row stays as it is: it names the groups, not the roles. propose (delegated: user away)
