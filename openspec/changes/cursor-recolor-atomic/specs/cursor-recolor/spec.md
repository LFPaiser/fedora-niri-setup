## ADDED Requirements

### Requirement: A failed build never leaves a partial theme
`scripts/cursor-recolor.py` SHALL build the recoloured theme in `DST.tmp` and
put it at DST only after every step succeeded. When it fails or is
interrupted, DST SHALL be the theme that was there before, or absent, and
never a partly built theme; the script SHALL exit non-zero.

#### Scenario: Build fails part-way
- **WHEN** DST holds a complete theme and the script fails while recolouring (e.g. a truncated Xcursor file in SRC)
- **THEN** DST is byte-identical to before
- **AND** no `DST.tmp` or `DST.old` is left
- **AND** the exit status is non-zero

#### Scenario: Successful rebuild
- **WHEN** DST holds a complete theme and the script runs with valid arguments
- **THEN** DST holds the new theme, with its alias symlinks and `index.theme`
- **AND** no `DST.tmp` or `DST.old` is left

#### Scenario: Leftover from a killed run
- **WHEN** `DST.tmp` or `DST.old` exists from an earlier killed run
- **THEN** the next run removes it and builds normally

### Requirement: The script removes only cursor theme directories
The script SHALL validate its arguments before changing anything, and SHALL
refuse to replace an existing DST that is not a real directory holding
`cursors/` and `index.theme`.

#### Scenario: DST is not a cursor theme
- **WHEN** DST exists and lacks `cursors/` or `index.theme`, or is a symlink or a file
- **THEN** the script exits non-zero naming DST
- **AND** DST is unchanged

#### Scenario: Bad colour
- **WHEN** a colour argument is not 6 hex digits
- **THEN** the script exits non-zero before creating or removing anything

### Requirement: system.sh rebuilds an incomplete or stale system cursor
The built `index.theme` SHALL carry the line `# cursor-recolor: <colours>`.
`scripts/system.sh` SHALL rebuild `/usr/share/icons/Layan-White-Umbra` unless
its `index.theme` carries that line for the colours system.sh uses.

#### Scenario: Partial theme from before this change
- **WHEN** `/usr/share/icons/Layan-White-Umbra` exists but its `index.theme` has no stamp
- **THEN** system.sh rebuilds it

#### Scenario: Theme already built
- **WHEN** its `index.theme` carries the stamp for system.sh's colours
- **THEN** system.sh does not download or rebuild it
