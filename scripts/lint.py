#!/usr/bin/env python3
# [EN] The lint gate of this repository (docs/Lint.md). Run it through `scripts/lint.sh`, locally and in CI.
#      One adapter per linter lives in `lint/linters/`. Every finding is turned into (rule, file, source line) and compared with
#      `lint/baseline/<name>.txt`: new findings fail, and so do baseline rows that are no longer found. Exit 0: clean; 1: new
#      findings, unused baseline rows or a failed rule sample; 2: a tool could not run, or nothing was checked.
# [CN] 本仓库的 lint 门禁（docs/Lint.md）。本地与 CI 都通过 `scripts/lint.sh` 运行。每个 linter 在 `lint/linters/` 有一个适配器。
#      每条结果归一为（规则、文件、源码行），与 `lint/baseline/<名称>.txt` 比较：新结果失败，基线中已找不到的行也失败。
#      退出码 0：干净；1：有新结果、多余的基线行或规则样例失败；2：工具无法运行，或什么都没有检查。
"""[EN] Lint gate: new findings and unused baseline rows fail, baseline findings do not.
[CN] lint 门禁：新结果与多余的基线行使其失败，基线内的结果不会。
"""

import argparse
import collections
import hashlib
import importlib.util
import json
import os
import platform
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import traceback
import types
import zipfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
LINT = REPO / "lint"
# [EN] A change to one of these paths runs every linter in CI. [CN] 这些路径有改动时 CI 运行全部 linter。
SHARED = ("lint/", "scripts/lint.py", "scripts/lint.sh", ".sonarcloud.properties", ".github/workflows/lint.yml")
LINE_LIMIT = 160
# [EN] Seconds one tool call may take (download, install, analysis); longer is a tool error (exit 2). `CYL_LINT_TIMEOUT` overrides.
# [CN] 单次工具调用（下载、安装、分析）允许的秒数，超时视为工具错误（退出码 2）；`CYL_LINT_TIMEOUT` 可覆盖。
TIMEOUT = 900
TIMEOUTS = {"dart": 1200}
# [EN] What a linter name looks like; nothing else may become part of a path. [CN] linter 名称的格式；其他内容不得进入路径。
LINTER_NAME = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")

Finding = collections.namedtuple("Finding", "rule path line message")


class ToolError(Exception):
    """[EN] A tool could not run (exit 2). [CN] 工具无法运行（退出码 2）。"""


class Unavailable(ToolError):
    """[EN] A runtime the linter needs is not installed, or there is no file to check.
    [CN] 缺少 linter 需要的运行环境，或没有可检查的文件。
    """


class SampleError(Exception):
    """[EN] A rule sample failed (exit 1). [CN] 规则样例失败（退出码 1）。"""


def sha256(path):
    """[EN] SHA-256 of a file. [CN] 文件的 SHA-256。"""
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def platform_key():
    """[EN] `darwin-arm64` or `linux-x86_64`. [CN] 当前平台。"""
    machine = {"aarch64": "arm64", "AMD64": "x86_64"}.get(platform.machine(), platform.machine())
    return f"{platform.system().lower()}-{machine}"


def cache_dir():
    """[EN] Where downloads are kept (`CYL_LINT_CACHE`). [CN] 下载缓存目录。"""
    # [EN] Absolute: the tools run in another folder. [CN] 转为绝对路径：工具在别的目录中运行。
    return Path(os.environ.get("CYL_LINT_CACHE") or Path.home() / ".cache" / "cyl-lint").expanduser().resolve()


