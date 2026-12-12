"""Relative links in published Markdown, against a throwaway git checkout."""

import contextlib
import importlib.util
import io
from pathlib import Path
import subprocess
import tempfile
import unittest

SOURCE = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location(
    'check_doc_links', SOURCE / 'tool/check_doc_links.py')
check_doc_links = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_doc_links)


class DocLinksTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix='liquid-prism-links-')
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        subprocess.run(['git', 'init', '-q'], cwd=self.root, check=True)
        self.write('.pubignore', '/research/\n/doc/agents/\n')
        self.write('LICENSE', 'license\n')
        self.write('lib/a.dart', '\n')
        self.write('doc/guide.md', '## Setup\n\nSee the [license](../LICENSE).\n')
        self.write('doc/agents/README.md', '[guide](../guide.md)\n')
        self.write('research/spec.md', 'spec\n')
        self.write('.github/notes.md', '[spec](../research/spec.md)\n')

    def write(self, name, text):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def broken(self):
        return check_doc_links.broken_links(self.root)

    def test_accepts_links_inside_the_archive_and_external_ones(self):
        self.write('README.md', '\n'.join([
            '# Top',
            '[Guide](doc/guide.md#setup "Setup") [Library](lib/)',
            '<img src="https://example.com/a.png" /> [Top](#top)',
            '[spec]: <doc/guide.md>',
            '```md',
            '[Spec](research/spec.md)',
            '```',
            'Inline `[Spec](research/spec.md)` code.',
        ]))
        self.assertEqual(self.broken(), [])
        self.assertEqual(check_doc_links.main(self.root), 0)

    def test_reports_links_to_ignored_or_missing_files(self):
        self.write('README.md', '\n'.join([
            '![Spec](research/spec.md)',
            '<img src="doc/agents/README.md" />',
            '[Gone](doc/missing.md)',
            '[Outside](../elsewhere.md)',
        ]))
        self.write('CHANGELOG.md', '[spec]: research/spec.md\n')
        self.assertEqual(self.broken(), [
            ('CHANGELOG.md', 'research/spec.md'),
            ('README.md', 'research/spec.md'),
            ('README.md', 'doc/missing.md'),
            ('README.md', '../elsewhere.md'),
            ('README.md', 'doc/agents/README.md'),
        ])
        errors = io.StringIO()
        with contextlib.redirect_stderr(errors):
            self.assertEqual(check_doc_links.main(self.root), 1)
        self.assertIn('README.md: doc/missing.md is not in the published package',
                      errors.getvalue())

    def test_accepts_fragments_that_name_headings_or_html_anchors(self):
        self.write('doc/guide.md', '\n'.join([
            '# Guide',
            '## Buttons: `PrismButtonStyle`',
            '## Use [links](https://example.com) & more',
            '## Repeat',
            '## Repeat',
            '<a id="custom"></a>',
            '```md',
            '## Fenced',
            '```',
        ]))
        self.write('README.md', '\n'.join([
            '[a](doc/guide.md#buttons-prismbuttonstyle)',
            '[b](doc/guide.md#use-links--more)',
            '[c](doc/guide.md#repeat-1)',
            '[d](doc/guide.md#custom)',
            '[e](lib/a.dart#L1)',
            '[f](https://example.com/page.md#anything)',
        ]))
        self.assertEqual(check_doc_links.missing_anchors(self.root), [])

    def test_reports_fragments_without_a_heading(self):
        self.write('doc/guide.md', '# Guide\n\n[Here](#gone)\n'
                   '```md\n## Fenced\n```\n')
        self.write('README.md', '# Readme\n\n[There](doc/guide.md#fenced)\n')
        self.assertEqual(check_doc_links.missing_anchors(self.root), [
            ('README.md', 'doc/guide.md#fenced'),
            ('doc/guide.md', '#gone'),
        ])
        errors = io.StringIO()
        with contextlib.redirect_stderr(errors):
            self.assertEqual(check_doc_links.main(self.root), 1)
        self.assertIn('doc/guide.md: #gone names no heading or anchor',
                      errors.getvalue())


if __name__ == '__main__':
    unittest.main()
