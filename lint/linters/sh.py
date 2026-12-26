# [EN] ShellCheck, pinned, on every shell script (the iOS workflow's `shellcheck scripts/*.sh` stays as it is).
# [CN] 用固定版本的 ShellCheck 检查全部 shell 脚本（iOS 工作流里的 `shellcheck scripts/*.sh` 保持原样）。
"""[EN] ShellCheck adapter of scripts/lint.py. [CN] scripts/lint.py 的 ShellCheck 适配器。"""

from cyl_lint import Finding

NAME = "sh"
VERSION = "0.12.0"
TOOL = f"ShellCheck {VERSION}"
_RELEASE = f"https://github.com/koalaman/shellcheck/releases/download/v{VERSION}/shellcheck-v{VERSION}"
PINS = {"darwin-arm64": (f"{_RELEASE}.darwin.aarch64.tar.gz",
                         "c014f7e5f766d68c9ce6f2cd322f8c2b7e531dc7ad7f008b30ec76b6d606a307"),
        "linux-x86_64": (f"{_RELEASE}.linux.x86_64.tar.gz",
                         "11b3672390576d2dc9d7172d52d51a90f917100b07e0f840a1a96bcc6bc9294e")}


# [EN] No .shellcheckrc and no SHELLCHECK_OPTS of the developer: the same answer everywhere.
# [CN] 不读取开发者的 .shellcheckrc 与 SHELLCHECK_OPTS，各处结果一致。
NO_RC = {"SHELLCHECK_OPTS": "--norc"}


def match(path):
    """[EN] The files of this linter. [CN] 本 linter 的文件。"""
    return path.endswith(".sh") or path.startswith(".githooks/")


def binary(ctx):
    """[EN] The pinned ShellCheck (also used by actionlint). [CN] 固定版本的 ShellCheck（actionlint 也使用）。"""
    return ctx.binary(ctx.fetch("shellcheck", VERSION, PINS) / f"shellcheck-v{VERSION}" / "shellcheck")


def run(ctx):
    """[EN] One ShellCheck run over every script. [CN] 对全部脚本运行一次。"""
    done = ctx.run([binary(ctx), "--norc", "-f", "json1", "--", *ctx.files], env=NO_RC)
    return [Finding(f"SC{item['code']}", item["file"], item["line"], item["message"])
            for item in ctx.json(done.stdout)["comments"]]


_SAMPLE = "tool.sh"
GOOD = {_SAMPLE: "#!/usr/bin/env bash\necho \"$1\"\n"}
BAD = {_SAMPLE: "#!/usr/bin/env bash\necho $1\n"}
MORE = {_SAMPLE: "#!/usr/bin/env bash\necho $1\necho $2\n"}
# [EN] A developer's rc file must not change the result. [CN] 开发者的 rc 文件不得改变结果。
PERSONAL = ({".shellcheckrc": "disable=SC2086\n"}, BAD)
# [EN] Root files whose names look like options must be linted. [CN] 根目录下像命令行选项的文件名必须被检查。
DASH = {"--rcfile=x.sh": BAD[_SAMPLE], "-x.sh": BAD[_SAMPLE], "x.sh": "#!/bin/sh\ndisable=all\n"}
# [EN] A file name must not start a workflow command in the output. [CN] 文件名不得在输出中引出工作流命令。
INJECT = {"a\n::notice::injected.sh": BAD[_SAMPLE]}
