#!/usr/bin/env python3
"""Make a recoloured copy of an Xcursor theme.

    cursor-recolor.py SRC_DIR DST_DIR NAME COLOUR [COLOUR2]

Every coloured (saturated) pixel takes COLOUR, keeping its relative brightness; white,
grey and black pixels (borders, shadows) stay as they are. With COLOUR2 the colour is a
diagonal gradient across each cursor's drawn shape: COLOUR at the top-left (the arrow's
tip), COLOUR2 at the bottom-right. Colours are hex, without '#'.

The build is atomic: the theme is written whole to DST_DIR.tmp, and only then
swapped in (DST_DIR moves to DST_DIR.old, DST_DIR.tmp becomes DST_DIR, DST_DIR.old
is removed). A failed or killed run leaves the old theme, or none, never a partial
one. An existing DST_DIR is replaced only when it is a cursor theme directory
(cursors/ and index.theme); anything else is refused and left alone. index.theme
ends with the stamp '# cursor-recolor: COLOUR [COLOUR2]' (lowercase), which
system.sh checks to tell a complete theme in the wanted colours.

user.sh uses it to build the default cursor, Layan-White-Umbra: Layan's white variant
(github.com/vinceliuice/Layan-cursors, GPL-3.0) with its outline in Umbra amber → lilac.
"""
import colorsys
import os
import re
import shutil
import struct
import sys

IMAGE = 0xfffd0002   # Xcursor chunk type of an image
MIN_SAT = 0.25       # below this a pixel counts as white/grey/black and is left alone
SRC_VALUE = 0.85     # typical brightness of Layan's colour: maps to the target's own
# index.theme's last line is STAMP + the colours, lowercase, space-separated. It is a
# contract (openspec/changes/cursor-recolor-atomic/design.md): system.sh and
# tests/cursor-recolor.sh match the same literal.
STAMP = '# cursor-recolor: '


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def saturation(b, g, r, a):
    # pixels are premultiplied ARGB, stored as little-endian B G R A
    return colorsys.rgb_to_hsv(min(r / a, 1), min(g / a, 1), min(b / a, 1))[1]