class Context:
    """[EN] What an adapter gets: a clean copy of the files and helpers. [CN] 适配器拿到的内容：干净的文件副本与辅助方法。"""

    def __init__(self, linters, work, temp, files, name):
        self.name = name
        self.linters = linters
        self.work = work
        self.temp = temp
        self.files = files
        self.lint = LINT

    def timeout(self):
        """[EN] Seconds one tool call of this linter may take. [CN] 本 linter 单次工具调用的时限。"""
        return float(os.environ.get("CYL_LINT_TIMEOUT") or TIMEOUTS.get(self.name, TIMEOUT))

    def run(self, command, ok=(0, 1), cwd=None, env=None):
        """[EN] Runs a tool; any other exit code is a tool error. [CN] 运行工具；其他退出码视为工具错误。"""
        limit = self.timeout()
        try:
            # [EN] Its own process group: a timeout also stops what the tool started (npm, flutter, dart).
            # [CN] 单独的进程组：超时时连同工具启动的子进程一起结束（npm、flutter、dart）。
            process = subprocess.Popen(command, cwd=cwd or self.work, env=dict(os.environ, **(env or {})),
                                       stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, errors="replace",
                                       start_new_session=True)
        except OSError as error:
            raise ToolError(f"{command[0]}: {error}") from error
        try:
            stdout, stderr = process.communicate(timeout=limit)
        except BaseException as error:
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except OSError:
                pass
            process.wait()
            if isinstance(error, subprocess.TimeoutExpired):
                raise ToolError(f"{Path(command[0]).name} did not finish within {limit:g} s") from error
            raise
        done = subprocess.CompletedProcess(command, process.returncode, stdout, stderr)
        if done.returncode not in ok:
            tail = (done.stderr or done.stdout).strip()[-1500:]
            raise ToolError(f"{Path(command[0]).name} exited {done.returncode}: {tail}")
        return done

    def linter(self, name):
        """[EN] Another adapter, to share its pinned tool. [CN] 另一个适配器，用于共享其固定版本工具。"""
        return self.linters[name]

    def platform(self):
        """[EN] The pin key of this machine. [CN] 当前平台的固定版本键。"""
        return platform_key()

    def cache(self):
        """[EN] The download cache folder. [CN] 下载缓存目录。"""
        return cache_dir()

    def report(self, path):
        """[EN] A tool's report file; a missing report is never "no findings". [CN] 读取报告；缺少报告绝不当作"没有结果"。"""
        if not Path(path).is_file():
            raise ToolError(f"no report was written: {Path(path).name}")
        return Path(path).read_text(encoding="utf-8-sig", errors="replace")

    def json(self, text):
        """[EN] Parses a JSON report. [CN] 解析 JSON 报告。"""
        try:
            return json.loads(text)
        except ValueError as error:
            raise ToolError(f"unreadable report: {error}: {text[:300]!r}") from error

    def relative(self, path):
        """[EN] A tool's path, repository-relative. [CN] 把工具给出的路径转成仓库相对路径。"""
        real = os.path.realpath(path if os.path.isabs(path) else os.path.join(self.work, path))
        return os.path.relpath(real, os.path.realpath(self.work)).replace(os.sep, "/")

    def excluded(self, path):
        """[EN] Whether the gate skips this path (both exclusion lists). [CN] 门禁是否跳过该路径（两个排除列表）。"""
        return any(pattern.match(path) for pattern in exclusion_patterns())

    def download(self, url, expected, archive):
        """[EN] Downloads `url` to `archive`; it is kept only with the expected SHA-256.
        [CN] 把 `url` 下载到 `archive`；只有 SHA-256 相符才保留。
        """
        partial = archive.parent / "download.part"
        if partial.is_file():
            partial.unlink()
        # [EN] HTTPS only, redirects included (Sonar shell:S6506). [CN] 只允许 HTTPS，重定向同样。
        done = self.run(["curl", "-fsSL", "--proto", "=https", "--proto-redir", "=https", "--retry", "4",
                         "--connect-timeout", "20", "--max-time", str(max(1, int(self.timeout() * 0.9))),
                         "-o", str(partial), url], ok=(0,))
        # [EN] curl can exit 0 with `--retry` after it failed to connect; then there is no file.
        # [CN] 带 `--retry` 时连接失败后 curl 可能仍以 0 退出，此时没有文件。
        if not partial.is_file():
            raise ToolError(f"download failed: {url}: {done.stderr.strip()[-300:]}")
        got = sha256(partial)
        if got != expected:
            partial.unlink()
            raise ToolError(f"{url} has SHA-256 {got}, expected {expected}")
        partial.replace(archive)

    def unpack(self, archive, out):
        """[EN] Unpacks `archive` anew into `out`. [CN] 把 `archive` 重新解压到 `out`。"""
        shutil.rmtree(out, ignore_errors=True)
        out.mkdir()
        if zipfile.is_zipfile(archive):
            self.run(["unzip", "-q", str(archive), "-d", str(out)], ok=(0,))
        elif ".tar." in archive.name:
            self.run(["tar", "-xf", str(archive), "-C", str(out)], ok=(0,))
        else:
            shutil.copy(archive, out / archive.name)
        (out / ".complete").write_text("", encoding="utf-8")

    def fetch(self, name, version, pins, keep=False):
        """[EN] A pinned download, checked against its SHA-256 on every run and unpacked anew into this run's folder, so a
        changed file in the cache is never used. `keep` unpacks once into the cache (only for the large Flutter SDK).
        `pins`: platform -> (url, sha256); the key `any` is for platform-independent files. Returns the folder.
        [CN] 固定版本的下载，每次运行校验 SHA-256 并重新解压到本次运行的目录，缓存中被改动的文件不会被使用。`keep` 只解压一次到缓存
        （仅用于体积很大的 Flutter SDK）。返回该目录。
        """
        pin = pins.get(platform_key()) or pins.get("any")
        if not pin:
            raise Unavailable(f"no pinned {name} for {platform_key()}")
        url, expected = pin
        folder = cache_dir() / f"{name}-{version}-{platform_key()}"
        archive = folder / url.rsplit("/", 1)[-1]
        folder.mkdir(parents=True, exist_ok=True)
        if not archive.is_file() or sha256(archive) != expected:
            self.download(url, expected, archive)
            shutil.rmtree(folder / "out", ignore_errors=True)
        if archive.name.endswith(".jar"):
            return folder  # [EN] The checked file itself. [CN] 即校验过的文件本身。
        out = folder / "out" if keep else self.temp / f"{name}-{version}"
        if not (out / ".complete").is_file():
            self.unpack(archive, out)
        return out

    def binary(self, path):
        """[EN] Makes an unpacked file executable (zip files lose the bit). [CN] 给解压出的文件加可执行权限。"""
        if not Path(path).is_file():
            raise ToolError(f"missing after unpacking: {Path(path).name}")
        # [EN] Owner only: the user who unpacked it is the one who runs it (Sonar python:S2612).
        # [CN] 仅所有者可读写执行：解压与运行是同一个用户。
        os.chmod(path, 0o700)
        return str(path)


def load_linters():
    """[EN] The adapters in `lint/linters/`, by name. They `from cyl_lint import ...` what this script shares.
    [CN] `lint/linters/` 中的适配器；它们用 `from cyl_lint import ...` 取得本脚本共享的类型。
    """
    shared = types.ModuleType("cyl_lint")
    shared.Finding, shared.ToolError = Finding, ToolError
    shared.Unavailable, shared.SampleError = Unavailable, SampleError
    sys.modules[shared.__name__] = shared
    linters = {}
    for path in sorted((LINT / "linters").glob("[a-z]*.py")):
        spec = importlib.util.spec_from_file_location(f"cyl_lint_{path.stem}", path)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        linters[module.NAME] = module
    return linters


