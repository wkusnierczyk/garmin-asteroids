#!/usr/bin/env python3
"""Check the three manifests against each other and against their pinned ids.

manifest.xml is Lite's, manifest-premium.xml Premium's, manifest-dev.xml the development build's.
Each build's jungle names one, because monkeyc will not set project.manifest twice in one build, so
the product list, the API level and the rest exist three times. This is the check that the copies
have not drifted:

  - each manifest carries the application id PINNED here. The store and the watch know an app by
    that id alone, so an id swapped between the editions would publish the paid edition under the
    free listing. A check that read the expected ids from the manifests could not see it
    (wkusnierczyk/garmin-heartrate-time#127);
  - the versions may differ: each edition gets a new version on its own terms;
  - the permissions are exactly PERMITTED's (design/DESIGN.md, 17.3): Lite asks for none;
  - nothing else may differ.

manifest.xml is the one to edit first; copy the change across. Pure Python, no SDK.
"""
import difflib
import re
import sys

from manifest_id import application_id

LITE = 'manifest.xml'
PINNED = {
    LITE: '5b93ddad-324c-4472-ab35-c2671d6b6a62',
    'manifest-premium.xml': 'e5d6f580-0436-4757-87df-65ce13c38d81',
    'manifest-dev.xml': 'a3f6a552-41ba-4f9d-a42a-c27b12222dea',
}
PERMITTED = {LITE: [], 'manifest-premium.xml': ['Sensor'], 'manifest-dev.xml': ['Sensor']}
JUNGLES = {'lite.jungle': LITE, 'premium.jungle': 'manifest-premium.xml', 'dev.jungle': 'manifest-dev.xml'}

fail = []


def ok(cond, msg):
    print(f"  {'OK  ' if cond else 'FAIL'}  {msg}")
    if not cond:
        fail.append(msg)


def shared(text):
    """The manifest with its application's id and version, and its permissions, blanked out."""
    tag = re.search(r'<iq:application\b[^>]*>', text)
    if not tag:
        sys.exit('no <iq:application> element')
    blanked = re.sub(r'''(\s(?:id|version)\s*=\s*)(?:"[^"]*"|'[^']*')''', r'\g<1>""', tag.group(0))
    text = text.replace(tag.group(0), blanked)
    return re.sub(r'<iq:permissions\s*/>|<iq:permissions>.*?</iq:permissions>', '<iq:permissions/>', text, flags=re.S)


texts = {path: open(path, encoding='utf-8').read() for path in PINNED}

print("\nMANIFESTS")
for path, want in PINNED.items():
    got = application_id(texts[path])
    ok(got == want, f"{path} must carry its pinned application id {want}" + ('' if got == want else f", not {got}"))
    # Every mention counts, so a form this cannot read fails rather than passes.
    asked = re.findall(r'<iq:uses-permission id="([^"]+)"/>', texts[path])
    mentions = texts[path].count('uses-permission')
    ok(asked == PERMITTED[path] and mentions == len(asked),
       f"{path} must ask for exactly {PERMITTED[path] or 'no permission'}")
for jungle, manifest in JUNGLES.items():
    named = re.findall(r'^\s*project\.manifest\s*=\s*(\S+)', open(jungle, encoding='utf-8').read(), re.M)
    ok(named == [manifest], f"{jungle} must name {manifest}" + ('' if named == [manifest] else f", not {named}"))

lite = shared(texts[LITE])
for path in PINNED:
    other = shared(texts[path])
    if path == LITE:
        continue
    ok(lite == other, f"{path} must match {LITE} in everything but id, version and permissions")
    if lite != other:
        sys.stdout.writelines(difflib.unified_diff(
            lite.splitlines(keepends=True), other.splitlines(keepends=True), fromfile=LITE, tofile=path))

print(f"\n{'ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'}\n")
sys.exit(1 if fail else 0)
