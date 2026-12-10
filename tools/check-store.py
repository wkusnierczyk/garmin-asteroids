#!/usr/bin/env python3
"""Check that no store build holds anything of another build's (make check-store).

    python3 tools/check-store.py <lite.prg> <premium.prg> <dev.prg>

Reads every string of four characters or more in dev/source (but the tests) and looks for each in
the release .prg of both store editions; then the same for premium/source in Lite's. The build that
should hold them is the control. A string it lacks proves nothing and is left out; a tree of whose
strings it has too few (LEAST) fails the check, since the search would then prove nothing at all.
Premium keeps almost no text of its own: make check-lite is what holds its code out of Lite.
A .prg keeps a string as 0x01, its length in two bytes, the text and a zero, and that whole record is
what is searched for, so that a short one cannot match by chance.
"""
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
LEAST = {'dev': 10, 'premium': 1}


def strings(tree):
    found = set()
    for f in sorted((REPO / tree / 'source').rglob('*.mc')):
        if 'tests' in f.parts:
            continue
        code = re.sub(r'//.*', '', f.read_text(encoding='utf-8'))
        found.update(s for s in re.findall(r'"((?:[^"\\]|\\.)*)"', code) if len(s) >= 4 and '\\' not in s)
    return found


def holds(prg, s):
    b = s.encode()
    return b'\x01' + len(b).to_bytes(2, 'big') + b + b'\x00' in prg


def main(argv):
    if len(argv) != 4:
        sys.exit(__doc__)
    lite, premium, dev = (Path(p).read_bytes() for p in argv[1:])
    shared = set()
    for f in (REPO / 'source').rglob('*.mc'):
        shared.update(re.findall(r'"((?:[^"\\]|\\.)*)"', f.read_text(encoding='utf-8')))
    status = 0
    for tree, control, stores in (('dev', dev, {'Lite': lite, 'Premium': premium}),
                                  ('premium', premium, {'Lite': lite})):
        wanted = sorted(strings(tree) - shared)
        seen = [s for s in wanted if holds(control, s)]
        if len(seen) < LEAST[tree]:
            print(f'  FAIL  only {len(seen)} of {tree}/\'s {len(wanted)} strings are in its own build: the search is broken')
            status = 1
        for name, prg in stores.items():
            leaked = [s for s in seen if holds(prg, s)]
            print(f"  {'FAIL' if leaked else 'OK  '}  {name} holds {len(leaked)} of the {len(seen)} strings of {tree}/"
                  + (': ' + ', '.join(map(repr, leaked)) if leaked else ''))
            status = status or bool(leaked)
    return int(status)


if __name__ == '__main__':
    sys.exit(main(sys.argv))
