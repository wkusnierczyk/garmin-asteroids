"""The launcher icon: the game's ship and two of its rocks, in its own colours, on black.

garmin-graphics-generator draws the icons with render() (make icons): it takes the sizes from the
device definitions. Everything in the picture is ours (design/DESIGN.md, 15.5): the ship is
source/ShipShape.mc's outline, read from there so that the two cannot drift, and the rocks are drawn
as the game draws them, from a seed.

As a script, it draws what that command does not, the store covers, and checks them:

  tools/launcher_icon.py cover    write store/<edition>/graphics/<App>Cover.png
  tools/launcher_icon.py check    check the covers' size, weight and pixels

The covers are the same drawing at the store's 500 x 500 (playbook, reference/graphics.md, Store
imagery), and Premium's carries the family's gold star, Matrix Time's (#189 there); Lite's is
Premium's without it.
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


# The store covers: 500 x 500, as the store's dashboard asks, and at most 300 KB.
COVERS = {
    'lite': ROOT / 'store/lite/graphics/RockitsCover.png',
    'premium': ROOT / 'store/premium/graphics/RockitsPremiumCover.png',
}
COVER_SIZE = 500
COVER_LIMIT = 300 * 1000

# Premium's mark, as fractions of the cover's edge: the family's star, as Heartrate Time draws it,
# smaller (0.11 of the edge, not 0.19), so that its disc clears the ship's nose.
GOLD = (0xFF, 0xC4, 0x2E)
STAR_RADIUS = 0.11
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


def cover(edition):
    """An edition's store cover: the icon at COVER_SIZE, and on Premium's the gold star."""
    image = render(COVER_SIZE)
    if edition == 'premium':
        big = COVER_SIZE * SCALE
        r = big * STAR_RADIUS
        cx, cy = big - r - big * STAR_INSET, r + big * STAR_INSET
        d = r * STAR_DISC
        # Drawn on its own, large, as masks, so the disc and the star are averaged down exactly.
        mask = Image.new('L', (big, big), 0)
        ImageDraw.Draw(mask).ellipse((cx - d, cy - d, cx + d, cy + d), fill=255)
        star = Image.new('L', (big, big), 0)
        ImageDraw.Draw(star).polygon(star_points(cx, cy, r), fill=255)
        mask, star = mask.reduce(SCALE), star.reduce(SCALE)
        image.paste((0, 0, 0), (0, 0, COVER_SIZE, COVER_SIZE), mask)
        image.paste(GOLD, (0, 0, COVER_SIZE, COVER_SIZE), star)
    return image


def write_covers():
    for edition, path in COVERS.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        cover(edition).save(path, optimize=True)
        print(f"  {COVER_SIZE}x{COVER_SIZE}  {path.relative_to(ROOT)}  ({path.stat().st_size} bytes)")


def check():
    """The covers: their size, their weight, and that they hold what cover() draws now (decoded
    pixels, not file bytes, so another platform's zlib does not matter)."""
    problems = 0
    for edition, path in COVERS.items():
        name = path.relative_to(ROOT)
        if not path.is_file():
            print(f"  FAIL  {name} is missing: run make icons")
            problems += 1
            continue
        with Image.open(path) as image:
            size, pixels = image.size, image.convert('RGB').tobytes()
        weight = path.stat().st_size
        checks = (
            (size == (COVER_SIZE, COVER_SIZE), f'is {COVER_SIZE}x{COVER_SIZE} ({size[0]}x{size[1]})'),
            (weight <= COVER_LIMIT, f'is at most {COVER_LIMIT // 1000} KB ({weight} bytes)'),
            (size == (COVER_SIZE, COVER_SIZE) and pixels == cover(edition).tobytes(),
             'is what the renderer draws; else run make icons'),
        )
        for ok, what in checks:
            print(f"  {'OK  ' if ok else 'FAIL'}  {name} {what}")
            problems += not ok
    return 1 if problems else 0


if __name__ == '__main__':
    if sys.argv[1:] == ['cover']:
        write_covers()
    elif sys.argv[1:] == ['check']:
        sys.exit(check())
    else:
        sys.exit(__doc__)
