#!/usr/bin/env python3
"""Enforces docs/Screenshot-Guidelines.md: a screenshot in docs/assets must be built by scripts/stitch-screenshots.py.

That script writes a PNG tEXt chunk "CYLScreenshot" holding the image's header and footer. An image passes when the
chunk is there, its header has "Purpose:" and its footer has "Result:".

    python3 scripts/check-screenshot-labels.py            # every image added or changed since 2026-11-18 (history)
    python3 scripts/check-screenshot-labels.py --staged   # only the images staged for this commit (pre-commit hook)

Images added before the check by other sessions and not yet relabeled are listed, one path per line, in
docs/assets/.screenshot-labels-pending: they are reported but do not fail the history mode. A pending image that is
staged again must be relabeled (staged mode ignores the list). The style reference itself is exempt.
Exit status: 0 when every checked image passes, 1 otherwise.
"""
import argparse
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CUTOFF = '2026-11-18'
KEY = b'tEXtCYLScreenshot\x00'
IMAGE_SUFFIXES = ('.png', '.jpg', '.jpeg', '.gif', '.webp')
PENDING_FILE = os.path.join(ROOT, 'docs', 'assets', '.screenshot-labels-pending')
EXEMPT = {'docs/assets/screenshot-guidelines-reference-example.png'}
# [EN] Files named on the command line must be inside these folders (this repository and the temporary folders) and
#      have plain characters only, as in scripts/stitch-screenshots.py. [CN] 命令行指定的文件必须位于这些目录内且只含普通字符，与 scripts/stitch-screenshots.py 相同。
ALLOWED_FOLDERS = tuple(dict.fromkeys(os.path.realpath(folder) for folder in (ROOT, tempfile.gettempdir())))
SAFE_PATH = re.compile(r'/[A-Za-z0-9._@+ /-]*')
# [EN] New screenshots live in ChenYilong/ChenYilong, folder CYLTabBarController/docs/assets (issue 826). docs/assets must not grow past this.
# [CN] 新截图放在 ChenYilong/ChenYilong 的 CYLTabBarController/docs/assets 文件夹（issue 826）。docs/assets 不得超过此大小。
SIZE_BUDGET = 20_000_000


def tracked_size():
    """The bytes of the docs/assets files in the index."""
    # [EN] UNVERIFIED (written 2026-12-06, never run): a submodule entry (mode 160000) has no object here. [CN] 未验证（2026-12-06 编写，未运行）：子模块条目（mode 160000）在此没有对象。
    ids = [line.split()[1] for line in git('ls-files', '-s', '--', 'docs/assets').split('\n') if line and not line.startswith('160000')]
    sizes = subprocess.run(['git', '-C', ROOT, 'cat-file', '--batch-check=%(objectsize)'], input='\n'.join(ids),
                           capture_output=True, text=True, check=True).stdout
    return sum(int(line) for line in sizes.split() if line.isdigit())


def git(*args):
    return subprocess.run(['git', '-C', ROOT, *args], capture_output=True, text=True, check=True).stdout


def is_image(path):
    return path.startswith('docs/assets/') and path.lower().endswith(IMAGE_SUFFIXES)


def staged_images():
    names = git('diff', '--cached', '--name-only', '--diff-filter=AM').split('\n')
    return sorted(p for p in names if is_image(p))


def history_images(since):
    # [EN] `since` comes from the command line: only a date reaches git. [CN] `since` 来自命令行：只有日期才会传给 git。
    if not re.fullmatch(r'\d{4}-\d{2}-\d{2}', since):
        sys.exit(f'--since must be a date (YYYY-MM-DD), not {since!r}')
    names = git('log', f'--since={since} 00:00', '--diff-filter=AM', '--name-only', '--format=', '--', 'docs/assets')
    return sorted({p for p in names.split('\n') if is_image(p)} | set(staged_images()))


def as_before_the_rules(path):
    """True when the index holds the very file `path` had before the label rules (CUTOFF): an image put back to its older version."""
    commit = git('log', '-1', f'--before={CUTOFF} 00:00', '--format=%H', '--', path).strip()
    if not commit:
        return False
    entry = git('ls-files', '-s', '--', path).split()
    return bool(entry) and git('ls-tree', commit, '--', path).split()[2:3] == entry[1:2]


