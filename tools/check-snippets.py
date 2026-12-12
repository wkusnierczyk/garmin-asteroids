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

Every block of code must be a snippet. A fenced block without a marker is allowed only with no info
string, or with the info string text or mermaid: diagrams and formulas, which quote no file. A block
in any other language without a marker fails, so a quote cannot go unchecked by leaving its marker
out.

These fail, each named by its line in DOC: a line that looks like a marker (<!-- snip...) but does not
parse as one; a marker with no block after it; an empty or unclosed block; a path outside the
repository or missing; a block not found in its file; an unmarked block in a programming language.
Exit 0 when all is well, 1 otherwise. Pure Python, no SDK.
"""
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
DOC = 'docs/how-it-works.md'
MARKER = re.compile(r'^\s*<!--\s*snippet:\s*(\S+)\s*-->\s*$')
LOOKS_LIKE_MARKER = re.compile(r'<!--\s*snip', re.IGNORECASE)
FENCE = re.compile(r'^(\s*)(`{3,}|~{3,})(.*)$')
# What a block without a marker may be: plain, or a diagram.
UNMARKED = {'', 'text', 'mermaid'}
NO_BLOCK = 'no fenced code block follows the marker'


def blocks(lines):
    """Each marker and each fenced block, in order, as (kind, line, path, info, block, problem).

    kind is 'snippet' for a marker and its block, 'block' for a block without a marker, and 'bad'
    for a line that looks like a marker but does not parse. The lines inside a block are skipped.
    """
    found = []
    marker = None
    i = 0
    while i < len(lines):
        line = lines[i]
        m = MARKER.match(line)
        if m:
            if marker:
                found.append(('snippet', marker[0], marker[1], None, None, NO_BLOCK))
            marker = (i + 1, m.group(1))
            i += 1
            continue
        if LOOKS_LIKE_MARKER.search(line):
            found.append(('bad', i + 1, None, None, None,
                          'looks like a snippet marker but is not "<!-- snippet: PATH -->"'))
            i += 1
            continue
        fence = FENCE.match(line)
        if not fence:
            if line.strip() and marker:
                found.append(('snippet', marker[0], marker[1], None, None, NO_BLOCK))
                marker = None
            i += 1
            continue
        indent, mark, info = fence.group(1), fence.group(2), fence.group(3).strip()
        close = re.compile(r'^\s*' + re.escape(mark[0]) + '{' + str(len(mark)) + r',}\s*$')
        k = i + 1
        while k < len(lines) and not close.match(lines[k]):
            k += 1
        kind, at, path = ('snippet', marker[0], marker[1]) if marker else ('block', i + 1, None)
        marker = None
        if k >= len(lines):
            found.append((kind, at, path, info, None, 'its code block is not closed'))
            break
        # A block inside a list item is indented with its fence: that indent is the document's.
        block = [ln[len(indent):] if ln.startswith(indent) else ln.lstrip() for ln in lines[i + 1:k]]
        empty = kind == 'snippet' and not any(b.strip() for b in block)
        found.append((kind, at, path, info, block, 'its code block is empty' if empty else None))
        i = k + 1
    if marker:
        found.append(('snippet', marker[0], marker[1], None, None, NO_BLOCK))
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
    """The failures, as messages, and the number of snippets."""
    fail = []
    found = blocks(doc.read_text(encoding='utf-8').splitlines())
    for kind, at, path, info, block, problem in found:
        if kind != 'snippet':
            lang = info.split()[0].lower() if info else ''
            if problem:
                fail.append(f'{doc.name}:{at}: {problem}')
            elif kind == 'block' and lang not in UNMARKED:
                fail.append(f'{doc.name}:{at}: a {lang} block without a snippet marker: name the file it '
                            f'quotes, or make it a text or mermaid block if it quotes none')
            continue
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
    return fail, sum(1 for f in found if f[0] == 'snippet')


def main(argv):
    doc = Path(argv[1]) if len(argv) > 1 else REPO / DOC
    if not doc.is_file():
        print(f'No such document: {doc}')
        return 1
    fail, count = check(doc)
    for msg in fail:
        print(f'  FAIL  {msg}')
    if fail:
        print(f'Snippets: {len(fail)} problem(s) in {doc.name}, which quotes {count}. Copy a snippet again, '
              f'verbatim, from its file.')
        return 1
    print(f'Snippets: all {count} in {doc.name} match their files, and every block of code is one.')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
