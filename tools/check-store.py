#!/usr/bin/env python3
"""Check that no store build holds anything of another build's (make check-store, make check-bundle).

    python3 tools/check-store.py <lite.prg> <premium.prg> <dev.prg>
    python3 tools/check-store.py --bundle <bundle.iq> <lite.prg> <premium.prg> <dev.prg>

Reads every string of four characters or more in dev/source (but the tests) and looks for each in
the release .prg of both store editions; then the same for premium/source in Lite's. The build that
should hold them is the control. A string it lacks proves nothing and is left out; a tree of whose
strings it has too few (LEAST) fails the check, since the search would then prove nothing at all.
Premium keeps almost no text of its own: make check-lite is what holds its code out of Lite.
A .prg keeps a string as 0x01, its length in two bytes, the text and a zero, and that whole record is
what is searched for, so that a short one cannot match by chance.

With --bundle, the store edition searched is the bundle's instead: every .prg in the signed .iq that
make export wrote, the very file that goes to the store (release.yml, #8). The three .prg files are
still needed, as the controls. The bundle's name must be one make export gives a store edition,
<app>-<version>.iq, the version the one inside it, and the application id inside it that edition's
manifest's: the name is what the
owner picks the file to upload by, and an upload publishes at once. An .iq is a 7-zip archive, which
Python cannot read: libarchive's tar can, which is macOS's tar and bsdtar on Linux (apt-get install
libarchive-tools); GNU tar cannot.
"""
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from manifest_id import application_id, normal

REPO = Path(__file__).resolve().parent.parent
LEAST = {'dev': 10, 'premium': 1}
# The store editions: the name make export gives each bundle (APP_<edition> in the Makefile) and
# the manifest whose id it carries. Never the development build, which is never exported.
BUNDLES = {'Lite': ('Rockits', 'manifest.xml'), 'Premium': ('RockitsPremium', 'manifest-premium.xml')}
BUNDLE_NAME = re.compile(r'^(\w+)-(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)\.iq$')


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


def bundle(path):
    """(edition, {label: bytes} for each .prg in it) of the bundle at `path`; exits on a bundle that
    cannot be read, is misnamed, or carries an id no store edition's manifest has."""
    name = Path(path).name
    found = BUNDLE_NAME.match(name)
    names = ', '.join(f'{app}-<version>.iq' for app, _ in BUNDLES.values())
    edition = next((e for e, (app, _) in BUNDLES.items() if found and found.group(1) == app), None)
    if edition is None:
        sys.exit(f'  FAIL  {path} is not named as make export names a store bundle: {names}')
    tar = shutil.which('bsdtar') or shutil.which('tar')
    if not tar:
        sys.exit('  FAIL  no tar to open the bundle with: install libarchive-tools (bsdtar)')
    with tempfile.TemporaryDirectory() as directory:
        done = subprocess.run([tar, '-xf', path, '-C', directory], capture_output=True, text=True, check=False)
        manifest = Path(directory) / 'manifest.xml'
        if done.returncode != 0 or not manifest.is_file():
            sys.exit(f'  FAIL  cannot open {path} as a bundle (bsdtar, not GNU tar): {done.stderr.strip()}')
        text = manifest.read_text(encoding='utf-8')
        carried = application_id(text)
        version = re.search(r'<iq:application\b[^>]*\bversion="([^"]+)"', text)
        named = '.'.join(found.group(2, 3, 4))
        if not version or version.group(1) != named:
            sys.exit(f'  FAIL  {name} is named as version {named} but holds '
                     f'{version.group(1) if version else "no version"}')
        own = application_id((REPO / BUNDLES[edition][1]).read_text(encoding='utf-8'))
        if not carried or normal(carried) != normal(own):
            sys.exit(f'  FAIL  {name} is named as {edition}\'s bundle but carries id {carried}, '
                     f'not {BUNDLES[edition][1]}\'s {own}')
        prgs = {f'{edition} {p.relative_to(directory)}': p.read_bytes()
                for p in sorted(Path(directory).rglob('*.prg'))}
    if not prgs:
        sys.exit(f'  FAIL  {path} holds no .prg')
    print(f'  OK    {name} is {edition}\'s bundle, with {len(prgs)} .prg')
    return edition, prgs


def main(argv):
    arguments = argv[1:]
    edition, prgs = None, None
    if arguments[:1] == ['--bundle'] and len(arguments) == 5:
        edition, prgs = bundle(arguments[1])
        arguments = arguments[2:]
    if len(arguments) != 3:
        sys.exit(__doc__)
    lite, premium, dev = (Path(p).read_bytes() for p in arguments)
    if edition is None:
        searched = {'dev': {'Lite': lite, 'Premium': premium}, 'premium': {'Lite': lite}}
    else:
        searched = {'dev': prgs, 'premium': prgs if edition == 'Lite' else {}}
    shared = set()
    for f in (REPO / 'source').rglob('*.mc'):
        shared.update(re.findall(r'"((?:[^"\\]|\\.)*)"', f.read_text(encoding='utf-8')))
    status = 0
    for tree, control in (('dev', dev), ('premium', premium)):
        wanted = sorted(strings(tree) - shared)
        seen = [s for s in wanted if holds(control, s)]
        if len(seen) < LEAST[tree]:
            print(f'  FAIL  only {len(seen)} of {tree}/\'s {len(wanted)} strings are in its own build: the search is broken')
            status = 1
        for name, prg in searched[tree].items():
            leaked = [s for s in seen if holds(prg, s)]
            print(f"  {'FAIL' if leaked else 'OK  '}  {name} holds {len(leaked)} of the {len(seen)} strings of {tree}/"
                  + (': ' + ', '.join(map(repr, leaked)) if leaked else ''))
            status = status or bool(leaked)
    return int(status)


if __name__ == '__main__':
    sys.exit(main(sys.argv))
