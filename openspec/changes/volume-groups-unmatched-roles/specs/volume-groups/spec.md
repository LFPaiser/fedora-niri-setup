## ADDED Requirements

### Requirement: Test and Animation roles play through a volume group
The PipeWire volume groups SHALL list `Test` in the System group's
`device.intended-roles` and `Animation` in the Media group's, so streams with
those roles link to a group sink instead of the output device.

#### Scenario: Speaker test sound
- **WHEN** a stream plays with `media.role=Test`, natively or from PulseAudio role `test` through pipewire-pulse
- **THEN** it links to `group.system`

#### Scenario: Native animation sound
- **WHEN** a native PipeWire stream plays with `media.role=Animation`
- **THEN** it links to `group.media`

#### Scenario: Existing roles unchanged
- **WHEN** a stream plays with `media.role=Notification`
- **THEN** it still links to `group.notifications`
