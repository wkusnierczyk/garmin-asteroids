#!/usr/bin/env python3
"""Hold the code to where touch may be switched (make check-touch; design/DESIGN.md, 6.6).

`WatchUi.configureTouchEvents` threw in a view's `onHide` on the owner's watch and quit the app (#24).
So: only `source/Touch.mc` calls it, and no `onHide` calls `Touch.set`. Pure Python, no SDK.
"""
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent


def body(code, start):
    """The text of the function whose opening brace is at or after start."""
    i = code.index('{', start)
    depth = 0
    for j in range(i, len(code)):
        depth += {'{': 1, '}': -1}.get(code[j], 0)
        if depth == 0:
            return code[i:j]
    return code[i:]


def main():
    fail = []
    for f in sorted(REPO.glob('*/**/*.mc')) + sorted(REPO.glob('source/*.mc')):
        rel = f.relative_to(REPO).as_posix()
        if '/tests/' in rel:
            continue
        code = re.sub(r'//.*', '', f.read_text(encoding='utf-8'))
        if 'configureTouchEvents' in code and rel != 'source/Touch.mc':
            fail.append(f'{rel} calls configureTouchEvents: only source/Touch.mc may')
        for m in re.finditer(r'function\s+onHide\s*\(', code):
            if 'Touch.' in body(code, m.end()):
                fail.append(f'{rel}: onHide switches touch, which the watch refuses there (#24)')
    for msg in sorted(set(fail)):
        print(f'  FAIL  {msg}')
    print('Touch: ' + ('switched only where the watch allows it.' if not fail else f'{len(set(fail))} problem(s)'))
    return 1 if fail else 0


if __name__ == '__main__':
    sys.exit(main())