def glob_pattern(glob):
    """[EN] A regular expression for a `sonar.exclusions` glob. [CN] 把 `sonar.exclusions` 的 glob 转成正则表达式。"""
    regex, i = "", 0
    while i < len(glob):
        if glob.startswith("**/", i):
            regex, i = regex + "(?:.*/)?", i + 3
        elif glob.startswith("**", i):
            regex, i = regex + ".*", i + 2
        else:
            regex += {"*": "[^/]*", "?": "[^/]"}.get(glob[i], re.escape(glob[i]))
            i += 1
    return re.compile(regex + r"\Z")


def exclusion_globs():
    """[EN] Two lists: `sonar.exclusions`, shared by SonarCloud and lint, and the lint list `lint/exclusions.txt`.
    [CN] 两个列表：SonarCloud 与 lint 共用的 `sonar.exclusions`，以及 lint 的列表 `lint/exclusions.txt`。
    """
    sonar = []
    for line in (REPO / ".sonarcloud.properties").read_text(encoding="utf-8").splitlines():
        if line.startswith("sonar.exclusions="):
            sonar += line.split("=", 1)[1].strip().split(",")
    own = [line.strip() for line in (LINT / "exclusions.txt").read_text(encoding="utf-8").splitlines()]
    return [glob for glob in sonar if glob], [glob for glob in own if glob and not glob.startswith("#")]


def exclusion_patterns():
    """[EN] What the gate skips: both lists. [CN] 门禁跳过的路径：两个列表。"""
    sonar, own = exclusion_globs()
    return [glob_pattern(glob) for glob in sonar + own]


def missing_in_sonar():
    """[EN] Entries of `lint/exclusions.txt` that `sonar.exclusions` does not cover, so SonarCloud would still read them.
    A plain path may be covered by a glob; a glob must be listed as it is.
    [CN] `lint/exclusions.txt` 中未被 `sonar.exclusions` 覆盖、SonarCloud 仍会分析的条目。普通路径可由 glob 覆盖；glob 条目须原样列出。
    """
    sonar, own = exclusion_globs()
    patterns = [glob_pattern(glob) for glob in sonar]
    return [glob for glob in own
            if glob not in sonar and ("*" in glob or "?" in glob or not any(p.match(glob) for p in patterns))]


def source_files(root):
    """[EN] The files git knows (tracked or new, not ignored), or every file of another `--root`.
    [CN] git 已知的文件（已跟踪或新增且未忽略）；`--root` 指向别处时为该目录下全部文件。
    """
    if root == REPO:
        done = subprocess.run(["git", "-C", str(root), "ls-files", "-co", "--exclude-standard", "-z"],
                              capture_output=True, check=False)
        if done.returncode != 0 or not done.stdout:
            raise ToolError("git lists no file")
        names = done.stdout.decode("utf-8", "surrogateescape").split("\0")
    else:
        names = [str(p.relative_to(root)) for p in root.rglob("*")]
    return sorted(n for n in names if n and not n.rsplit("/", 1)[-1].startswith("._") and (root / n).is_file())


def copy_files(source, work, names):
    """[EN] Copies the files into the work folder. [CN] 把文件复制到工作目录。"""
    for name in names:
        target = work / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source / name, target)


def checked_files(linter, every):
    """[EN] The files of `every` this linter checks. [CN] `every` 中本 linter 要检查的文件。"""
    excluded = exclusion_patterns()
    return [n for n in every if linter.match(n) and not any(p.match(n) for p in excluded)]


def findings_of(linters, name, root):
    """[EN] Runs one linter on a clean copy of its files. Returns (finding, key) pairs, or None when it has no file.
    [CN] 在干净副本上运行一个 linter。返回（结果、键）对；没有任何文件时返回 None。
    """
    linter = linters[name]
    every = source_files(root)
    files = checked_files(linter, every)
    if not files:
        return None
    with tempfile.TemporaryDirectory(prefix="cyl-lint-") as temp:
        temp = Path(os.path.realpath(temp))
        work = temp / "work"
        work.mkdir()
        copy_files(root, work, files)
        extra = getattr(linter, "extra", None)
        if extra:
            copy_files(root, work, [n for n in extra(every) if n not in files])
        findings = linter.run(Context(linters, work, temp, files, name))
        lines = {}
        keyed = []
        for finding in findings:
            if finding.path not in lines:
                path = work / finding.path
                lines[finding.path] = (path.read_text(encoding="utf-8", errors="replace").split("\n")
                                       if path.is_file() else [])
            content = lines[finding.path]
            text = content[finding.line - 1] if 0 < finding.line <= len(content) else ""
            text = " ".join(text.split())
            if len(text) > LINE_LIMIT:
                text = f"{text[:120]} #{hashlib.sha256(text.encode()).hexdigest()[:12]}"
            # [EN] A line break in a file name would split the baseline row. [CN] 文件名中的换行会拆断基线行。
            path_key = finding.path.replace("\r", "%0D").replace("\n", "%0A")
            keyed.append((finding, f"{finding.rule}\t{path_key}\t{text}"))
    return keyed


def baseline_path(name, folder=None):
    """[EN] The baseline file of a linter in `folder` (`lint/baseline`; `CYL_LINT_BASELINE_DIR` for tests). A name that is
    not a linter name, or a file that resolves outside the folder, is a tool error (exit 2).
    [CN] linter 在 `folder`（`lint/baseline`；测试用 `CYL_LINT_BASELINE_DIR`）中的基线文件。名称不是 linter 名称，或文件解析后位于
    该目录之外，视为工具错误（退出码 2）。
    """
    if not LINTER_NAME.fullmatch(name):
        raise ToolError(f"not a linter name: {name!r}")
    # [EN] Both resolved, then compared: no name or link leads out (Sonar pythonsecurity:S8707).
    # [CN] 两者都解析后再比较：名称与链接都无法指向目录之外。
    folder = os.path.realpath(folder or os.environ.get("CYL_LINT_BASELINE_DIR") or LINT / "baseline")
    path = os.path.realpath(os.path.join(folder, f"{os.path.basename(name)}.txt"))
    # [EN] A root folder (its name ends with the separator) and the folder itself are refused too.
    # [CN] 根目录（名称以分隔符结尾）与目录本身同样拒绝。
    if folder.endswith(os.sep) or path == folder or os.path.commonpath([folder, path]) != folder:
        raise ToolError(f"the baseline of {name} is outside {folder}: {path}")
    return Path(path)


