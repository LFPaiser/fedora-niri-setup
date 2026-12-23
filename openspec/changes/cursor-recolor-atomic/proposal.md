# cursor-recolor: build beside the target and swap it in, so a failed run leaves no partial theme

Ticket: FDRN-239 (GitHub issue #239)

## Why

`scripts/cursor-recolor.py` deletes DST (`shutil.rmtree(dst, ignore_errors=True)`,
`:75`), copies SRC in (`:76`) and then recolours file by file inside DST. If it
dies part-way (a truncated or bad download, Ctrl-C, SIGKILL) DST is left half
recoloured. `scripts/system.sh:112` rebuilds `/usr/share/icons/Layan-White-Umbra`
only when that directory is missing, so a broken system cursor is never
rebuilt. And `rmtree(..., ignore_errors=True)` on whatever DST is passed, run
as root, has a large blast radius.

## What Changes

- `cursor-recolor.py` checks its arguments first (colours are 6 hex digits,
  SRC has `cursors/`), and refuses, before writing anything, an existing DST
  that is not a cursor theme directory (`cursors/` and `index.theme` inside).
- It builds the whole theme in `DST.tmp` (a stale one from a killed run is
  removed first). Only after every step succeeded it moves DST aside to
  `DST.old`, renames `DST.tmp` to DST and removes `DST.old`. Any failure removes
  `DST.tmp` and leaves DST as it was.
- `index.theme` carries a stamp line naming the colours it was built with:
  `# cursor-recolor: <COLOUR> [<COLOUR2>]`.
- `system.sh` rebuilds Layan-White-Umbra unless its `index.theme` holds the
  stamp for the colours it asks for. The colours are named once in system.sh.
  The `chmod -R a+rX` runs on every run, not only after a build.
- A new stubbed check, `tests/cursor-recolor.sh`, that needs no network or root.

## Capabilities

### New Capabilities
- `cursor-recolor`: building a recoloured cursor theme never leaves a partial
  theme at the target, and system.sh rebuilds one that is incomplete or stale.

## Impact

- `scripts/cursor-recolor.py`, `scripts/system.sh:107-120`, new
  `tests/cursor-recolor.sh`, README.md's `tests/` layout line.
- `scripts/cursors.sh` (the Layan-Border-* recolours in `~/.local/share/icons`)
  calls the same script and gets the same atomic build; its own skip test
  (`[ -d "$icons/$n/cursors" ]`) is unchanged.
- Machines set up before this change have no stamp: the next system.sh run
  rebuilds Layan-White-Umbra once (one download of Layan-cursors).
- No new dependencies; the gate (shellcheck -S error, Python parse) covers the files.
- Out of scope: `put` in cursors.sh (plain `rm -rf` + `cp -a`, not recoloured)
  and system.sh's `mktemp` dir not cleaned on failure.
