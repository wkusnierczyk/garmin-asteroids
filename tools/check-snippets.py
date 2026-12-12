#!/usr/bin/env python3
"""Hold the explainer's code snippets to the code they quote (make check-snippets; #57).

    python3 tools/check-snippets.py [DOC]       (DOC: docs/how-it-works.md by default)

A snippet in DOC is a fenced code block (``` or ~~~, with any info string) whose line before,
blank lines aside, is a marker naming the file it is quoted from, relative to the repository:

    <!-- snippet: source/Game.mc -->

The rule: the block's lines must appear in that file as one contiguous run of lines, in order,
after trailing whitespace is stripped from both. The block may be de-indented uniformly: every
non-blank line of the block may lack the same leading whitespace its line in the file has, and a
blank line in the block matches only a blank line in the file. Nothing else may differ: no line
left out, none added, none reworded, no "..." for elided lines (quote two snippets instead).

A marker with no block after it, an empty or unclosed block, a path outside the repository or
missing, and a block not found in its file are each a failure, named by the marker's line in DOC
and its path. Exit 0 when every snippet matches, 1 otherwise. Pure Python, no SDK.
"""
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
DOC = 'docs/how-it-works.md'
MARKER = re.compile(r'^\s*<!--\s*snippet:\s*(\S+)\s*-->\s*$')
FENCE = re.compile(r'^(\s*)(`{3,}|~{3,})')


def snippets(lines):
    """Each marker's (line number, path, block lines or None, problem or None)."""
    found = []
    i = 0
    while i < len(lines):
        m = MARKER.match(lines[i])
        if not m:
            i += 1
            continue
        at, path = i + 1, m.group(1)
        j = i + 1
        while j < len(lines) and not lines[j].strip():
            j += 1
        fence = FENCE.match(lines[j]) if j < len(lines) else None
        if not fence:
            found.append((at, path, None, 'no fenced code block follows the marker'))
            i = j
            continue
        indent, mark = fence.group(1), fence.group(2)
        close = re.compile(r'^\s*' + re.escape(mark[0]) + '{' + str(len(mark)) + r',}\s*$')
        k = j + 1
        while k < len(lines) and not close.match(lines[k]):
            k += 1
        if k >= len(lines):
            found.append((at, path, None, 'its code block is not closed'))
            break
        # A block inside a list item is indented with its fence: that indent is the document's.
        block = [ln[len(indent):] if ln.startswith(indent) else ln.lstrip() for ln in lines[j + 1:k]]
        found.append((at, path, block, None if any(b.strip() for b in block) else 'its code block is empty'))
        i = k + 1
    return found


def matches_at(block, text, start):
    """Whether block is text[start:start + len(block)], de-indented by one common prefix."""
    prefix = None
    for b, t in zip(block, text[start:start + len(block)]):
        if not b:
            if t:
                return False
            continue
        if not t.endswith(b):
            return False
        lead = t[:len(t) - len(b)]
        if lead.strip():
            return False
        if prefix is None:
            prefix = lead
        elif lead != prefix:
            return False
    return True


def contains(block, text):
    block = [b.rstrip() for b in block]
    text = [t.rstrip() for t in text]
    return any(matches_at(block, text, s) for s in range(len(text) - len(block) + 1))


def check(doc, repo=REPO):
    """The failures, as messages."""
    fail = []
    lines = doc.read_text(encoding='utf-8').splitlines()
    found = snippets(lines)
    for at, path, block, problem in found:
        where = f'{doc.name}:{at} ({path})'
        if problem:
            fail.append(f'{where}: {problem}')
            continue
        source = (repo / path).resolve()
        if Path(path).is_absolute() or repo.resolve() not in source.parents:
            fail.append(f'{where}: the path is not inside the repository')
            continue
        if not source.is_file():
            fail.append(f'{where}: no such file')
            continue
        if not contains(block, source.read_text(encoding='utf-8').splitlines()):
            first = next(b.strip() for b in block if b.strip())
            fail.append(f'{where}: not found in the file as a contiguous run of lines; it starts "{first}"')
    return fail, len(found)


def main(argv):
    doc = Path(argv[1]) if len(argv) > 1 else REPO / DOC
    if not doc.is_file():
        print(f'No such document: {doc}')
        return 1
    fail, count = check(doc)
    for msg in fail:
        print(f'  FAIL  {msg}')
    if fail:
        print(f'Snippets: {len(fail)} of {count} do not match their files. Copy them again, verbatim.')
        return 1
    print(f'Snippets: all {count} in {doc.name} match their files.')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