def problem(path, staged):
    """The reason `path` fails, or None. Staged images are read from the index, others from the working tree."""
    if staged:
        data = subprocess.run(['git', '-C', ROOT, 'show', f':{path}'], capture_output=True, check=True).stdout
    else:
        full = os.path.join(ROOT, path)
        if not os.path.exists(full):
            return None
        with open(full, 'rb') as handle:
            data = handle.read()
    return label_problem(data, path)


def label_problem(data, name):
    """The reason the image bytes `data` (of the file `name`) fail, or None. Reads nothing: it only parses the bytes."""
    if not name.lower().endswith('.png'):
        return 'not a PNG built by scripts/stitch-screenshots.py'
    at = data.find(KEY)
    if at < 0:
        return 'no header / caption / footer from scripts/stitch-screenshots.py'
    length = int.from_bytes(data[at - 4:at], 'big')
    text = data[at + len(KEY):at + 4 + length].decode('latin-1')
    if 'Purpose:' not in text:
        return 'the header has no "Purpose:"'
    if 'Result:' not in text:
        return 'the footer has no "Result:"'
    return None


def checked_path(path):
    """`path` resolved when it has plain characters and is inside ALLOWED_FOLDERS, else None."""
    resolved = os.path.realpath(path)
    plain = resolved.replace('\\', '/')
    if os.name == 'nt' and len(plain) > 2 and plain[0].isalpha() and plain[1] == ':':
        plain = plain[2:]
    if not SAFE_PATH.fullmatch(plain) or not any(resolved.startswith(folder + os.sep) for folder in ALLOWED_FOLDERS):
        return None
    return resolved


def check_files(files):
    """The label check of image files outside docs/assets (for example in the temporary folder, before they go to the image repository)."""
    failures = []
    for path in files:
        full = checked_path(path)
        if full is None:
            failures.append(f'{path}: only files of plain characters inside this repository or the temporary folder')
        elif not os.path.isfile(full):
            failures.append(f'{path}: no such file')
        else:
            with open(full, 'rb') as handle:
                reason = label_problem(handle.read(), full)
            if reason:
                failures.append(f'{path}: {reason}')
    for line in failures:
        print(line)
    print(f'{len(files)} file(s) checked, {len(failures)} failing.')
    return 1 if failures else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--staged', action='store_true', help='Check only the images staged for the next commit.')
    parser.add_argument('--since', default=CUTOFF)
    parser.add_argument('files', nargs='*', help='Check these image files (before they go to the image repository).')
    options = parser.parse_args()
    if options.files:
        return check_files(options.files)
    size = tracked_size()
    if size > SIZE_BUDGET:
        print(f'docs/assets holds {size / 1e6:.1f} MB, over the {SIZE_BUDGET / 1e6:.0f} MB budget: new screenshots go to '
              'ChenYilong/ChenYilong, folder CYLTabBarController/docs/assets (docs/Screenshot-Guidelines.md).')
        return 1
    pending = set()
    if os.path.exists(PENDING_FILE):
        with open(PENDING_FILE, encoding='utf-8') as handle:
            pending = {line.strip() for line in handle if line.strip() and not line.startswith('#')}
    paths = staged_images() if options.staged else history_images(options.since)
    failures, waiting = [], []
    for path in paths:
        if path in EXEMPT:
            continue
        reason = problem(path, options.staged)
        # [EN] The history is asked only about a failing image: git log is slow. [CN] 只对不合格的图片查历史：git log 较慢。
        if reason is None or as_before_the_rules(path):
            continue
        if not options.staged and path in pending:
            waiting.append(f'{path}: {reason} (pending relabel)')
        else:
            failures.append(f'{path}: {reason}')
    for line in failures + waiting:
        print(line)
    print(f'{len(paths)} image(s) checked, {len(failures)} failing, {len(waiting)} pending relabel. '
          'Rules: docs/Screenshot-Guidelines.md; build with python3 scripts/stitch-screenshots.py.')
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main())
