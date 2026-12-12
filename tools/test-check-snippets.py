#!/usr/bin/env python3
"""Test tools/check-snippets.py, the check that holds docs/how-it-works.md to the code (#57).

Each case writes a made-up repository with one source file and one document, and runs the check's
own functions on it: a verbatim block passes, a uniformly de-indented one passes, and a changed,
reordered, unevenly de-indented, empty or unclosed block, a missing file and a path outside the
repository each fail. So do a marker that does not parse and a block of code with no marker; a plain,
text or mermaid block needs none.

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

    def test_unmarked_plain_text_and_mermaid_blocks_pass(self):
        for info in ['', 'text', 'mermaid']:
            fail, count = self.run_check('# Doc\n\n' + FENCE + info + '\nanything at all\n' + FENCE + '\n')
            self.assertEqual((fail, count), ([], 0), info)

    def test_unmarked_code_block_fails(self):
        fail, count = self.run_check('# Doc\n\n' + FENCE + 'monkey-c\nvx += KICK;\n' + FENCE + '\n')
        self.assertEqual(count, 0)
        self.assertIn('monkey-c block without a snippet marker', fail[0])

    def test_marker_that_does_not_parse_fails(self):
        for marker in ['<!-- snippet source/Game.mc -->', '<!-- snippets: source/Game.mc -->',
                       '<!--snippet: source/Game.mc', '<!-- Snippet: two words.mc -->']:
            fail, _ = self.run_check('# Doc\n\n' + marker + '\n' + FENCE + 'text\nvx += KICK;\n' + FENCE + '\n')
            self.assertEqual(len(fail), 1, marker)
            self.assertIn('looks like a snippet marker', fail[0], marker)

    def test_marker_followed_by_another_marker_fails(self):
        fail, count = self.run_check('<!-- snippet: source/Game.mc -->\n' + doc('source/Game.mc', 'vx += KICK;'))
        self.assertEqual(count, 2)
        self.assertIn('no fenced code block', fail[0])

    def test_marker_lines_inside_a_block_are_quoted_text(self):
        fail, count = self.run_check('# Doc\n\n' + FENCE + 'text\n<!-- snippet: nowhere.mc -->\n<!-- snip\n'
                                     + FENCE + '\n')
        self.assertEqual((fail, count), ([], 0))


if __name__ == '__main__':
    unittest.main(verbosity=1)
