"""The launcher icon: the game's ship and two of its rocks, in its own colours, on black.

garmin-graphics-generator draws the icons (make icons): it takes the sizes from the device
definitions, and calls render() for Lite's (and the development build's) and render_premium() for
Premium's, which is Lite's with the family's gold star, Matrix Time's (#189 there), so that the two
editions can differ only by the mark. Everything in the picture is ours (design/DESIGN.md, 15.5):
the ship is source/ShipShape.mc's outline, read from there so that the two cannot drift, and the
rocks are drawn as the game draws them, from a seed.

As a script, it draws what that command does not, the store covers, and checks what it does not:

  tools/launcher_icon.py cover    write store/<edition>/graphics/<App>Cover.png
  tools/launcher_icon.py check    check Premium's icons' pixels, and the covers' size, weight
                                  and pixels

The covers are the same drawings at the store's 500 x 500 (playbook, reference/graphics.md, Store
imagery): Premium's with the star, Lite's without it.
"""
import math
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw

SCALE = 8
ROOT = Path(__file__).resolve().parent.parent
SHIP = (0xFF, 0xFF, 0xFF)
ROCK = (0x79, 0xE2, 0xEE)
FLAME = (0xFF, 0xB2, 0x4A)


def hull():
    """The ship's outline as points, the nose up, in units of the hull's radius."""
    code = (Path(__file__).resolve().parent.parent / 'source/ShipShape.mc').read_text()
    body = re.search(r'HULL as Array<Float> = \[(.*?)\]', code, re.S).group(1)
    n = [float(x) for x in re.findall(r'-?\d+\.\d+', body)]
    return list(zip(n[::2], n[1::2]))


def rock(seed, r):
    """A rock's outline, as source/core/Rocks.mc's Outline has it."""
    points = []
    for k in range(11):
        seed = (seed * 1664525 + 1013904223) & 0xFFFFFFFF
        share = 0.72 + ((seed >> 16) & 0xFF) * 0.33 / 255
        a = 2 * math.pi * k / 11
        points.append((math.sin(a) * r * share, -math.cos(a) * r * share))
    return points


def render(size):
    """The icon at size x size pixels."""
    n = size * SCALE
    image = Image.new('RGB', (n, n))
    draw = ImageDraw.Draw(image)
    width = max(SCALE, round(n * 0.05))

    def shape(points, x, y, scale, angle, colour, closed=True):
        c, s = math.cos(angle), math.sin(angle)
        p = [((x + (a * c - b * s) * scale) * n, (y + (a * s + b * c) * scale) * n) for a, b in points]
        if closed:
            p += p[:2]
        draw.line(p, fill=colour, width=width, joint='curve')

    shape(rock(7, 1), 0.28, 0.25, 0.16, 0, ROCK)
    shape(rock(41, 1), 0.85, 0.66, 0.09, 0, ROCK)
    shape([(-0.45, 0.94), (0.45, 0.94)], 0.52, 0.55, 0.31, 0.6, FLAME, closed=False)
    shape(hull(), 0.52, 0.55, 0.31, 0.6, SHIP)
    return image.resize((size, size), Image.LANCZOS)


# Premium's mark, as fractions of the edge: the family's star, as large as Heartrate Time's cover and
# Matrix Time's icons have it. Its disc hides the ship's nose, as it hides part of their pictures: the
# two editions differ only by the star, and a ship moved clear of it would leave Lite's icon
# unbalanced (owner, 2026-12-12, #53).
GOLD = (0xFF, 0xC4, 0x2E)
STAR_RADIUS = 0.19
# From the top and right edges to the star's bounding circle.
STAR_INSET = 0.04
# The inner vertices, as a fraction of the outer radius.
STAR_INNER = 0.45
# The black disc behind the star, as a multiple of its radius.
STAR_DISC = 1.12


def star_points(cx, cy, r):
    """The star's outline: ten points from the top one clockwise, outer and inner by turns."""
    return [(cx + (r if k % 2 == 0 else r * STAR_INNER) * math.cos(-math.pi / 2 + k * math.pi / 5),
             cy + (r if k % 2 == 0 else r * STAR_INNER) * math.sin(-math.pi / 2 + k * math.pi / 5))
            for k in range(10)]


