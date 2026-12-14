"""Bundled Flutter test shard generation and cleanup."""

import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest import mock

SOURCE = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location(
    'run_test_shard', SOURCE / 'tool/run_test_shard.py'
)
shard_runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(shard_runner)


class RunTestShardTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix='liquid-prism-shard-')
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name).resolve()
        for rel in [
            'a/first_test.dart',
            'a/second_test.dart',
            'b/third_test.dart',
            'b/helper.dart',
            '_shard_bundle_0_test.dart',
        ]:
            path = self.root / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text('void main() {}\n', encoding='utf-8')

    def test_discovers_only_real_test_files_in_sorted_order(self):
        discovered = shard_runner.discover_tests(self.root)
        self.assertEqual(
            [p.relative_to(self.root).as_posix() for p in discovered],
            ['a/first_test.dart', 'a/second_test.dart', 'b/third_test.dart'],
        )

    def test_shards_partition_every_file_exactly_once(self):
        discovered = shard_runner.discover_tests(self.root)
        shard_0 = shard_runner.select_shard(discovered, 0, 2)
        shard_1 = shard_runner.select_shard(discovered, 1, 2)
        self.assertEqual(
            [p.relative_to(self.root).as_posix() for p in shard_0],
            ['a/first_test.dart', 'b/third_test.dart'],
        )
        self.assertEqual(
            [p.relative_to(self.root).as_posix() for p in shard_1],
            ['a/second_test.dart'],
        )

    def test_renders_imports_and_groups(self):
        discovered = shard_runner.discover_tests(self.root)
        code = shard_runner.render_bundle(self.root, discovered[:2])
        self.assertIn("import 'a/first_test.dart' as shard_0;", code)
        self.assertIn("import 'a/second_test.dart' as shard_1;", code)
        self.assertIn("group('a/first_test.dart', shard_0.main);", code)
        self.assertIn("group('a/second_test.dart', shard_1.main);", code)

    def test_main_generates_and_cleans_up_bundle(self):
        observed = {}

        def fake_call(command):
            bundle = Path(command[-1])
            observed['command'] = command
            observed['exists_during_run'] = bundle.exists()
            observed['content'] = bundle.read_text(encoding='utf-8')
            return 0

        with mock.patch.object(shard_runner.subprocess, 'call', side_effect=fake_call):
            code = shard_runner.main([
                '--dir',
                str(self.root),
                '--shard-index',
                '0',
                '--total-shards',
                '2',
                '--timeout',
                '30s',
                '--coverage-path',
                'coverage/shard-0.info',
            ])

        self.assertEqual(code, 0)
        self.assertTrue(observed['exists_during_run'])
        self.assertFalse((self.root / '_shard_bundle_0_test.dart').exists())
        self.assertIn('--coverage', observed['command'])
        self.assertIn('coverage/shard-0.info', observed['command'])
        self.assertIn("import 'a/first_test.dart' as shard_0;", observed['content'])
        self.assertIn("import 'b/third_test.dart' as shard_1;", observed['content'])


if __name__ == '__main__':
    unittest.main()