def read_baseline(name):
    """[EN] The accepted findings, counted. [CN] 已接受的结果（带计数）。"""
    path = baseline_path(name)
    if not path.is_file():
        return collections.Counter()
    return collections.Counter(line for line in path.read_text(encoding="utf-8").split("\n")
                               if line and not line.startswith("#"))


def write_baseline(name, keys):
    """[EN] One sorted line per finding, so a diff shows what was accepted. [CN] 每条结果一行并排序，diff 中可见。"""
    path = baseline_path(name)
    path.parent.mkdir(parents=True, exist_ok=True)
    header = (f"# [EN] Accepted findings of `scripts/lint.sh --only {name}` (docs/Lint.md): rule, file, source line.\n"
              f"#      `scripts/lint.sh --update-baseline {name}` only removes rows; rows are added only with `--allow-grow`.\n"
              f"#      Every row is an accepted finding.\n"
              f"# [CN] `scripts/lint.sh --only {name}` 已接受的结果：规则、文件、源码行。`--update-baseline` 只删除行，加 `--allow-grow`\n"
              f"#      才会新增。每一行都是一条被接受的结果。\n")
    path.write_text(header + "".join(f"{key}\n" for key in sorted(keys)), encoding="utf-8")


def annotate(value):
    """[EN] Escapes a workflow command value. [CN] 转义 GitHub 工作流命令的值。"""
    return value.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def property_value(value):
    """[EN] Escapes a workflow command property. [CN] 转义工作流命令的属性值。"""
    return annotate(value).replace(":", "%3A").replace(",", "%2C")


def plain(text):
    """[EN] One output line the Actions runner cannot read as a command, whatever file names or tool output it holds.
    [CN] 把任意文件名或工具输出变成 Actions runner 不会当作命令的一行。
    """
    # [EN] No `%25` here: the runner decodes it only in the data of a command, so a plain line would keep it.
    # [CN] 这里不转义 `%`：runner 只在命令数据中解码 `%25`，普通行会原样显示。
    text = text.replace("\r", "%0D").replace("\n", "%0A").replace("##[", "## [")
    return f"lint: {text}" if text.lstrip().startswith("::") else text


def say(text):
    """[EN] Prints untrusted text to stderr line by line. [CN] 按行安全地打印到 stderr。"""
    for line in text.split("\n"):
        print(plain(line), file=sys.stderr)


def gate(linters, name, root):
    """[EN] Prints the new findings and the unused baseline rows of one linter; returns how many there are of both.
    [CN] 打印新结果与多余的基线行，返回两者的总数。
    """
    keyed = findings_of(linters, name, root)
    baseline = read_baseline(name)
    # [EN] Nothing was checked (exit 2), unless rows are left: those fail below as unused.
    # [CN] 什么都没有检查（退出码 2）；若基线还有行，则在下面作为多余行失败。
    if keyed is None and not baseline:
        raise Unavailable("no file to check")
    keyed = keyed or []
    seen = collections.Counter()
    new = []
    for finding, key in sorted(keyed, key=lambda item: (item[0].path, item[0].line, item[0].rule)):
        seen[key] += 1
        if seen[key] > baseline[key]:
            new.append(finding)
    for finding in new:
        print(plain(f"{finding.path}:{finding.line}: {finding.rule}: {finding.message}"))
        if os.environ.get("GITHUB_ACTIONS"):
            print(f"::error file={property_value(finding.path)},line={max(finding.line, 1)},"
                  f"title={property_value('lint ' + name)}::"
                  f"{annotate(finding.rule + ': ' + finding.message)}")
    # [EN] An unused row would let a later finding with the same text pass, so it fails too.
    # [CN] 多余的行会让以后内容相同的结果通过，所以同样失败。
    stale = baseline - seen
    gone = sum(stale.values())
    if gone:
        for key, count in sorted(stale.items()):
            print(plain(f"no longer found (x{count}): {' | '.join(key.split(chr(9)))}"))
        message = f"baseline rows no longer found: run scripts/lint.sh --update-baseline {name} to shrink it"
        print(f"{name}: {message}")
        if os.environ.get("GITHUB_ACTIONS"):
            print(f"::error file={property_value(f'lint/baseline/{name}.txt')},title={property_value('lint ' + name)}::"
                  f"{annotate(message)}")
    print(f"{name}: {len(new)} new, {len(keyed) - len(new)} in the baseline, {gone} no longer found")
    return len(new) + gone


def update_baseline(linters, name, root, allow_grow):
    """[EN] Removes the rows that are no longer found; adds findings only with `allow_grow`. Returns how many findings
    stay outside the baseline.
    [CN] 删除已找不到的行；只有 `allow_grow` 时才添加结果。返回仍在基线之外的结果数。
    """
    found = collections.Counter(key for _, key in findings_of(linters, name, root) or [])
    old = read_baseline(name)
    added, removed = found - old, sum((old - found).values())
    kept = found if allow_grow else found & old
    if allow_grow or baseline_path(name).is_file():
        write_baseline(name, kept.elements())
    more = f", {sum(added.values())} added" if allow_grow else ""
    print(f"{name}: baseline has {sum(kept.values())} findings ({removed} removed{more})")
    if allow_grow or not added:
        return 0
    for key, count in sorted(added.items()):
        print(plain(f"not added (x{count}): {' | '.join(key.split(chr(9)))}"))
    print(f"{name}: {sum(added.values())} findings are not in the baseline; add --allow-grow to accept them")
    return sum(added.values())


