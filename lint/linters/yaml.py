# [EN] actionlint on the GitHub workflows, with the pinned ShellCheck for their `run:` scripts. Other YAML is not linted.
# [CN] 用 actionlint 检查 GitHub 工作流，`run:` 脚本交给固定版本的 ShellCheck。其他 YAML 不检查。
"""[EN] actionlint adapter of scripts/lint.py. [CN] scripts/lint.py 的 actionlint 适配器。"""

import re

from cyl_lint import Finding

NAME = "yaml"
VERSION = "1.7.12"
TOOL = f"actionlint {VERSION} (workflows)"
_RELEASE = f"https://github.com/rhysd/actionlint/releases/download/v{VERSION}/actionlint_{VERSION}"
PINS = {"darwin-arm64": (f"{_RELEASE}_darwin_arm64.tar.gz",
                         "aba9ced2dee8d27fecca3dc7feb1a7f9a52caefa1eb46f3271ea66b6e0e6953f"),
        "linux-x86_64": (f"{_RELEASE}_linux_amd64.tar.gz",
                         "8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8")}


def match(path):
    """[EN] The files of this linter. [CN] 本 linter 的文件。"""
    return path.startswith(".github/workflows/") and path.endswith((".yml", ".yaml"))


def rule_of(item):
    """[EN] ShellCheck findings all come with the kind `shellcheck` and the line of `run:`, so the SC code is added.
    [CN] ShellCheck 的结果类型都是 `shellcheck`、行号都是 `run:` 行，所以加上 SC 编号。
    """
    code = re.search(r"\bSC\d+\b", item["message"]) if item["kind"] == "shellcheck" else None
    return f"shellcheck:{code.group()}" if code else item["kind"]


def run(ctx):
    """[EN] One actionlint run over every workflow. [CN] 对全部工作流运行一次。"""
    binary = ctx.binary(ctx.fetch("actionlint", VERSION, PINS) / "actionlint")
    done = ctx.run([binary, f"-shellcheck={ctx.linter('sh').binary(ctx)}", "-pyflakes=", "-config-file",
                    str(ctx.lint / "actionlint.yaml"), "-format", "{{json .}}", "--", *ctx.files],
                   env=ctx.linter("sh").NO_RC)
    return [Finding(rule_of(item), ctx.relative(item["filepath"]), item["line"], item["message"])
            for item in ctx.json(done.stdout)]


_HEAD = "name: sample\non: push\njobs:\n  one:\n    runs-on: ubuntu-latest\n    steps:\n"
GOOD = {".github/workflows/sample.yml": _HEAD + "      - run: echo \"$HOME\"\n"}
BAD = {".github/workflows/sample.yml": _HEAD + "      - run: echo ${{ matrix.missing }}\n"}
MORE = {".github/workflows/sample.yml": _HEAD + "      - run: echo ${{ matrix.missing }}\n      - run: echo ${{ matrix.other }}\n"}
# [EN] A developer's rc file must not change the result. [CN] 开发者的 rc 文件不得改变结果。
PERSONAL = ({".shellcheckrc": "disable=SC2086\n"},
            {".github/workflows/sample.yml": _HEAD + "      - run: echo $1\n"})
# [EN] Replacing one ShellCheck finding of a `run:` script by another must fail. [CN] `run:` 脚本中换成另一条 ShellCheck 结果必须失败。
SWAP = ({".github/workflows/sample.yml": _HEAD + "      - run: |\n          echo $1\n"},
        {".github/workflows/sample.yml": _HEAD + "      - run: |\n          x=`date`\n          echo \"$x\"\n"},
        "shellcheck:SC2006")
