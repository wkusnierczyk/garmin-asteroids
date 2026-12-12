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
BEGIN = '<!-- BEGIN generated device table -- tools/device-table.py; regenerate with: make device-table -->'
END = '<!-- END generated device table -->'


def row(root, product):
    """The product's table row, from its compiler.json and simulator.json."""
    c = ci.definition(root, product)
    with open(os.path.join(root, product, 'simulator.json')) as fh:
        s = json.load(fh)
    name = re.sub(r'\s*[®™]', '', c.get('displayName', product))
    r = c['resolution']
    display = 'AMOLED' if c['displayType'] == 'amoled' else 'MIP, 64 colours'
    memory = next(a['memoryLimit'] for a in c['appTypes'] if a['type'] == 'watchApp')
    version = '.'.join(map(str, ci.version(root, product)))
    return (f"| `{product}` | {name} | {r['width']} × {r['height']} | {display} | {version} "
            f"| {memory // 1024} KB | {s.get('watchdogCount', 0):,} |")


def table(root, ids):
    """The table, markers included, as lines; exits naming any undefined product."""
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
