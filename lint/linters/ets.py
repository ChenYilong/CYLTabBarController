# [EN] ArkTS (.ets): no linter runs here. DevEco Studio's codelinter needs the IDE, and its command line tools need a Huawei
#      account to download, so there is no pinned download for CI (docs/Lint.md). `--only ets` exits 2; a full run says SKIP.
# [CN] ArkTS（.ets）：此处不运行任何 linter。DevEco Studio 的 codelinter 依赖 IDE，命令行工具需华为账号下载，CI 没有可固定的下载
#      （docs/Lint.md）。`--only ets` 退出码 2；全量运行时提示 SKIP。
"""[EN] ArkTS placeholder of scripts/lint.py. [CN] scripts/lint.py 的 ArkTS 占位模块。"""

NAME = "ets"
TOOL = "codelinter (DevEco Studio)"
MANUAL = "ArkTS has no headless, pinnable linter; run codelinter in DevEco Studio (docs/Lint.md)"


def match(path):
    """[EN] The files that stay unchecked. [CN] 未被检查的文件。"""
    return path.endswith(".ets")
