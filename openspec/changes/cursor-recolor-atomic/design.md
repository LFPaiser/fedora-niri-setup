# Design: cursor-recolor-atomic

## Context

`cursor-recolor.py SRC DST NAME COLOUR [COLOUR2]` is called by
`scripts/system.sh:115` (as root, DST `/usr/share/icons/Layan-White-Umbra`,
colours `d08a30 a560c0`) and by `scripts/cursors.sh:73` (as the user, DST
`~/.local/share/icons/<name>`). Today it runs `rmtree(dst, ignore_errors=True)`
then `copytree(src, dst, symlinks=True)`, recolours every Xcursor file under
`dst/cursors` in place, adds alias symlinks, writes `index.theme` and removes
`cursor.theme`. system.sh skips the whole step when the DST directory exists,
and runs `chmod -R a+rX` only after a build.

Facts checked:
- `rename(2)` of a directory onto an existing non-empty directory fails
  (`ENOTEMPTY`), so `os.replace(tmp, dst)` alone cannot swap a theme in.
- `rgb()` already runs before the `rmtree`, but accepts e.g. `+1+2+3` and
  fails only on some bad inputs; a truncated Xcursor file raises `struct.error`
  inside `recolor()` after DST is already gone.
- `index.theme` is a desktop-entry style file; `#` lines are comments, and
  libXcursor reads only `Inherits=` from it.

## Approach

### cursor-recolor.py

1. Check arguments before touching the filesystem: each colour matches
   `[0-9a-fA-F]{6}`; `SRC/cursors` is a directory. Otherwise exit non-zero with
   a one-line message.
2. Normalise DST (`os.path.abspath`, trailing `/` stripped). If DST exists
   (`os.path.lexists`), it must be a real directory, not a symlink, holding a
   `cursors/` directory and an `index.theme` file; otherwise exit non-zero
   naming DST, without removing anything.
3. `tmp = DST + '.tmp'`, `old = DST + '.old'`. Remove a leftover `tmp` and
   `old` (each only if it exists; they are this script's own names), then
   `copytree(SRC, tmp, symlinks=True)` and do every existing step (recolour,
   aliases, `index.theme`, drop `cursor.theme`) inside `tmp`.
4. `index.theme` gets one more line, after `Inherits=Adwaita`:
   `# cursor-recolor: <c1> [<c2>]`, the colours lowercased as given (one or
   two). This is the stamp system.sh checks.
5. Swap: if DST exists, `os.rename(DST, old)`; `os.rename(tmp, DST)`;
   `shutil.rmtree(old)`. Between the two renames DST is missing for an
   instant; a kill there leaves no theme (allowed: "the old theme, or none")
   and `old` is cleaned on the next run.
6. The leftover cleanup of step 3 runs before the `try`, so a failed removal
   of a half-removed leftover `old` is never put back as DST. The build of
   steps 3–4 and the swap of step 5 run inside `try`/`except BaseException`
   (so Ctrl-C too): on any failure, `tmp` is removed (`ignore_errors=True`,
   it is the script's own path) and the error is re-raised, so the exit
   status stays non-zero. `old` is renamed back to DST only when this run
   moved DST to `old` (a `moved` flag set right after that rename) and DST
   is missing, i.e. the failure came before `tmp` became DST.

`rmtree` is never called on DST itself any more, only on `DST.tmp` and
`DST.old`.

### system.sh

```bash
cursor_colours="d08a30 a560c0"
cursor_dir=/usr/share/icons/Layan-White-Umbra
if ! grep -qxF "# cursor-recolor: $cursor_colours" "$cursor_dir/index.theme" 2>/dev/null; then
    tmp=$(mktemp -d)
    curl … | tar -xz -C "$tmp"
    # shellcheck disable=SC2086  # two colours, split on purpose
    python3 -I "$here/scripts/cursor-recolor.py" "$tmp"/Layan-cursors-*/dist-white \
        "$cursor_dir" Layan-White-Umbra $cursor_colours
    rm -rf "$tmp"
fi
chmod -R a+rX "$cursor_dir"
```

A missing, partial (pre-change) or differently coloured theme has no matching
stamp, so it is rebuilt. A pre-change partial DST that still has `cursors/`
and `index.theme` (copytree copies Layan's own `index.theme` early) passes the
DST check in step 2 and is replaced. One without them is refused, and
system.sh stops with that error (`set -e`): the user removes it by hand.

### tests/cursor-recolor.sh

Stubbed, offline, no root: builds a tiny source theme in a temp dir
(`cursors/` with one small valid Xcursor file written by an inline
`python3 -c`, plus a symlink alias and an `index.theme`), runs the script with
`python3 -I` against a DST in the temp dir. Exit 0 when every check passes.

## Decisions

- The stamp is a `# cursor-recolor: <colours>` comment line in `index.theme`, written as part of the build, checked by system.sh with `grep -qxF` — decided: propose (delegated: user away)
- The stamp names the colours, so changing system.sh's colours also triggers a rebuild — decided: propose (delegated: user away)
- Build in `DST.tmp` (fixed name, the issue's suggestion), cleaned at start and on failure, rather than a random `mkdtemp` name that could pile up after SIGKILL — decided: propose (delegated: user away)
- Swap with two renames (DST → `DST.old`, `DST.tmp` → DST) and accept the instant with no DST; no `renameat2(RENAME_EXCHANGE)` via ctypes — decided: propose (delegated: user away)
- An existing DST is replaced only when it is a real directory with `cursors/` and `index.theme`; otherwise the script refuses and removes nothing — decided: propose (delegated: user away)
- Validate colours (6 hex digits) and `SRC/cursors` before any filesystem change — decided: propose (delegated: user away)
- Machines installed before this change rebuild Layan-White-Umbra once on their next system.sh run (no stamp yet); accepted rather than trusting stamp-less directories — decided: propose (delegated: user away)
- `chmod -R a+rX` moves out of the `if`, so a kill between the swap and the chmod is fixed on the next run — decided: propose (delegated: user away)
- cursors.sh keeps its `[ -d …/cursors ]` skip test; it benefits from the atomic build without change — decided: propose (delegated: user away)
- Add a stubbed offline check `tests/cursor-recolor.sh` (pattern of `tests/setup-choices.sh`); apply needs `orca-lc test-lock on` to create it — decided: propose (delegated: user away)

## Risks

- A theme directory the user made by hand at the same path without `cursors/`
  or `index.theme` now stops system.sh instead of being silently deleted. That
  is the intended trade.
- A disk that fills during `copytree` fails the build; DST stays as it was.
