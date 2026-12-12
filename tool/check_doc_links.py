#!/usr/bin/env python3
"""Fail when a relative link in published Markdown leaves the package archive
or names a heading its target Markdown file does not have.

The archive holds the files git does not ignore, less those `.pubignore` and
pub's dotfile rule leave out. Its Markdown is read on pub.dev and from the pub cache, where a link to a
file outside the archive leads nowhere; point those at the repository with an
absolute URL instead. A `#fragment`, alone or after a Markdown path, must match
a heading's GitHub anchor or an HTML `id`/`name` in that file.
"""
from pathlib import Path, PurePosixPath
import posixpath
import re
import subprocess
import sys
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parents[1]
FENCE = re.compile(r'^ {0,3}(`{3,}|~{3,}).*?^ {0,3}\1[`~]*[ \t]*$', re.M | re.S)
CODE = re.compile(r'(`+).+?\1', re.S)
INLINE = re.compile(r'!?\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+["\'(][^)]*)?\)')
REFERENCE = re.compile(r'^ {0,3}\[[^\]]+\]:\s*<?(\S+?)>?(?:\s|$)', re.M)
HTML = re.compile(r'\b(?:src|href)\s*=\s*["\']([^"\']+)["\']', re.I)
EXTERNAL = re.compile(r'^(?:[a-z][a-z0-9+.-]*:|//|#)', re.I)
URL = re.compile(r'^(?:[a-z][a-z0-9+.-]*:|//)', re.I)
HEADING = re.compile(r'^ {0,3}#{1,6}[ \t]+(.*?)(?:[ \t]+#+)?[ \t]*$', re.M)
HTML_ANCHOR = re.compile(r'<[a-z][^>]*?\b(?:id|name)\s*=\s*["\']([^"\']+)["\']',
                         re.I)
LINK_TEXT = re.compile(r'!?\[([^\]]*)\]\([^)]*\)')
TAG = re.compile(r'<[^>]+>')
SLUG_DROP = re.compile(r'[^\w\- ]')


def git(root, *args):
    result = subprocess.run(['git', *args], cwd=root, check=True,
                            capture_output=True, text=True)
    return [line for line in result.stdout.split('\0') if line]


def published_files(root):
    files = git(root, 'ls-files', '-z', '--cached', '--others',
                '--exclude-standard')
    ignored = set(git(root, 'ls-files', '-z', '--cached', '--others',
                      '--ignored', '--exclude-from=.pubignore'))
    return {
        path for path in files
        if path not in ignored
        and not any(part.startswith('.') for part in PurePosixPath(path).parts)
        and (root / path).is_file()
    }


def targets(text):
    text = CODE.sub('', FENCE.sub('', text))
    for pattern in (INLINE, REFERENCE, HTML):
        yield from (match.group(1) for match in pattern.finditer(text))


def slug(heading):
    text = LINK_TEXT.sub(r'\1', heading)
    text = TAG.sub('', text).replace('`', '').strip().lower()
    return SLUG_DROP.sub('', text).replace(' ', '-')


def anchors(text):
    found = set(HTML_ANCHOR.findall(text))
    seen = {}
    for heading in HEADING.findall(FENCE.sub('', text)):
        base = slug(heading)
        count = seen.get(base, 0)
        seen[base] = count + 1
        found.add(f'{base}-{count}' if count else base)
    return found


def broken_links(root):
    published = published_files(root)
    directories = {str(parent) for path in published
                   for parent in PurePosixPath(path).parents}
    broken = []
    for document in sorted(p for p in published if p.endswith('.md')):
        base = posixpath.dirname(document)
        for target in targets((root / document).read_text()):
            if EXTERNAL.match(target):
                continue
            path = unquote(target.split('#', 1)[0].split('?', 1)[0])
            resolved = posixpath.normpath(posixpath.join(base, path))
            if resolved not in published and resolved not in directories:
                broken.append((document, target))
    return broken


def missing_anchors(root):
    published = published_files(root)
    cache = {}
    missing = []
    for document in sorted(p for p in published if p.endswith('.md')):
        for target in targets((root / document).read_text()):
            if URL.match(target) or '#' not in target:
                continue
            path, fragment = target.split('#', 1)
            path = unquote(path.split('?', 1)[0])
            resolved = posixpath.normpath(posixpath.join(
                posixpath.dirname(document), path)) if path else document
            if not resolved.endswith('.md') or resolved not in published:
                continue
            if resolved not in cache:
                cache[resolved] = anchors((root / resolved).read_text())
            if unquote(fragment) not in cache[resolved]:
                missing.append((document, target))
    return missing


def main(root=ROOT):
    broken = broken_links(root)
    for document, target in broken:
        print(f'{document}: {target} is not in the published package',
              file=sys.stderr)
    missing = missing_anchors(root)
    for document, target in missing:
        print(f'{document}: {target} names no heading or anchor in its target',
              file=sys.stderr)
    return 1 if broken or missing else 0


if __name__ == '__main__':
    sys.exit(main())
