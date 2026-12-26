# [EN] ESLint with typescript-eslint. The toolchain is lint/eslint/package-lock.json (every package pinned with its SHA-512),
#      installed into the download cache, never into the repository. Needs Node.js 22 or newer.
# [CN] ESLint 与 typescript-eslint。工具链由 lint/eslint/package-lock.json 固定（每个包带 SHA-512），安装到下载缓存而不是仓库中。
"""ESLint adapter of scripts/lint.py."""

import hashlib
import shutil

from cyl_lint import Finding, Unavailable

NAME = "ts"
TOOL = "ESLint 10.17.0, typescript-eslint 8.77.0"


def match(path):
    """[EN] The files of this linter. [CN] 本 linter 的文件。"""
    return path.endswith((".js", ".mjs", ".ts", ".tsx"))


def install(ctx):
    """[EN] `npm ci` of the locked packages, once per lock file. [CN] 按锁文件安装一次。"""
    if not shutil.which("npm"):
        raise Unavailable("Node.js (npm) is not installed")
    source = ctx.lint / "eslint"
    lock = hashlib.sha256((source / "package-lock.json").read_bytes()).hexdigest()[:16]
    folder = ctx.cache() / f"eslint-{lock}"
    if not (folder / ".complete").is_file():
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)
        for name in ("package.json", "package-lock.json"):
            shutil.copy(source / name, folder / name)
        ctx.run(["npm", "ci", "--ignore-scripts", "--no-audit", "--no-fund"], ok=(0,), cwd=folder)
        (folder / ".complete").write_text("", encoding="utf-8")
    shutil.copy(source / "eslint.config.mjs", folder / "eslint.config.mjs")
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
