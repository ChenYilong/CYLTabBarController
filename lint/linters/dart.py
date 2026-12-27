# [EN] `dart analyze` with each package's analysis_options.yaml (flutter_lints plus the stricter settings). A `flutter` on PATH
#      is used; only Linux has a pinned download for when there is none, which is what CI does, so macOS needs a Flutter on
#      PATH. Nothing checks that a local Flutter is the pinned version, and no pubspec.lock is committed, so the packages
#      resolve at run time: findings can differ between machines and days.
# [CN] 按各包的 analysis_options.yaml 运行 `dart analyze`（flutter_lints 加严格设置）。优先用 PATH 中的 flutter；只有 Linux 固定了
#      下载版本（CI 用它），macOS 需要 PATH 中有 Flutter。本机 Flutter 版本不做检查，仓库也没有提交 pubspec.lock，依赖在运行时解析：
#      不同机器、不同日期的结果可能不同。
"""[EN] Dart analyzer adapter of scripts/lint.py. [CN] scripts/lint.py 的 Dart 分析器 适配器。"""

import re
import shutil
from pathlib import Path

from cyl_lint import Finding, ToolError, Unavailable

NAME = "dart"
VERSION = "3.47.9"
TOOL = f"dart analyze (Flutter {VERSION})"
PINS = {"linux-x86_64": ("https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/"
                         f"flutter_linux_{VERSION}-stable.tar.xz",
                         "25ed8c3c29d51a7353f2a944310b478af8214920639524b19c50a19e6c044c5a")}

_PUBSPEC = "pubspec.yaml"
_OPTIONS = "analysis_options.yaml"
_SETTINGS = (_OPTIONS, _PUBSPEC)


def match(path):
    """[EN] The files of this linter. [CN] 本 linter 的文件。"""
    return path.endswith(".dart")


def triggers(path):
    """[EN] Other files whose change changes the answer. [CN] 会影响结果的其他文件。"""
    return path.rsplit("/", 1)[-1] in _SETTINGS


def packages(every):
    """[EN] Folders that have both a pubspec.yaml and an analysis_options.yaml. [CN] 同时含两种配置文件的目录。"""
    names = set(every)
    found = [name[:-len(_OPTIONS)] for name in every if name.endswith(_OPTIONS)]
    return sorted(folder for folder in found if folder + _PUBSPEC in names)


def extra(every):
    """[EN] Everything inside the packages: the analyzer needs the whole package. [CN] 分析器需要整个包。"""
    folders = tuple(packages(every))
    return [name for name in every if folders and name.startswith(folders)]


def flutter(ctx):
    """[EN] The `flutter` command. [CN] 找到 flutter 命令。"""
    found = shutil.which("flutter")
    if found:
        return Path(found).resolve()
    if ctx.platform() not in PINS:
        raise Unavailable("Flutter is not installed")
    return ctx.fetch("flutter", VERSION, PINS, keep=True) / "flutter" / "bin" / "flutter"


def run(ctx):
    """[EN] `pub get` in every package, then one analysis of the outer packages. [CN] 逐包 pub get 后分析外层包。"""
    command = flutter(ctx)
    folders = packages([str(p.relative_to(ctx.work)).replace("\\", "/") for p in ctx.work.rglob("*") if p.is_file()])
    if not folders:
        raise ToolError("no package with pubspec.yaml and analysis_options.yaml")
    for folder in folders:
        ctx.run([str(command), "--suppress-analytics", "pub", "get"], ok=(0,), cwd=ctx.work / folder)
    outer = [f for f in folders if not any(f != other and f.startswith(other) for other in folders)]
    done = ctx.run([str(command.parent / "dart"), "--suppress-analytics", "analyze", "--format=machine",
                    *[str(ctx.work / folder) for folder in outer]], ok=(0, 1, 2, 3))
    # [EN] The analyzer also reports on the two settings files of a package; a baseline can hold those rows too.
    # [CN] 分析器还会报告包的两个设置文件；这些结果同样可以写入基线。
    wanted = set(ctx.files) | {folder + name for folder in folders for name in _SETTINGS}
    findings, skipped = [], 0
    for line in (done.stdout + done.stderr).splitlines():
        parts = re.split(r"(?<!\\)\|", line)
        if len(parts) == 8 and parts[0] in ("INFO", "WARNING", "ERROR"):
            path = ctx.relative(parts[3])
            # [EN] An excluded path is not gated, but its finding still explains a non-zero exit code.
            # [CN] 已排除的路径不做门禁，但其中的结果同样解释了非零退出码。
            if ctx.excluded(path):
                skipped += 1
            elif path in wanted:
                findings.append(Finding(parts[2].lower(), path, int(parts[4]), parts[7].replace("\\|", "|")))
    if done.returncode != 0 and not findings and not skipped:
        raise ToolError(f"dart analyze exited {done.returncode}: {(done.stdout + done.stderr).strip()[-800:]}")
    return findings


_SAMPLE_PUBSPEC = "pkg/" + _PUBSPEC
_SAMPLE_OPTIONS = "pkg/" + _OPTIONS
_SAMPLE = "pkg/lib/sample.dart"
_PACKAGE = {_SAMPLE_PUBSPEC: "name: sample\nenvironment:\n  sdk: ^3.0.0\ndev_dependencies:\n  flutter_lints: ^6.0.0\n",
            _SAMPLE_OPTIONS: "include: package:flutter_lints/flutter.yaml\n"}
GOOD = dict(_PACKAGE, **{_SAMPLE: "int twice(int value) => value * 2;\n"})
BAD = dict(_PACKAGE, **{_SAMPLE: "void log() {\n  print('one');\n}\n"})
MORE = {_SAMPLE: "void log() {\n  print('one');\n  print('two');\n}\n"}
# [EN] A finding in the package's own settings file (an unknown rule here) is reported like any other.
# [CN] 包自身设置文件中的结果（这里是不存在的规则）与其他结果一样报告。
ODD = (dict(GOOD, **{_SAMPLE_OPTIONS: "include: package:flutter_lints/flutter.yaml\n"
                                      "linter:\n  rules:\n    - no_such_lint_rule\n"}),
       (_SAMPLE_OPTIONS,))
# [EN] `**/pubspec.yaml` is excluded: its finding (a missing asset) is not gated, and the analyzer's exit code is no error.
# [CN] `**/pubspec.yaml` 已排除：其中的结果（资源文件缺失）不做门禁，分析器的非零退出码也不算错误。
EXCLUDED = dict(GOOD, **{_SAMPLE_PUBSPEC: _PACKAGE[_SAMPLE_PUBSPEC] + "flutter:\n  assets:\n    - assets/missing.png\n"})
