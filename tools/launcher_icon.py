"""The launcher icon: the game's ship and two of its rocks, in its own colours, on black.

garmin-graphics-generator draws the icons with render() (make icons): it takes the sizes from the
device definitions. Everything in the picture is ours (design/DESIGN.md, 15.5): the ship is
source/ShipShape.mc's outline, read from there so that the two cannot drift, and the rocks are drawn
as the game draws them, from a seed. A draft until the product has its name.
"""
import math
import re
from pathlib import Path

from PIL import Image, ImageDraw

SCALE = 8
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

    shape(rock(7, 1), 0.75, 0.25, 0.17, 0, ROCK)
    shape(rock(41, 1), 0.21, 0.30, 0.10, 0, ROCK)
    shape([(-0.2, 1.1), (0, 1.6), (0.2, 1.1)], 0.43, 0.62, 0.24, 0.6, FLAME, closed=False)
    shape(hull(), 0.43, 0.62, 0.24, 0.6, SHIP)
    return image.resize((size, size), Image.LANCZOS)