def changed_languages(linters, root, base, head):
    """[EN] The linters a pull request needs, as a matrix list; every one when the change is unknown. A linter with no file
    and no baseline row is left out: its run would check nothing (exit 2).
    [CN] 拉取请求需要运行的 linter 列表；改动未知时返回全部。没有文件也没有基线行的 linter 不列出：运行它什么都检查不到（退出码 2）。
    """
    every = source_files(root)
    runnable = [n for n, m in linters.items()
                if not getattr(m, "MANUAL", None) and (checked_files(m, every) or read_baseline(n))]
    # [EN] `-z`: without it git quotes non-ASCII names and they match nothing. [CN] 不用 `-z` 时非 ASCII 文件名会被加引号而匹配不到。
    done = subprocess.run(["git", "-C", str(root), "diff", "--no-renames", "--name-only", "-z", f"{base}...{head}"],
                          capture_output=True, check=False) if base and head else None
    if done is None or done.returncode != 0:
        return runnable
    names = [n for n in done.stdout.decode("utf-8", "surrogateescape").split("\0") if n]
    if any(n.startswith(SHARED) for n in names):
        return runnable
    return [n for n in runnable if any(linters[n].match(f) or getattr(linters[n], "triggers", lambda _: False)(f) for f in names)]


def changed_in_new_repository(file, temp):
    """[EN] `--changed` on a new repository whose second commit adds `file`: (exit code, output).
    [CN] 在临时仓库中第二个提交新增 `file` 后运行 `--changed`。
    """
    root = temp / "repository"
    root.mkdir()
    git = ["git", "-C", str(root), "-c", "user.name=lint", "-c", "user.email=lint@example.invalid",
           "-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null"]
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    for command in (["init", "-q"], ["commit", "-q", "--allow-empty", "-m", "base"]):
        subprocess.run(git + command, env=env, check=True, capture_output=True)
    (root / file).write_text("let one = 1\n", encoding="utf-8")
    for command in (["add", "--", file], ["commit", "-q", "-m", "head"]):
        subprocess.run(git + command, env=env, check=True, capture_output=True)
    done = subprocess.run([sys.executable, "-I", __file__, "--changed", "HEAD~1", "HEAD", "--root", str(root)],
                          env=env, capture_output=True, text=True, check=False)
    return done.returncode, done.stdout + done.stderr


def judged(got, problem):
    """[EN] What a self-test step with a condition of its own got: exit 2 stays 2, the tool did not run and the condition
    says nothing; otherwise a problem is added to the code, so the step fails.
    [CN] 带额外条件的自测步骤的结果：退出码 2 保持为 2（工具没有运行，条件无从判断）；否则把问题附到退出码上使该步骤失败。
    """
    return f"{got}, {problem}" if problem and got != 2 else got


def refuses_baseline(name, folder):
    """[EN] Whether `baseline_path` refuses this name in this folder. [CN] `baseline_path` 是否拒绝该名称。"""
    try:
        baseline_path(name, folder)
    except ToolError:
        return True
    return False


def unguarded_baselines():
    """[EN] What the guard of `baseline_path` gets wrong: it must accept a linter name, and refuse a name that climbs out,
    an absolute path and a baseline file that links out of its folder, to the folder itself or to a sibling folder whose
    name starts with the folder name.
    [CN] `baseline_path` 防护的错误之处：应接受 linter 名称，拒绝向上跳出的名称、绝对路径，以及链接到目录之外、链接到目录本身或链接到
    名称以该目录名开头的同级目录的基线文件。
    """
    with tempfile.TemporaryDirectory(prefix="cyl-lint-test-") as temp:
        folder = Path(temp) / "baseline"
        folder.mkdir()
        (folder / "py.txt").symlink_to(Path(temp) / "outside.txt")
        (folder / "ts.txt").symlink_to(folder)
        (folder / "yaml.txt").symlink_to(Path(temp) / "baseline-evil" / "yaml.txt")
        wrong = ["refused sh"] if refuses_baseline("sh", folder) else []
        wrong += [f"accepted {name!r}" for name in ("../../x", str(Path(temp) / "x"), "py", "ts", "yaml")
                  if not refuses_baseline(name, folder)]
    return wrong


class CannedCase:
    """[EN] A case whose runs all give one prepared result. [CN] 每次运行都返回预设结果的用例。"""

    def __init__(self, code, output):
        self.result = code, output

    def only(self, label, files, **extra):
        """[EN] The prepared result; nothing runs. [CN] 返回预设结果，不运行任何工具。"""
        return self.result


def lost_tool_errors():
    """[EN] What `inject_checks` gets wrong on prepared results: exit 2 of the run stays 2, a workflow command in the
    output still fails the step, and a clean output does not.
    [CN] `inject_checks` 对预设结果的错误之处：运行的退出码 2 保持为 2，输出中的工作流命令仍使步骤失败，干净输出则不失败。
    """
    linter = types.SimpleNamespace(INJECT={"x.sh": ""})

    def step(code, output):
        return inject_checks(CannedCase(code, output), linter)[0][2][0]

    wrong = []
    if step(2, "::notice::x") != 2:
        wrong.append("exit 2 with a workflow command does not stay 2")
    if step(1, "::notice::x") == 1:
        wrong.append("a workflow command passes")
    if step(1, "") != 1:
        wrong.append("a clean output fails")
    return wrong


