# [EN] ruff on the Python scripts.
# [CN] 用 ruff 检查 Python 脚本。
"""[EN] ruff adapter of scripts/lint.py. [CN] scripts/lint.py 的 ruff 适配器。"""

from cyl_lint import Finding

NAME = "py"
VERSION = "0.17.8"
TOOL = f"ruff {VERSION}"
_RELEASE = f"https://github.com/astral-sh/ruff/releases/download/{VERSION}/ruff"
PINS = {"darwin-arm64": (f"{_RELEASE}-aarch64-apple-darwin.tar.gz",
                         "4a03725c823daa642e533db3a50b8d76b11149626ec39b0bcc1ad4b356704f5b"),
        "linux-x86_64": (f"{_RELEASE}-x86_64-unknown-linux-gnu.tar.gz",
                         "eb8f0373b712c82e328f85665d1db98ca3442c7e3a7bf6ba64bc9cbaaf94d5d5")}
TRIPLES = {"darwin-arm64": "ruff-aarch64-apple-darwin", "linux-x86_64": "ruff-x86_64-unknown-linux-gnu"}


def match(path):
    """[EN] The files of this linter. [CN] 本 linter 的文件。"""
    return path.endswith(".py")


def run(ctx):
    """[EN] One ruff run over every script. [CN] 对全部脚本运行一次。"""
    folder = ctx.fetch("ruff", VERSION, PINS)
    binary = ctx.binary(folder / TRIPLES[ctx.platform()] / "ruff")
    done = ctx.run([binary, "check", "--no-cache", "--config", str(ctx.lint / "ruff.toml"), "--output-format", "json",
                    "--", *ctx.files])
    return [Finding(item["code"] or "syntax", ctx.relative(item["filename"]), item["location"]["row"], item["message"])
            for item in ctx.json(done.stdout)]


_SAMPLE = "tool.py"
GOOD = {_SAMPLE: "def total(values):\n    return sum(values)\n"}
BAD = {_SAMPLE: "def add(value, into=[]):\n    into.append(value)\n    return into\n"}
MORE = {_SAMPLE: "def add(value, into=[]):\n    into.append(value)\n    return into\n\n\ndef put(value, into={}):\n    into[value] = 1\n    return into\n"}
# [EN] Root files whose names look like options must be linted. [CN] 根目录下像命令行选项的文件名必须被检查。
DASH = {"--config=x.py": BAD[_SAMPLE], "-x.py": BAD[_SAMPLE]}
