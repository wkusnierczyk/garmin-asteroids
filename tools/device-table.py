#!/usr/bin/env python3
"""Check, or write, the table of supported watches in docs/devices.md (#45).

    python3 tools/device-table.py            (make check-device-table: exits 1 if the table is not current)
    python3 tools/device-table.py --write    (make device-table: rewrite it)

One row per product in manifest.xml, from its device definition: the watch's name, the screen, the
display, the lowest Connect IQ version its part numbers ship, the memory a device app may use, and the
instructions one call may run before the watch stops the app (watchdogCount). The three manifests list
the same products (make check-manifests), so the one table serves every edition. Generated, as the
launcher icon table below it is, so it cannot drift from the manifest: a product added there without
running this fails make check-device-table, in CI too.

The rule for the list (design/DESIGN.md, 3.3) is a round screen, the five buttons, an AMOLED or
ARGB2222 display and Connect IQ 5.2.0 or newer. DENIED names the products that pass it and are left out
on purpose, with the reason: one the manifest lists anyway fails here.

Needs nothing but Python 3 and the device definitions the SDK manager downloads (tools/ci-devices.py
finds them: macOS's, then Linux's, or CIQ_DEVICES).
"""
import importlib.util
import json
import os
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location('ci_devices', REPO / 'tools' / 'ci-devices.py')
ci = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ci)

DOC = REPO / 'docs' / 'devices.md'
# Products that pass the rule and are left out anyway, with the reason (docs/devices.md, Left out).
DENIED = {
    'instinctcrossoveramoled': 'physical hands over the screen',
}
# The label for each screen a listed product may have, by its definition's pixelFormat, or, where it
# names none (the AMOLED ones, in SDK 9.3.0's definitions), by displayType and bitsPerPixel. Any other
# stops the table: the game has a palette for these two only.
DISPLAYS = {'ARGB2222': 'MIP, 64 colours', ('amoled', 16): 'AMOLED'}

BEGIN = '<!-- BEGIN generated device table -- tools/device-table.py; regenerate with: make device-table -->'
END = '<!-- END generated device table -->'


def row(root, product):
    """The product's table row, from its compiler.json and simulator.json."""
    c = ci.definition(root, product)
    with open(os.path.join(root, product, 'simulator.json')) as fh:
        s = json.load(fh)
    name = re.sub(r'\s*[®™]', '', c.get('displayName', product))
    r = c['resolution']
    screen = c.get('pixelFormat') or (c.get('displayType'), c.get('bitsPerPixel'))
    display = DISPLAYS.get(screen)
    if display is None:
        sys.exit(f'{product}: a {screen} screen, which the game has no palette for (DISPLAYS in tools/device-table.py)')
    memory = next(a['memoryLimit'] for a in c['appTypes'] if a['type'] == 'watchApp')
    version = '.'.join(map(str, ci.version(root, product)))
    return (f"| `{product}` | {name} | {r['width']} × {r['height']} | {display} | {version} "
            f"| {memory // 1024} KB | {s.get('watchdogCount', 0):,} |")


def table(root, ids):
    """The table, markers included, as lines; exits naming any undefined product."""
    denied = [f'{p} ({DENIED[p]})' for p in ids if p in DENIED]
    if denied:
        sys.exit('the manifest lists products left out on purpose (DENIED in tools/device-table.py):\n  '
                 + '\n  '.join(denied))
    missing = [p for p in ids if ci.definition(root, p) is None]
    if missing:
        sys.exit(f'the manifest names products with no device definition under\n  {root}\n  {", ".join(missing)}')
    return ([BEGIN, '', '| Product | Watch | Screen | Display | Connect IQ | Memory | Watchdog |',
             '|:--|:--|--:|:--|--:|--:|--:|']
            + [row(root, p) for p in sorted(ids)] + ['', END])


def replaced(text, lines):
    """text with its table replaced by lines; exits if the markers are missing or out of order."""
    old = text.splitlines()
    if BEGIN not in old or END not in old[old.index(BEGIN):]:
        sys.exit(f'{DOC.relative_to(REPO)} needs the lines\n  {BEGIN}\n  {END}\nwhere the table goes')
    b = old.index(BEGIN)
    e = old.index(END, b)
    return '\n'.join(old[:b] + lines + old[e + 1:]) + '\n'


def main(argv):
    write = '--write' in argv[1:]
    text = DOC.read_text(encoding='utf-8')
    want = replaced(text, table(ci.devices_dir(), ci.products(REPO / 'manifest.xml')))
    if want == text:
        print('docs/devices.md: the device table is current.')
        return 0
    if write:
        DOC.write_text(want, encoding='utf-8')
        print('docs/devices.md: the device table written.')
        return 0
    print('docs/devices.md: the device table is not current. Regenerate it with: make device-table', file=sys.stderr)
    return 1


if __name__ == '__main__':
    sys.exit(main(sys.argv))