def render_premium(size):
    """Premium's icon at size x size pixels: Lite's, drawn by render(), with the star in the top
    right corner on a black disc."""
    image = render(size)
    big = size * SCALE
    r = big * STAR_RADIUS
    cx, cy = big - r - big * STAR_INSET, r + big * STAR_INSET
    d = r * STAR_DISC
    # Drawn on its own, large, as masks, so the disc and the star are averaged down exactly.
    mask = Image.new('L', (big, big), 0)
    ImageDraw.Draw(mask).ellipse((cx - d, cy - d, cx + d, cy + d), fill=255)
    star = Image.new('L', (big, big), 0)
    ImageDraw.Draw(star).polygon(star_points(cx, cy, r), fill=255)
    mask, star = mask.reduce(SCALE), star.reduce(SCALE)
    image.paste((0, 0, 0), (0, 0, size, size), mask)
    image.paste(GOLD, (0, 0, size, size), star)
    return image


# Premium's launcher icons, as make icons writes them with render_premium: premium/resources-icon-
# <size>/, mapped in premium.jungle, and the fallback.
PREMIUM_ICONS = ROOT / 'premium'
PREMIUM_FALLBACK = ROOT / 'premium/resources-base/drawables/launcher_icon.png'

# The store covers: 500 x 500, as the store's dashboard asks, and at most 300 KB.
COVERS = {
    'lite': ROOT / 'store/lite/graphics/RockitsCover.png',
    'premium': ROOT / 'store/premium/graphics/RockitsPremiumCover.png',
}
COVER_SIZE = 500
COVER_LIMIT = 300 * 1000


def cover(edition):
    """An edition's store cover: its icon at COVER_SIZE."""
    return (render_premium if edition == 'premium' else render)(COVER_SIZE)


def write_covers():
    for edition, path in COVERS.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        cover(edition).save(path, optimize=True)
        print(f"  {COVER_SIZE}x{COVER_SIZE}  {path.relative_to(ROOT)}  ({path.stat().st_size} bytes)")


def read_png(path):
    """(size, RGB bytes) of the image at `path`, or None when there is none: a missing file, or a
    Git LFS pointer in a clone made without LFS."""
    try:
        with Image.open(path) as image:
            return image.size, image.convert('RGB').tobytes()
    except (OSError, ValueError):
        return None


def check():
    """What garmin-graphics-generator icons --check does not check, which is sizes, the mapping and
    the table: that Premium's icons and fallback, and both covers, hold what this file draws now
    (decoded pixels, not file bytes, so another platform's zlib does not matter), and the covers'
    size and weight. Lite's icons are the generator's own render() output."""
    problems = 0

    def report(ok, what):
        nonlocal problems
        print(f"  {'OK  ' if ok else 'FAIL'}  {what}")
        problems += not ok

    unreadable = ' (missing, or not a PNG: an LFS pointer? git lfs pull, or make icons)'
    icons = sorted(PREMIUM_ICONS.glob('resources-icon-*/drawables/launcher_icon.png'))
    report(bool(icons), 'premium/resources-icon-*/ holds icons')
    for path in icons + [PREMIUM_FALLBACK]:
        got = read_png(path)
        ok = got is not None and got[0][0] == got[0][1] and got[1] == render_premium(got[0][0]).tobytes()
        report(ok, f'{path.relative_to(ROOT)} is what render_premium draws'
               + (unreadable if got is None else '; else run make icons'))
    for edition, path in COVERS.items():
        name = path.relative_to(ROOT)
        got = read_png(path)
        if got is None:
            report(False, f'{name} is a cover{unreadable}')
            continue
        size, pixels = got
        report(size == (COVER_SIZE, COVER_SIZE), f'{name} is {COVER_SIZE}x{COVER_SIZE} ({size[0]}x{size[1]})')
        weight = path.stat().st_size
        report(weight <= COVER_LIMIT, f'{name} is at most {COVER_LIMIT // 1000} KB ({weight} bytes)')
        report(size == (COVER_SIZE, COVER_SIZE) and pixels == cover(edition).tobytes(),
               f'{name} is what the renderer draws; else run make icons')
    return 1 if problems else 0


if __name__ == '__main__':
    if sys.argv[1:] == ['cover']:
        write_covers()
    elif sys.argv[1:] == ['check']:
        sys.exit(check())
    else:
        sys.exit(__doc__)