def unchecked_runs():
    """[EN] What a run over no file gets wrong: nothing was checked, so exit 2; a baseline row left behind fails as unused
    (exit 1) until the update removes it; `--changed` lists only linters that have a file or a row.
    [CN] 没有任何文件时的运行错误之处：什么都没有检查，应退出码 2；遗留的基线行作为多余行失败（退出码 1），直到更新将其删除；
    `--changed` 只列出有文件或有基线行的 linter。
    """
    with tempfile.TemporaryDirectory(prefix="cyl-lint-test-") as temp:
        case = Case("sh", Path(temp))
        empty = case.temp / "empty"
        empty.mkdir()
        rows = case.temp / "baseline"
        rows.mkdir()
        (rows / "sh.txt").write_text("SC2086\tgone.sh\techo $1\n", encoding="utf-8")
        over_nothing = ("--only", "sh", "--root", str(empty))
        steps = (("one linter over no file", 2, case.code(*over_nothing, CYL_LINT_BASELINE_DIR=case.no_rows)),
                 ("every linter over no file", 2, case.code("--root", str(empty), CYL_LINT_BASELINE_DIR=case.no_rows)),
                 ("a row left over no file", 1, case.code(*over_nothing)),
                 ("the update removes that row", 0, case.code("--update-baseline", "sh", "--root", str(empty))))
        _, listed = case.code("--changed", "", "", "--root", case.sample("one", {"tool.sh": ""}),
                              CYL_LINT_BASELINE_DIR=case.no_rows)
    wrong = [f"{what}: exit {got} instead of {expected}" for what, expected, (got, _) in steps if got != expected]
    if listed.strip() != 'languages=["sh"]':
        wrong.append(f"--changed lists {listed.strip()}")
    return wrong


def exit_code(unusable, failed):
    """[EN] 2: a tool could not run; 1: something failed; 0: clean. [CN] 2：工具无法运行；1：有失败项；0：干净。"""
    if unusable:
        return 2
    return 1 if failed else 0


def write_files(root, files):
    """[EN] Writes the sample files under `root`; returns it. [CN] 把样例文件写到 `root` 下并返回该目录。"""
    for path, content in files.items():
        (root / path).parent.mkdir(parents=True, exist_ok=True)
        (root / path).write_text(content, encoding="utf-8")
    return str(root)


class Case:
    """[EN] One linter's self-test: its folder, its baseline and how the gate is run there.
    [CN] 单个 linter 的自测：目录、基线，以及在其中运行门禁的方式。
    """

    def __init__(self, name, temp):
        self.name = name
        self.temp = temp
        # [EN] The samples are not CI's findings: no annotations, and updating the sample baseline is allowed.
        # [CN] 样例不是 CI 的结果：不发标注，且允许更新样例基线。
        self.env = {k: v for k, v in os.environ.items() if k != "GITHUB_ACTIONS"}
        self.env["CYL_LINT_BASELINE_DIR"] = str(temp / "baseline")
        self.no_rows = str(temp / "no-baseline")

    def code(self, *arguments, **extra):
        """[EN] Runs this script: (exit code, output). [CN] 运行本脚本：（退出码，输出）。"""
        done = subprocess.run([sys.executable, "-I", __file__, *arguments], env=dict(self.env, **extra),
                              capture_output=True, text=True, check=False)
        return done.returncode, done.stdout + done.stderr

    def sample(self, label, files):
        """[EN] A folder of this case holding `files`. [CN] 本用例中放有 `files` 的目录。"""
        return write_files(self.temp / label, files)

    def only(self, label, files, **extra):
        """[EN] Lints a sample with an empty baseline, unless `extra` names one. [CN] 默认用空基线检查一个样例。"""
        env = dict({"CYL_LINT_BASELINE_DIR": self.no_rows}, **extra)
        return self.code("--only", self.name, "--root", self.sample(label, files), **env)


def fail(subject, text):
    """[EN] Reports one failed check of the self-test or of a linter. [CN] 报告自测或 linter 的一项失败。"""
    say(f"FAIL {subject}: {text}")


def baseline_checks(case, linter):
    """[EN] The clean, the bad and the worse sample against a baseline. [CN] 干净、违规与更多违规的样例对照基线。"""
    name, code = case.name, case.code
    good = case.sample("good", linter.GOOD)
    bad = case.sample("bad", linter.BAD)
    case.sample("worse", linter.BAD)
    worse = case.sample("worse", linter.MORE)
    checks = [("clean sample passes", 0, code("--only", name, "--root", good)),
              ("invented violation fails", 1, code("--only", name, "--root", bad)),
              ("an update alone adds nothing", 1, code("--update-baseline", name, "--root", bad)),
              ("baseline is written", 0, code("--update-baseline", name, "--allow-grow", "--root", bad)),
              ("baseline finding passes", 0, code("--only", name, "--root", bad)),
              ("one more violation fails", 1, code("--only", name, "--root", worse))]
    rows_file = case.temp / "baseline" / f"{name}.txt"
    if rows_file.is_file():
        rows = [r for r in rows_file.read_text(encoding="utf-8").split("\n") if r and not r.startswith("#")]
        rows_file.write_text("".join(f"{r}\n" for r in rows * 3), encoding="utf-8")
        checks.extend([
            ("fixed findings fail until the baseline shrinks", 1, code("--only", name, "--root", good)),
            ("an unused row hides no new line", 1, code("--only", name, "--root", bad)),
            ("an update removes the unused rows", 0, code("--update-baseline", name, "--root", bad)),
            ("the shrunk baseline passes", 0, code("--only", name, "--root", bad))])
    checks.append(("an update under GitHub Actions is refused", 2,
                   code("--update-baseline", name, "--root", bad, GITHUB_ACTIONS="true")))
    return checks


def dash_checks(case, linter):
    """[EN] `DASH`: names like options are linted. [CN] `DASH`：像命令行选项的文件名被检查。"""
    dash = getattr(linter, "DASH", None)
    if not dash:
        return []
    got, output = case.only("dash", dash)
    missed = [p for p in dash if p.startswith("-") and not any(line.startswith(f"{p}:") for line in output.splitlines())]
    return [("names like options are linted", 1, (judged(got, missed and f"not {missed}"), output))]


