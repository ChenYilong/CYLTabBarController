# [EN] ast-grep with this repository's own rules (lint/rules), each written from a bug it had. The samples of every rule are
#      tested first: the bad one must be reported, the good one must not.
# [CN] 用 ast-grep 运行本仓库自己的规则（lint/rules，每条来自一个真实 bug）；先测样例：坏样例必须报告，好样例不得报告。
"""[EN] ast-grep adapter of scripts/lint.py. [CN] scripts/lint.py 的 ast-grep 适配器。"""

import shutil

from cyl_lint import Finding, SampleError

NAME = "ast-grep"
VERSION = "0.51.4"
TOOL = f"ast-grep {VERSION}"
_RELEASE = f"https://github.com/ast-grep/ast-grep/releases/download/{VERSION}/app"
PINS = {"darwin-arm64": (f"{_RELEASE}-aarch64-apple-darwin.zip",
                         "84f40ecf1732d4c3adf62a1a5e4b4d02f825f05cf82acdfcd71a85e7100fea2c"),
        "linux-x86_64": (f"{_RELEASE}-x86_64-unknown-linux-gnu.zip",
                         "d45e3e09868fe7feda84a8d3ea507529c651b5a251e4a39b628a4030180b02e1")}


def match(path):
    """[EN] The files of the rules' languages. [CN] 规则所用语言的文件。"""
    return path.endswith((".swift", ".kt", ".kts"))


def run(ctx):
    """[EN] Tests the samples, then scans. [CN] 先测样例，再扫描。"""
    binary = ctx.binary(ctx.fetch("ast-grep", VERSION, PINS) / "ast-grep")
    rules = ctx.work / ".cyl-lint"
    for name in ("rules", "tests"):
        shutil.copytree(ctx.lint / name, rules / name, ignore=shutil.ignore_patterns("._*"))
    shutil.copy(ctx.lint / "sgconfig.yml", rules / "sgconfig.yml")
    missing = [r.stem for r in (rules / "rules").glob("*.yml") if not (rules / "tests" / f"{r.stem}-test.yml").is_file()]
    if missing:
        raise SampleError(f"no sample in lint/tests for: {', '.join(missing)}")
    test = ctx.run([binary, "test", "-c", ".cyl-lint/sgconfig.yml", "--skip-snapshot-tests"], ok=(0, 1, 4))
    if test.returncode:
        raise SampleError(f"a rule sample failed:\n{test.stdout.strip()[-1500:]}")
    # [EN] ast-grep skips hidden folders unless told not to. [CN] ast-grep 默认跳过隐藏目录。
    done = ctx.run([binary, "scan", "-c", ".cyl-lint/sgconfig.yml", "--json=compact", "--no-ignore", "hidden", "."])
    return [Finding(item["ruleId"], ctx.relative(item["file"]), item["range"]["start"]["line"] + 1, item["message"])
            for item in ctx.json(done.stdout)]


GOOD = {"CYLTabBarController/Sample.swift": "var bar: Bar { unsafeBitCast(source, to: Bar.self) }\n"}
BAD = {"CYLTabBarController/Sample.swift": "var bar: Bar { unsafeDowncast(source, to: Bar.self) }\n"}
MORE = {"CYLTabBarController/Sample.swift": "var bar: Bar { unsafeDowncast(source, to: Bar.self) }\n"
                                            "var tab: Tab { unsafeDowncast(source, to: Tab.self) }\n"}
# [EN] A source in a folder whose name starts with a dot is scanned too. [CN] 名称以点开头的目录中的源码同样扫描。
ODD = ({"CYLTabBarController/.hidden/Sample.swift": BAD["CYLTabBarController/Sample.swift"]},
       ("CYLTabBarController/.hidden/Sample.swift",))
