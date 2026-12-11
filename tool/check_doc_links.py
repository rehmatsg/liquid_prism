#!/usr/bin/env python3
"""Fail when a relative link in published Markdown leaves the package archive.

The archive holds the files git does not ignore that `.pubignore` and pub's dotfile rule
keep. Its Markdown is read on pub.dev and from the pub cache, where a link to a
file outside the archive leads nowhere; point those at the repository with an
absolute URL instead.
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


def checked_documents(published):
    return sorted(path for path in published if path.endswith('.md'))


def targets(text):
    text = CODE.sub('', FENCE.sub('', text))
    for pattern in (INLINE, REFERENCE, HTML):
        yield from (match.group(1) for match in pattern.finditer(text))


def broken_links(root):
    published = published_files(root)
    directories = {str(parent) for path in published
                   for parent in PurePosixPath(path).parents}
    broken = []
    for document in checked_documents(published):
        base = posixpath.dirname(document)
        for target in targets((root / document).read_text()):
            if EXTERNAL.match(target):
                continue
            path = unquote(target.split('#', 1)[0].split('?', 1)[0])
            resolved = posixpath.normpath(posixpath.join(base, path))
            if resolved not in published and resolved not in directories:
                broken.append((document, target))
    return broken


def main(root=ROOT):
    broken = broken_links(root)
    for document, target in broken:
        print(f'{document}: {target} is not in the published package',
              file=sys.stderr)
    return 1 if broken else 0


if __name__ == '__main__':
    sys.exit(main())
