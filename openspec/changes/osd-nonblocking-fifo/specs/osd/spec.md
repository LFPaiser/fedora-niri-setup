## ADDED Requirements

### Requirement: Key presses never block on the OSD
Every `osd` command that shows a level (`volume-up`, `volume-down`, `mute`,
`brightness-up`, `brightness-down`, `group NAME up|down|mute`) SHALL apply
its change and exit without waiting for a reader of the wob FIFO.

#### Scenario: wob is not running
- **WHEN** `$XDG_RUNTIME_DIR/wob.sock` exists as a FIFO with no reader and `osd volume-up` runs 20 times
- **THEN** the volume changes on every run
- **AND** every run exits 0, leaving no `osd` process behind

#### Scenario: wob is running
- **WHEN** `osd daemon` is reading the FIFO and `osd volume-up` runs
- **THEN** wob receives the new level, as before

#### Scenario: No FIFO
- **WHEN** `$XDG_RUNTIME_DIR/wob.sock` does not exist
- **THEN** the command applies its change and exits 0
