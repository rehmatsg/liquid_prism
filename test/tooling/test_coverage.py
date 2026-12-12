"""Shard lcov merging and the coverage job summary."""

import contextlib
import importlib.util
import io
from pathlib import Path
import tempfile
import unittest

SOURCE = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('coverage_tool', SOURCE / 'tool/coverage.py')
coverage = importlib.util.module_from_spec(spec)
spec.loader.exec_module(coverage)

SHARD_A = '''SF:lib/src/core/a.dart
DA:1,3
DA:2,0
DA:3,0
LF:3
LH:1
end_of_record
SF:lib/src/menu/m.dart
DA:5,0
end_of_record
'''
SHARD_B = '''SF:lib/src/core/a.dart
DA:2,1
DA:3,0
DA:4,2,checksum
end_of_record
SF:lib/liquid_prism.dart
DA:9,1
end_of_record
'''


class CoverageTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix='liquid-prism-coverage-')
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.a = self.root / 'shard-0.info'
        self.b = self.root / 'shard-1.info'
        self.a.write_text(SHARD_A)
        self.b.write_text(SHARD_B)

    def run_main(self, *argv):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = coverage.main([str(arg) for arg in argv])
        return code, out.getvalue(), err.getvalue()

    def test_a_line_is_covered_when_any_shard_ran_it(self):
        merged = coverage.merge([self.a, self.b])
        self.assertEqual(merged['lib/src/core/a.dart'], {1: 3, 2: 1, 3: 0, 4: 2})
        self.assertEqual(coverage.tally(merged)['core'], (3, 4))
        self.assertEqual(coverage.tally(merged)['menu'], (0, 1))
        self.assertEqual(coverage.tally(merged)['other'], (1, 1))

    def test_areas_follow_lib_src_wherever_the_checkout_lives(self):
        self.assertEqual(coverage.area('lib/src/rendering/glass.dart'), 'rendering')
        self.assertEqual(coverage.area('/work/lib/src/navigation/bar.dart'), 'navigation')
        self.assertEqual(coverage.area('lib/src/testing/prism_testing.dart'), 'testing')
        self.assertEqual(coverage.area('lib/src/support/x.dart'), 'other')
        self.assertEqual(coverage.area('lib/primitives.dart'), 'other')

    def test_summary_lists_every_area_and_the_total(self):
        code, out, err = self.run_main(self.a, self.b)
        self.assertEqual((code, err), (0, ''))
        self.assertIn('**66.7%** of 6 lines (4 covered), merged from 2 shard reports.', out)
        self.assertIn('| `lib/src/core` | 3 | 4 | 75.0% |', out)
        self.assertIn('| `lib/src/theme` | 0 | 0 | n/a |', out)
        self.assertIn('| `lib/src/menu` | 0 | 1 | 0.0% |', out)
        self.assertIn('| `lib/src/testing` | 0 | 0 | n/a |', out)
        self.assertIn('| Other | 1 | 1 | 100.0% |', out)
        self.assertIn('| **Total** | **4** | **6** | **66.7%** |', out)

    def test_other_row_is_omitted_when_empty(self):
        code, out, _ = self.run_main(self.a)
        self.assertEqual(code, 0)
        self.assertIn('merged from 1 shard report.', out)
        self.assertNotIn('Other', out)

    def test_output_is_a_merged_lcov_report(self):
        merged = self.root / 'out' / 'lcov.info'
        self.run_main('--output', merged, self.a, self.b)
        self.assertEqual(coverage.merge([merged]), coverage.merge([self.a, self.b]))
        self.assertIn('SF:lib/src/core/a.dart\nDA:1,3\nDA:2,1\nDA:3,0\nDA:4,2\nLF:4\nLH:3\n'
                      'end_of_record\n', merged.read_text())

    def test_missing_reports_are_skipped_without_failing(self):
        code, out, err = self.run_main(self.root / 'absent.info')
        self.assertEqual(code, 0)
        self.assertIn('No coverage data was found.', out)
        self.assertIn('skipping missing report', err)

    def test_min_coverage_passes_at_or_above_floor(self):
        code, out, err = self.run_main('--min-coverage', '66.6', self.a, self.b)
        self.assertEqual((code, err), (0, ''))
        self.assertIn('**66.7%**', out)

    def test_min_coverage_fails_below_floor_and_on_missing_data(self):
        code, out, err = self.run_main('--min-coverage', '70', self.a, self.b)
        self.assertEqual(code, 1)
        self.assertIn('**66.7%**', out)
        self.assertIn('66.7% is below the 70.0% floor', err)

        code, out, err = self.run_main('--min-coverage', '50', self.root / 'absent.info')
        self.assertEqual(code, 1)
        self.assertIn('No coverage data was found.', out)
        self.assertIn('no coverage data found', err)


if __name__ == '__main__':
    unittest.main()
