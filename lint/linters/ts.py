# [EN] ESLint with typescript-eslint. The toolchain is lint/eslint/package-lock.json (every package pinned with its SHA-512),
#      installed anew in each run's temporary folder, never into the repository; npm checks every package against the lock.
#      Needs Node.js 22 or newer.
# [CN] ESLint 与 typescript-eslint。工具链由 lint/eslint/package-lock.json 固定（每个包带 SHA-512），每次运行安装到临时目录而不是仓库中，
#      npm 按锁文件校验每个包。
"""[EN] ESLint adapter of scripts/lint.py. [CN] scripts/lint.py 的 ESLint 适配器。"""

import shutil

from cyl_lint import Finding, Unavailable

NAME = "ts"
TOOL = "ESLint 10.17.0, typescript-eslint 8.77.0"


def match(path):
    """[EN] The files of this linter. [CN] 本 linter 的文件。"""
    return path.endswith((".js", ".mjs", ".ts", ".tsx"))


def install(ctx):
    """[EN] `npm ci` of the locked packages into this run's folder; the downloads are cached. [CN] 按锁文件安装到本次运行目录。"""
    if not shutil.which("npm"):
        raise Unavailable("Node.js (npm) is not installed")
    source = ctx.lint / "eslint"
    folder = ctx.temp / "eslint"
    folder.mkdir()
    for name in ("package.json", "package-lock.json", "eslint.config.mjs"):
        shutil.copy(source / name, folder / name)
    ctx.run(["npm", "ci", "--ignore-scripts", "--no-audit", "--no-fund", "--prefer-offline",
             "--cache", str(ctx.cache() / "npm")], ok=(0,), cwd=folder)
    return folder


def run(ctx):
    """[EN] One ESLint run over every file. [CN] 对全部文件运行一次 ESLint。"""
    folder = install(ctx)
    report = ctx.temp / "eslint.json"
    ctx.run([str(folder / "node_modules" / ".bin" / "eslint"), "-c", str(folder / "eslint.config.mjs"), "-f", "json",
             "-o", str(report), "--no-warn-ignored", "--", *ctx.files])
    return [Finding(message["ruleId"] or "parse-error", ctx.relative(result["filePath"]), message.get("line", 0),
                    message["message"])
            for result in ctx.json(ctx.report(report)) for message in result["messages"]]


GOOD = {"src/sample.ts": "export function first(items: string[]): string {\n  return items[0] ?? '';\n}\n",
        "src/sample.js": "export function same(a, b) {\n  return a === b;\n}\n"}
BAD = {"src/sample.ts": "export function first(items: string[]): string {\n  return items[0]!;\n}\n",
       "src/sample.js": "export function same(a, b) {\n  return a == b;\n}\n"}
MORE = {"src/sample.js": "export function same(a, b) {\n  return a == b;\n}\nexport const other = { key: 1, key: 2 };\n"}
# [EN] Root files whose names look like options must be linted. [CN] 根目录下像命令行选项的文件名必须被检查。
DASH = {"--ignore-pattern=x.js": BAD["src/sample.js"], "-x.js": BAD["src/sample.js"]}
