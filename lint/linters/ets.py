# [EN] ArkTS (.ets): no linter runs here. DevEco Studio's codelinter runs from a command line without the IDE being open, but only on
#      Windows where DevEco Studio is installed, and Linux is not verified, so it is not a job for a CI runner. Judge a run by the
#      findings in its report, not by its exit code (docs/Lint.md). `--only ets` exits 2; a full run says SKIP.
# [CN] ArkTS（.ets）：此处不运行任何 linter。DevEco Studio 的 codelinter 可以在命令行运行，不必打开 IDE，但只在装有 DevEco Studio 的
#      Windows 上可用，Linux 未验证，所以它不是 CI runner 的 job。按报告中的结果判断，不要按退出码（docs/Lint.md）。
#      `--only ets` 退出码 2；全量运行时提示 SKIP。
"""[EN] ArkTS placeholder of scripts/lint.py. [CN] scripts/lint.py 的 ArkTS 占位模块。"""

NAME = "ets"
TOOL = "codelinter (DevEco Studio)"
MANUAL = ("codelinter runs without the IDE, but only on Windows with DevEco Studio, not on a CI runner; "
          "judge it by its report, not its exit code (docs/Lint.md)")


def match(path):
    """[EN] The files that stay unchecked. [CN] 未被检查的文件。"""
    return path.endswith(".ets")