def odd_checks(case, linter):
    """[EN] `ODD`: files with unusual paths are linted. [CN] `ODD`：路径特殊的文件被检查。"""
    odd = getattr(linter, "ODD", None)
    if not odd:
        return []
    files, reported = odd
    got, output = case.only("odd", files)
    lines = output.splitlines()
    wrong = [p for p in files if (p in reported) != any(line.startswith(f"{p}:") for line in lines)]
    return [("files with unusual paths are linted", 1, (judged(got, wrong and f"wrong for {wrong}"), output))]


def excluded_checks(case, linter):
    """[EN] `EXCLUDED`: a finding in an excluded path is not gated. [CN] `EXCLUDED`：排除路径中的结果不做门禁。"""
    excluded = getattr(linter, "EXCLUDED", None)
    if not excluded:
        return []
    return [("a finding in an excluded path is not gated", 0, case.only("excluded", excluded))]


def broken_checks(case, linter):
    """[EN] `BROKEN`: a file that does not parse fails. [CN] `BROKEN`：无法解析的文件失败。"""
    broken = getattr(linter, "BROKEN", None)
    if not broken:
        return []
    return [("a file that does not parse fails", 1, case.only("broken", broken))]


def personal_checks(case, linter):
    """[EN] `PERSONAL`: a developer's config changes nothing. [CN] `PERSONAL`：个人配置不改变结果。"""
    personal = getattr(linter, "PERSONAL", None)
    if not personal:
        return []
    config, files = personal
    home = case.sample("home", config)
    return [("a personal config changes nothing", 1,
             case.only("personal", files, HOME=home, CYL_LINT_CACHE=str(cache_dir())))]


def swap_checks(case, linter):
    """[EN] `SWAP`: one finding swapped for another fails. [CN] `SWAP`：换成另一条结果时失败。"""
    swap = getattr(linter, "SWAP", None)
    if not swap:
        return []
    first, second, rule = swap
    other = str(case.temp / "swap-baseline")
    wrote, _ = case.code("--update-baseline", case.name, "--allow-grow", "--root", case.sample("swap-first", first),
                         CYL_LINT_BASELINE_DIR=other)
    got, output = case.only("swap-second", second, CYL_LINT_BASELINE_DIR=other)
    got = 2 if wrote == 2 else judged(got, f" {rule}: " not in output and f"without {rule}")
    return [("one finding swapped for another fails", 1, (got, output))]


def inject_checks(case, linter):
    """[EN] `INJECT`: a file name starts no workflow command. [CN] `INJECT`：文件名不会引出工作流命令。"""
    inject = getattr(linter, "INJECT", None)
    if not inject:
        return []
    got, output = case.only("inject", inject, GITHUB_ACTIONS="true")
    commands = [line for line in output.splitlines() if line.lstrip().startswith("::notice")]
    return [("a file name starts no workflow command", 1, (judged(got, commands and f"{commands}"), output))]


def unicode_checks(case, linter):
    """[EN] `UNICODE`: a non-ASCII file selects the linter. [CN] `UNICODE`：非 ASCII 文件名能选中 linter。"""
    unicode_name = getattr(linter, "UNICODE", None)
    if not unicode_name:
        return []
    got, output = changed_in_new_repository(unicode_name, case.temp)
    got = judged(got, f'"{case.name}"' not in output and f"without {case.name}")
    return [("a non-ASCII file selects the linter", 0, (got, output))]


# [EN] In the order they run; an adapter without the sample adds no check. [CN] 按运行顺序；适配器没有对应样例时不增加检查。
CHECKS = (baseline_checks, dash_checks, odd_checks, excluded_checks, broken_checks, personal_checks, swap_checks,
          inject_checks, unicode_checks)


def run_case(name, linter):
    """[EN] Every check of one linter. Prints the outcome; returns the exit code that was not expected, else None.
    [CN] 运行单个 linter 的全部检查并打印结果；返回不符合预期的退出码，全部符合时返回 None。
    """
    with tempfile.TemporaryDirectory(prefix="cyl-lint-test-") as temp:
        case = Case(name, Path(temp))
        checks = [check for group in CHECKS for check in group(case, linter)]
    for what, expected, (got, output) in checks:
        if got != expected:
            fail(name, f"{what}: exit {got}, expected {expected}\n{output}")
            return got
    print(f"OK {name}: {', '.join(what for what, _, _ in checks)}")
    return None


def repository_checks():
    """[EN] The checks that need no linter; returns how many failed. [CN] 不依赖 linter 的检查；返回失败的数量。"""
    checks = (("exclusions", missing_in_sonar(),
               "in lint/exclusions.txt, not in sonar.exclusions of .sonarcloud.properties: ",
               "every path of lint/exclusions.txt is in sonar.exclusions"),
              ("baseline paths", unguarded_baselines(), "",
               "a name or a file that leads outside the baseline folder is refused"),
              ("tool errors", lost_tool_errors(), "", "a sample run that could not use its tool stays exit 2"),
              ("no file", unchecked_runs(), "", "a run over no file is not a pass"))
    for what, problems, wrong, right in checks:
        if problems:
            fail(what, wrong + ", ".join(problems))
        else:
            print(f"OK {what}: {right}")
    return sum(bool(problems) for _, problems, _, _ in checks)


