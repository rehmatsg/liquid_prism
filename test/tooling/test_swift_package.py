"""Keep the root Swift test package in step with the plugin's sources."""

from pathlib import Path
import re
import unittest

SOURCE = Path(__file__).resolve().parents[2]
PLUGIN = SOURCE / 'ios/liquid_prism/Sources/liquid_prism'


class SwiftPackageTest(unittest.TestCase):
    def test_excludes_exactly_the_flutter_sources(self):
        manifest = (SOURCE / 'Package.swift').read_text()
        self.assertIsNone(re.search(r'\bsources:', manifest))
        block = re.search(r'exclude:\s*\[(.*?)\]', manifest, re.S)
        self.assertIsNotNone(block, 'Package.swift has no exclude list')
        excluded = re.findall(r'"([^"]+)"', block.group(1))
        flutter = {
            path.relative_to(PLUGIN).as_posix()
            for path in PLUGIN.rglob('*.swift')
            if re.search(r'^(?:@preconcurrency\s+)?import Flutter\b', path.read_text(), re.M)
        }
        self.assertTrue(flutter)
        self.assertEqual(len(excluded), len(set(excluded)))
        self.assertEqual(set(excluded), flutter)


if __name__ == '__main__':
    unittest.main()
