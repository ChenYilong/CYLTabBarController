# [EN] actionlint on the GitHub workflows, with the pinned ShellCheck for their `run:` scripts. Other YAML is not linted.
# [CN] 用 actionlint 检查 GitHub 工作流，`run:` 脚本交给固定版本的 ShellCheck。其他 YAML 不检查。
"""actionlint adapter of scripts/lint.py."""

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


def run(ctx):
    """[EN] One actionlint run over every workflow. [CN] 对全部工作流运行一次。"""
    binary = ctx.binary(ctx.fetch("actionlint", VERSION, PINS) / "actionlint")
    done = ctx.run([binary, f"-shellcheck={ctx.linter('sh').binary(ctx)}", "-pyflakes=", "-config-file",
                    str(ctx.lint / "actionlint.yaml"), "-format", "{{json .}}", "--", *ctx.files])
    return [Finding(item["kind"], ctx.relative(item["filepath"]), item["line"], item["message"])
            for item in ctx.json(done.stdout)]


_HEAD = "name: sample\non: push\njobs:\n  one:\n    runs-on: ubuntu-latest\n    steps:\n"
GOOD = {".github/workflows/sample.yml": _HEAD + "      - run: echo \"$HOME\"\n"}
BAD = {".github/workflows/sample.yml": _HEAD + "      - run: echo ${{ matrix.missing }}\n"}
MORE = {".github/workflows/sample.yml": _HEAD + "      - run: echo ${{ matrix.missing }}\n      - run: echo ${{ matrix.other }}\n"}
