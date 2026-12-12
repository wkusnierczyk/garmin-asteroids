#!/usr/bin/env python3
"""Test tools/check-snippets.py, the check that holds docs/how-it-works.md to the code (#57).

Each case writes a made-up repository with one source file and one document, and runs the check's
own functions on it: a verbatim block passes, a uniformly de-indented one passes, and a changed,
reordered, unevenly de-indented, empty or unclosed block, a missing file and a path outside the
repository each fail.

    tools/test-check-snippets.py      (make test-snippets, part of make check)

Pure Python, no SDK.
"""
import importlib.util
import os
import tempfile
import unittest
from pathlib import Path

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('check_snippets', os.path.join(HERE, 'check-snippets.py'))
cs = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cs)

SOURCE = '''class Game {

    function kick() as Void {
        vx += KICK;

        capShip();
    }

}
'''

FENCE = '`' * 3


def doc(path, *lines):
    return '# Doc\n\n<!-- snippet: ' + path + ' -->\n' + FENCE + 'monkey-c\n' + '\n'.join(lines) + '\n' + FENCE + '\n'


class CheckSnippets(unittest.TestCase):

    def run_check(self, text):
        with tempfile.TemporaryDirectory() as d:
            repo = Path(d)
            (repo / 'source').mkdir()
            (repo / 'source/Game.mc').write_text(SOURCE, encoding='utf-8')
            (repo / 'docs').mkdir()
            (repo / 'docs/how.md').write_text(text, encoding='utf-8')
            return cs.check(repo / 'docs/how.md', repo)

    def test_verbatim(self):
        fail, count = self.run_check(doc('source/Game.mc', '    function kick() as Void {', '        vx += KICK;'))
        self.assertEqual((fail, count), ([], 1))

    def test_de_indented_with_a_blank_line_and_trailing_spaces(self):
        fail, _ = self.run_check(doc('source/Game.mc', 'vx += KICK;   ', '', 'capShip();'))
        self.assertEqual(fail, [])

    def test_de_indented_keeping_relative_indent(self):
        fail, _ = self.run_check(doc('source/Game.mc', 'function kick() as Void {', '    vx += KICK;'))
        self.assertEqual(fail, [])

    def test_uneven_indent_fails(self):
        fail, _ = self.run_check(doc('source/Game.mc', 'function kick() as Void {', 'vx += KICK;'))
        self.assertEqual(len(fail), 1)
        self.assertIn('not found', fail[0])

    def test_changed_line_fails(self):
        fail, _ = self.run_check(doc('source/Game.mc', 'vx += KICK * 2;'))
        self.assertIn('vx += KICK * 2;', fail[0])

    def test_left_out_line_fails(self):
        fail, _ = self.run_check(doc('source/Game.mc', 'vx += KICK;', 'capShip();'))
        self.assertEqual(len(fail), 1)

    def test_missing_file_fails(self):
        fail, _ = self.run_check(doc('source/Nope.mc', 'vx += KICK;'))
        self.assertIn('no such file', fail[0])

    def test_outside_the_repository_fails(self):
        fail, _ = self.run_check(doc('../Game.mc', 'vx += KICK;'))
        self.assertIn('not inside the repository', fail[0])

    def test_marker_without_a_block_fails(self):
        fail, _ = self.run_check('<!-- snippet: source/Game.mc -->\nSome prose.\n')
        self.assertIn('no fenced code block', fail[0])

    def test_empty_block_fails(self):
        fail, _ = self.run_check(doc('source/Game.mc', ''))
        self.assertIn('empty', fail[0])

    def test_unclosed_block_fails(self):
        fail, _ = self.run_check('<!-- snippet: source/Game.mc -->\n' + FENCE + '\nvx += KICK;\n')
        self.assertIn('not closed', fail[0])

    def test_unmarked_blocks_are_not_checked(self):
        fail, count = self.run_check('# Doc\n\n' + FENCE + '\nanything at all\n' + FENCE + '\n')
        self.assertEqual((fail, count), ([], 0))


if __name__ == '__main__':
    unittest.main(verbosity=1)
