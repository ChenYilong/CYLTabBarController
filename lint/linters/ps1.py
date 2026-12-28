# [EN] PSScriptAnalyzer on the PowerShell scripts. PowerShell and the analyzer module are pinned downloads; `pwsh` from
#      PATH is used only on a platform that has no pin.
# [CN] 对 PowerShell 脚本运行 PSScriptAnalyzer。PowerShell 与分析模块都用固定版本下载；仅当当前平台没有固定版本时才用 PATH 中的 `pwsh`。
"""[EN] PSScriptAnalyzer adapter of scripts/lint.py. [CN] scripts/lint.py 的 PSScriptAnalyzer 适配器。"""

import shutil

from cyl_lint import Finding, Unavailable

NAME = "ps1"
TOOL = "PSScriptAnalyzer 1.25.0"
MODULE = {"any": ("https://www.powershellgallery.com/api/v2/package/PSScriptAnalyzer/1.25.0",
                  "14e634c828eb98efb9f40b2918ba90f139ed5eccdf663a2a747736d996995d60")}
_RELEASE = "https://github.com/PowerShell/PowerShell/releases/download/v7.7.1/powershell-7.7.1"
SHELL = {"darwin-arm64": (f"{_RELEASE}-osx-arm64.tar.gz",
                          "3f52dfa9246041c054f5014f43662e0823c25ad4a0e61401c878ad15b7863e27"),
         "linux-x86_64": (f"{_RELEASE}-linux-x64.tar.gz",
                          "a65a8c81e51dbc4d4f492c737b0a0c635444107748bfb470b04819932dde79eb")}
# [EN] The analyzer has no `-LiteralPath`, so each name is escaped. [CN] 分析器没有 `-LiteralPath`，所以逐个转义文件名。
RUNNER = """param([string]$Module, [string]$Settings, [string]$Out, [string]$List)
$ErrorActionPreference = 'Stop'
Import-Module $Module
$found = @(foreach ($file in (Get-Content -LiteralPath $List)) {
    $path = [System.Management.Automation.WildcardPattern]::Escape($file)
    Invoke-ScriptAnalyzer -Path $path -Settings $Settings | ForEach-Object {
        [pscustomobject]@{ rule = $_.RuleName; file = $file; line = $_.Line; message = $_.Message }
    }
})
ConvertTo-Json -InputObject $found -Depth 3 | Set-Content -LiteralPath $Out
"""


def match(path):
    """[EN] The files of this linter. [CN] 本 linter 的文件。"""
    return path.endswith((".ps1", ".psm1", ".psd1")) and path != "lint/PSScriptAnalyzerSettings.psd1"


def run(ctx):
    """[EN] One analyzer run over every script. [CN] 对全部脚本运行一次分析器。"""
    if ctx.platform() in SHELL:
        shell = ctx.binary(ctx.fetch("pwsh", "7.7.1", SHELL) / "pwsh")
    else:
        shell = shutil.which("pwsh")
    if not shell:
        raise Unavailable("pwsh is not installed")
    package = ctx.fetch("psscriptanalyzer", "1.25.0", {"any": MODULE["any"]})
    runner, names, report = ctx.temp / "run.ps1", ctx.temp / "files.txt", ctx.temp / "pssa.json"
    runner.write_text(RUNNER, encoding="utf-8")
    names.write_text("".join(f"{name}\n" for name in ctx.files), encoding="utf-8")
    ctx.run([shell, "-NoProfile", "-NonInteractive", "-File", str(runner), "-Module",
             str(package / "PSScriptAnalyzer.psd1"), "-Settings", str(ctx.lint / "PSScriptAnalyzerSettings.psd1"),
             "-Out", str(report), "-List", str(names)], ok=(0,))
    return [Finding(item["rule"], item["file"], item["line"] or 0, item["message"])
            for item in ctx.json(ctx.report(report))]


_SAMPLE = "tool.ps1"
GOOD = {_SAMPLE: "function Get-CylName {\n    return 'cyl'\n}\nGet-CylName\n"}
BAD = {_SAMPLE: "try {\n    Get-Item -Path 'x'\n} catch { }\n"}
MORE = {_SAMPLE: "try {\n    Get-Item -Path 'x'\n} catch { }\ntry {\n    Get-Item -Path 'y'\n} catch { }\n"}
# [EN] `[1]` is a wildcard to PowerShell and a backtick its escape character: each file itself must be analysed (`a1.ps1` is the
#      clean file that `a[1].ps1` would match). The names with backticks check the pinned tools: an older pwsh skipped some.
# [CN] `[1]` 对 PowerShell 是通配符，反引号是其转义字符：每个文件本身都必须被分析（`a1.ps1` 是 `a[1].ps1` 会匹配到的干净文件）。
#      含反引号的文件名用来检查固定版本的工具：旧版 pwsh 会漏掉其中一些。
_ODD_NAMES = ("a[1].ps1", "a`[1].ps1", "a`]b.ps1", "x``.ps1", "c[d`]e.ps1")
ODD = (dict({name: BAD[_SAMPLE] for name in _ODD_NAMES}, **{"a1.ps1": GOOD[_SAMPLE]}), _ODD_NAMES)
# [EN] A script that does not parse (unclosed parenthesis) must be a finding. [CN] 无法解析的脚本（括号未闭合）必须报告。
BROKEN = {"broken.ps1": "function Get-CylName {\n    param([string]$Name\n    Write-Output $Name\n"}