def self_test(linters, names):
    """[EN] For each linter: the clean sample passes, the invented violation fails, the baseline accepts it, and one more
    violation fails again. Runs this script as CI does and checks the exit codes.
    [CN] 每个 linter：干净样例通过、虚构违规失败、写入基线后通过、再多一条违规重新失败；按 CI 的方式运行并检查退出码。
    """
    failed = repository_checks()
    tested = unrunnable = 0
    for name in names:
        manual = getattr(linters[name], "MANUAL", None)
        if manual:
            print(f"SKIP {name}: {manual}")
            continue
        tested += 1
        got = run_case(name, linters[name])
        # [EN] 2 where another code was expected: the tool did not run, so nothing was proven about a sample.
        # [CN] 期望其他退出码却得到 2：工具没有运行，样例什么都没有证明。
        unrunnable += got == 2
        failed += got not in (None, 2)
    if not tested:
        print("ERROR nothing was tested: every selected linter was skipped", file=sys.stderr)
        return 2
    return exit_code(unrunnable, failed)


def parse_arguments(linters):
    """[EN] The command line, checked. [CN] 解析并校验命令行。"""
    parser = argparse.ArgumentParser(prog="scripts/lint.sh", description="Lint gate (docs/Lint.md)")
    parser.add_argument("--list", action="store_true", help="the linters and whether they can run here")
    parser.add_argument("--only", choices=sorted(linters), action="append", help="run one linter")
    parser.add_argument("--update-baseline", choices=sorted(linters), metavar="LANGUAGE",
                        help="drop the baseline rows of one linter that are no longer found")
    parser.add_argument("--allow-grow", action="store_true",
                        help="with --update-baseline: also accept the findings that are not in the baseline")
    parser.add_argument("--self-test", action="store_true", help="prove the gate with invented samples")
    parser.add_argument("--changed", nargs=2, metavar=("BASE", "HEAD"), help="CI: the linters a change needs")
    parser.add_argument("--root", type=Path, default=REPO, help="lint another folder (tests)")
    args = parser.parse_args()
    if args.allow_grow and not args.update_baseline:
        parser.error("--allow-grow goes with --update-baseline")
    return args


def list_linters(linters):
    """[EN] `--list`. [CN] 列出各 linter。"""
    for name, linter in linters.items():
        state = getattr(linter, "MANUAL", None)
        print(f"{name:10} {linter.TOOL:40} {'not run: ' + state if state else 'runs'}")
    return 0


# [EN] One linter's run: what it found, whether it ran, whether it broke. Neither of the two: skipped.
# [CN] 单个 linter 的运行结果：发现数、是否运行、是否出错；后两者都为否表示被跳过。
Outcome = collections.namedtuple("Outcome", "problems ran broken")


def check_linter(linters, name, root, args):
    """[EN] Gates one linter, or updates its baseline; never raises for a tool. [CN] 对单个 linter 做门禁或更新基线。"""
    asked = bool(args.only or args.update_baseline)
    try:
        manual = getattr(linters[name], "MANUAL", None)
        if manual:
            raise Unavailable(manual)
        if args.update_baseline:
            return Outcome(update_baseline(linters, name, root, args.allow_grow), 1, 0)
        return Outcome(gate(linters, name, root), 1, 0)
    except Unavailable as error:
        # [EN] Running all: a missing runtime is skipped and said so. Asked for by name: exit 2.
        # [CN] 运行全部时缺少环境则跳过并说明；点名运行时退出码 2。
        say(f"{'ERROR' if asked else 'SKIP'} {name}: {error}")
        return Outcome(0, 0, int(asked))
    except SampleError as error:
        fail(name, error)
        return Outcome(1, 1, 0)
    # [EN] Whatever an adapter raises, it is never "new findings". [CN] 适配器抛出的任何异常都不算"新结果"。
    except Exception as error:
        # [EN] Exit 2 for everything else, with the traceback when it is not an expected tool failure.
        # [CN] 其余一律退出码 2；非预期的工具错误同时打印调用栈。
        if not isinstance(error, (ToolError, OSError)):
            say(traceback.format_exc().rstrip())
        say(f"ERROR {name}: {type(error).__name__}: {error}")
        return Outcome(0, 0, 1)


def run_linters(linters, root, args):
    """[EN] The gate, or the baseline update, over the selected linters. [CN] 对选中的 linter 运行门禁或更新基线。"""
    if args.update_baseline and os.environ.get("GITHUB_ACTIONS"):
        # [EN] CI only checks a baseline; it is changed by a commit someone made. [CN] CI 只检查基线；基线只能由人提交修改。
        say("ERROR --update-baseline is refused under GitHub Actions: change the baseline on your machine and commit it")
        return 2
    names = [args.update_baseline] if args.update_baseline else (args.only or list(linters))
    outcomes = [(name, check_linter(linters, name, root, args)) for name in names]
    skipped = [name for name, outcome in outcomes if not outcome.ran and not outcome.broken]
    if skipped:
        print(f"not checked (skipped): {', '.join(skipped)}", file=sys.stderr)
    broken = sum(outcome.broken for _, outcome in outcomes)
    if not broken and not any(outcome.ran for _, outcome in outcomes):
        print("ERROR nothing was checked: every selected linter was skipped", file=sys.stderr)
        return 2
    return exit_code(broken, sum(outcome.problems for _, outcome in outcomes))


def main():
    """[EN] Command line. [CN] 命令行。"""
    linters = load_linters()
    args = parse_arguments(linters)
    root = args.root.resolve()
    if args.list:
        return list_linters(linters)
    if args.changed:
        print(f"languages={json.dumps(changed_languages(linters, root, *args.changed))}")
        return 0
    if args.self_test:
        return self_test(linters, args.only or list(linters))
    return run_linters(linters, root, args)


if __name__ == "__main__":
    try:
        sys.exit(main())
    # [EN] A crash of this script must not look like "new findings" (exit 1). [CN] 本脚本崩溃不能被当作"新结果"（退出码 1）。
    except Exception:
        say(traceback.format_exc().rstrip())
        sys.exit(2)
