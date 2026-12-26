# [EN] SwiftLint on the Swift sources, with SourceKit off: the same answer on macOS and Linux (the static binary).
# [CN] 对 Swift 源码运行 SwiftLint（关闭 SourceKit），macOS 与 Linux（静态二进制）结果一致。
"""[EN] SwiftLint adapter of scripts/lint.py. [CN] scripts/lint.py 的 SwiftLint 适配器。"""

from cyl_lint import Finding

NAME = "swift"
VERSION = "0.65.1"
TOOL = f"SwiftLint {VERSION}"
_RELEASE = f"https://github.com/realm/SwiftLint/releases/download/{VERSION}"
PINS = {"darwin-arm64": (f"{_RELEASE}/portable_swiftlint.zip",
                         "c1e429b0599cf1b516f369a2d9ec04eaf0e436f3c12b637df8851fa52ff694d0"),
        "linux-x86_64": (f"{_RELEASE}/swiftlint_linux_amd64.zip",
                         "caeed6f4a679c35539ffaf124f6c4ab4a8416917f7d8796279dc52b74026059d")}
BINARIES = {"darwin-arm64": "swiftlint", "linux-x86_64": "swiftlint-static"}


def match(path):
    """[EN] The files of this linter. [CN] 本 linter 的文件。"""
    return path.endswith(".swift")


def run(ctx):
    """[EN] One SwiftLint run over every file; exit 2 means serious findings. [CN] 退出码 2 表示有严重结果。"""
    folder = ctx.fetch("swiftlint", VERSION, PINS)
    binary = ctx.binary(folder / BINARIES[ctx.platform()])
    done = ctx.run([binary, "lint", "--no-cache", "--quiet", "--config", str(ctx.lint / "swiftlint.yml"),
                    "--reporter", "json", "--", *ctx.files], ok=(0, 2), env={"SWIFTLINT_DISABLE_SOURCEKIT": "1"})
    return [Finding(item["rule_id"], ctx.relative(item["file"]), item.get("line") or 0, item["reason"])
            for item in ctx.json(done.stdout)]


GOOD = {"Sources/Sample.swift": "func first(_ items: [Int]) -> Int {\n    items.first ?? 0\n}\n"}
BAD = {"Sources/Sample.swift": "func first(_ items: [Int]) -> Int {\n    items.first!\n}\n"}
MORE = {"Sources/Sample.swift": "func first(_ items: [Int]) -> Int {\n    items.first!\n}\nfunc last(_ items: [Int]) -> Int {\n    items.last!\n}\n"}
# [EN] A change to only this file must still select the linter. [CN] 只改这个文件时仍须选中本 linter。
UNICODE = "中文.swift"
# [EN] Root files whose names look like options must be linted. [CN] 根目录下像命令行选项的文件名必须被检查。
DASH = {"--config=x.swift": BAD["Sources/Sample.swift"], "-x.swift": BAD["Sources/Sample.swift"]}
