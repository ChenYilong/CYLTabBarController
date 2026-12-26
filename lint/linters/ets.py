# [EN] ArkTS (.ets): no linter runs here. DevEco Studio's codelinter runs from a command line without the IDE being open, but only on
#      Windows where DevEco Studio is installed, and Linux is not verified, so it is not a job for a CI runner. Its exit code says
#      little, and an empty report can be a failure: count the findings in the report and also check its log (docs/Lint.md).
#      "Some error occurred during linting" means nothing was checked, and "performanceAgent detailCount is N" is 0 when the path
#      has a space. `--only ets` exits 2; a full run says SKIP.
# [CN] ArkTS（.ets）：此处不运行任何 linter。DevEco Studio 的 codelinter 可以在命令行运行，不必打开 IDE，但只在装有 DevEco Studio 的
#      Windows 上可用，Linux 未验证，所以它不是 CI runner 的 job。退出码说明不了什么，空报告也可能是失败：既要数报告中的结果，也要查看
#      日志（docs/Lint.md）。"Some error occurred during linting" 表示什么都没有检查；路径含空格时
#      "performanceAgent detailCount is N" 为 0。`--only ets` 退出码 2；全量运行时提示 SKIP。
"""[EN] ArkTS placeholder of scripts/lint.py. [CN] scripts/lint.py 的 ArkTS 占位模块。"""

NAME = "ets"
TOOL = "codelinter (DevEco Studio)"
MANUAL = ("codelinter runs without the IDE, only on Windows with DevEco Studio, not on a CI runner: count the findings in its "
          "report AND check its log ('Some error occurred during linting' means nothing was checked; "
          "'performanceAgent detailCount is N' is 0 when the path has a space); docs/Lint.md")


def match(path):
    """[EN] The files that stay unchecked. [CN] 未被检查的文件。"""
    return path.endswith(".ets")
