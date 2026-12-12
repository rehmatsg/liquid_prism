#!/usr/bin/env python3
"""Keep the package version in one place and prepare releases.

  release.py check [--tag vX.Y.Z]  pubspec, podspec, README and changelog agree
  release.py bump X.Y.Z            move Unreleased notes under X.Y.Z
  release.py notes X.Y.Z           print that version's changelog notes

pubspec.yaml holds the version. The podspec and the README install snippet
(a pub.dev constraint `liquid_prism: ^X.Y.Z` or a git `ref: vX.Y.Z`) mirror it,
and CHANGELOG.md keeps one `## X.Y.Z` section per release, with pending notes
under `## Unreleased`.

README images load from raw.githubusercontent.com at the `vX.Y.Z` tag, so they
stay the same on GitHub and pub.dev. `check` rejects one pinned to `main` or to
another version, and `bump` moves them with the install snippet. A bumped
README's images resolve once the `vX.Y.Z` tag is pushed.
"""
import argparse
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
SEMVER = r'\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?'
PUBSPEC_VERSION = re.compile(rf'^version:\s*({SEMVER})\s*$', re.M)
PODSPEC_VERSION = re.compile(rf"^(\s*s\.version\s*=\s*)'({SEMVER})'", re.M)
README_PINS = (
    re.compile(rf'^(\s*liquid_prism:\s*[\'"]?\^)({SEMVER})', re.M),
    re.compile(rf'^(\s*ref:\s*v)({SEMVER})', re.M),
)
README_ASSET_PIN = re.compile(
    rf'(https://raw\.githubusercontent\.com/rehmatsg/liquid_prism/v)({SEMVER})(/)')
README_UNPINNED_ASSET = re.compile(
    r'https://raw\.githubusercontent\.com/rehmatsg/liquid_prism/main/')
HEADING = re.compile(r'^## (.+?)\s*$', re.M)


class ReleaseError(Exception):
    pass


def files(root):
    return (root / 'pubspec.yaml', root / 'ios/liquid_prism.podspec',
            root / 'CHANGELOG.md')


def version_of(root):
    pubspec, _, _ = files(root)
    match = PUBSPEC_VERSION.search(pubspec.read_text())
    if not match:
        raise ReleaseError('pubspec.yaml has no semantic version')
    return match.group(1)


def sections(changelog):
    """Changelog headings in order, each with its body."""
    text = changelog.read_text()
    marks = list(HEADING.finditer(text))
    return [(m.group(1), text[m.end():marks[i + 1].start() if i + 1 < len(marks)
                              else len(text)].strip())
            for i, m in enumerate(marks)]


def check(root, tag=None):
    version = version_of(root)
    _, podspec, changelog = files(root)
    match = PODSPEC_VERSION.search(podspec.read_text())
    if not match or match.group(2) != version:
        found = match.group(2) if match else 'none'
        raise ReleaseError(f'podspec version {found} != pubspec {version}')
    check_readme(root / 'README.md', version)
    headings = [name for name, _ in sections(changelog)]
    if version not in headings:
        raise ReleaseError(f'CHANGELOG.md has no "## {version}" section')
    if tag is not None and tag != f'v{version}':
        raise ReleaseError(f'tag {tag} != v{version} from pubspec.yaml')
    return version


def check_readme(readme, version):
    if not readme.exists():
        return
    text = readme.read_text()
    pins = [m.group(2) for pattern in README_PINS for m in pattern.finditer(text)]
    if not pins:
        raise ReleaseError('README.md has no install snippet pinning '
                           '"liquid_prism: ^X.Y.Z" or "ref: vX.Y.Z"')
    if README_UNPINNED_ASSET.search(text):
        raise ReleaseError('README.md has raw.githubusercontent.com URL pinned '
                           'to main instead of a release tag')
    asset_pins = [m.group(2) for m in README_ASSET_PIN.finditer(text)]
    for pin in pins + asset_pins:
        if pin != version:
            raise ReleaseError(f'README.md pins {pin} != {version}')


def key(version):
    core, _, pre = version.partition('-')
    # A pre-release sorts before its release.
    return tuple(int(n) for n in core.split('.')), pre == '', pre


def bump(root, version):
    if not re.fullmatch(SEMVER, version):
        raise ReleaseError(f'{version} is not a semantic version')
    current = check(root)
    if key(version) <= key(current):
        raise ReleaseError(f'{version} is not after {current}')
    pubspec, podspec, changelog = files(root)
    notes = dict(sections(changelog)).get('Unreleased')
    if not notes:
        raise ReleaseError('CHANGELOG.md has no notes under "## Unreleased"')
    changelog.write_text(changelog.read_text().replace(
        '## Unreleased', f'## Unreleased\n\n## {version}', 1))
    pubspec.write_text(PUBSPEC_VERSION.sub(
        f'version: {version}', pubspec.read_text(), count=1))
    podspec.write_text(PODSPEC_VERSION.sub(
        rf"\g<1>'{version}'", podspec.read_text(), count=1))
    readme = root / 'README.md'
    if readme.exists():
        text = readme.read_text()
        for pattern in README_PINS:
            text = pattern.sub(rf'\g<1>{version}', text)
        text = README_ASSET_PIN.sub(rf'\g<1>{version}\g<3>', text)
        readme.write_text(text)
    return check(root)


def notes(root, version):
    body = dict(sections(files(root)[2])).get(version)
    if body is None:
        raise ReleaseError(f'CHANGELOG.md has no "## {version}" section')
    return body


def main(argv=None, root=ROOT):
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    commands = parser.add_subparsers(dest='command', required=True)
    commands.add_parser('check').add_argument('--tag')
    commands.add_parser('bump').add_argument('version')
    commands.add_parser('notes').add_argument('version')
    args = parser.parse_args(argv)
    try:
        if args.command == 'check':
            print(check(root, args.tag))
        elif args.command == 'bump':
            print(bump(root, args.version))
        else:
            print(notes(root, args.version))
    except ReleaseError as error:
        print(f'release: {error}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