def recolor(data, c1, c2):
    d = bytearray(data)
    count = struct.unpack('<I', d[12:16])[0]
    for i in range(count):
        kind, _, pos = struct.unpack('<III', d[16 + i * 12:28 + i * 12])
        if kind != IMAGE:
            continue
        w, h = struct.unpack('<II', d[pos + 16:pos + 24])
        px = pos + 36
        # extent of the coloured pixels, so the gradient spans the drawn shape
        xs, ys = [], []
        for k in range(w * h):
            b, g, r, a = d[px + k * 4:px + k * 4 + 4]
            if a and saturation(b, g, r, a) >= MIN_SAT:
                xs.append(k % w)
                ys.append(k // w)
        if not xs:
            continue
        x0, y0 = min(xs), min(ys)
        span = max(1, (max(xs) - x0) + (max(ys) - y0))
        for k in range(w * h):
            o = px + k * 4
            b, g, r, a = d[o:o + 4]
            if not a:
                continue
            _, s, v = colorsys.rgb_to_hsv(min(r / a, 1), min(g / a, 1), min(b / a, 1))
            if s < MIN_SAT:
                continue
            f = min(1, max(0, ((k % w - x0) + (k // w - y0)) / span))
            th, ts, tv = colorsys.rgb_to_hsv(*(c1[j] + (c2[j] - c1[j]) * f for j in range(3)))
            nr, ng, nb = colorsys.hsv_to_rgb(th, ts * min(1, s / 0.6), min(1, tv * v / SRC_VALUE))
            d[o:o + 3] = bytes(round(c * a) for c in (nb, ng, nr))
    return bytes(d)


def build(src, out, name, colours):
    """Write the whole recoloured theme to OUT, which must not exist. COLOURS are the
    one or two hex colours as given."""
    c1 = rgb(colours[0])
    c2 = rgb(colours[1]) if len(colours) == 2 else c1
    shutil.copytree(src, out, symlinks=True)   # the aliases are symlinks: keep them
    cursors = os.path.join(out, 'cursors')
    for f in os.listdir(cursors):
        p = os.path.join(cursors, f)
        if os.path.islink(p) or not os.path.isfile(p):
            continue
        with open(p, 'rb') as fh:
            data = fh.read()
        if data[:4] == b'Xcur':
            with open(p, 'wb') as fh:
                fh.write(recolor(data, c1, c2))
    # Names Layan does not ship but draws under another name: link them, so these
    # cursors (resize ↕/↔ above all) keep Layan's look instead of falling to Adwaita.
    aliases = {
        'ns-resize': 'size_ver', 'ew-resize': 'size_hor', 'all-resize': 'size_all',
        'bd_double_arrow': 'nwse-resize', 'fd_double_arrow': 'nesw-resize',
        'cross_reverse': 'crosshair', 'diamond_cross': 'crosshair', 'tcross': 'crosshair',
        'dnd-ask': 'context-menu', 'top_left_arrow': 'default', 'X_cursor': 'x-cursor',
    }
    for alias, target in aliases.items():
        p = os.path.join(cursors, alias)
        if not os.path.lexists(p) and os.path.exists(os.path.join(cursors, target)):
            os.symlink(target, p)
    # Adwaita as fallback for any cursor name the theme does not draw
    with open(os.path.join(out, 'index.theme'), 'w') as fh:
        fh.write(f'[Icon Theme]\nName={name}\nComment={name} cursor theme\nInherits=Adwaita\n')
        # the stamp system.sh checks: this theme is complete and built with these colours
        fh.write(STAMP + ' '.join(c.lower() for c in colours) + '\n')
    cursor_theme = os.path.join(out, 'cursor.theme')
    if os.path.exists(cursor_theme):
        os.remove(cursor_theme)


def parse_args(argv):
    """Check every argument before the filesystem is touched; return SRC, DST, NAME, colours."""
    if len(argv) not in (5, 6):
        sys.exit(__doc__)
    src, dst, name = argv[1:4]
    colours = argv[4:]
    for c in colours:
        if not re.fullmatch(r'[0-9a-fA-F]{6}', c):
            sys.exit(f'cursor-recolor: bad colour {c!r}: want 6 hex digits, without #')
    if not os.path.isdir(os.path.join(src, 'cursors')):
        sys.exit(f'cursor-recolor: {src}: no cursors/ directory, not a cursor theme')
    return src, os.path.abspath(dst).rstrip('/'), name, colours


def is_theme_dir(p):
    """A real directory (not a symlink) holding cursors/ and index.theme."""
    return (not os.path.islink(p) and os.path.isdir(os.path.join(p, 'cursors'))
            and os.path.isfile(os.path.join(p, 'index.theme')))


def refuse_non_theme(dst):
    """An existing DST is replaced only when it is a cursor theme: never remove anything else."""
    if os.path.lexists(dst) and not is_theme_dir(dst):
        sys.exit(f'cursor-recolor: {dst} exists and is not a cursor theme directory '
                 '(cursors/ and index.theme): not replacing it')


def remove(p):
    """Remove P, a directory tree or anything else, if it exists."""
    if not os.path.lexists(p):
        return
    if os.path.isdir(p) and not os.path.islink(p):
        shutil.rmtree(p)
    else:
        os.remove(p)


def clear_leftovers(tmp, old):
    """Remove the leftovers of a killed run: this script's own names. Called before
    build_and_swap's try, so a failed cleanup of a half-removed DST.old is never put
    back as DST."""
    for p in (tmp, old):
        remove(p)


def build_and_swap(src, dst, name, colours, tmp, old):
    """Build the theme in TMP, then swap it in as DST; on any failure, Ctrl-C included,
    drop TMP, put DST back if this run moved it aside, and re-raise."""
    moved = False   # DST was moved to DST.old by this run
    try:
        build(src, tmp, name, colours)
        # Swap. rename() cannot replace a non-empty directory, so DST steps aside first;
        # a kill between the two renames leaves no theme, and DST.old goes next run.
        if os.path.lexists(dst):
            os.rename(dst, old)
            moved = True
        os.rename(tmp, dst)
        shutil.rmtree(old, ignore_errors=True)
    except BaseException:
        shutil.rmtree(tmp, ignore_errors=True)
        if moved and not os.path.lexists(dst):
            os.rename(old, dst)
        raise


def main():
    src, dst, name, colours = parse_args(sys.argv)
    refuse_non_theme(dst)
    tmp, old = dst + '.tmp', dst + '.old'
    clear_leftovers(tmp, old)
    build_and_swap(src, dst, name, colours, tmp, old)


if __name__ == '__main__':
    main()
