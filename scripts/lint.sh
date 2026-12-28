#!/usr/bin/env bash
# [EN] Every linter of this repository, the same way locally and in CI (docs/Lint.md):
#        bash scripts/lint.sh                          # all that can run here
#        bash scripts/lint.sh --only swift             # one: swift kotlin ts dart ets py sh yaml ps1 ast-grep
#        bash scripts/lint.sh --list
#        bash scripts/lint.sh --update-baseline swift  # drop baseline rows that are no longer found
#        bash scripts/lint.sh --update-baseline swift --allow-grow  # also accept the findings not in the baseline
#        bash scripts/lint.sh --self-test              # prove the gate with invented samples
#      Exit 0: clean; 1: new findings, unused baseline rows or a failed rule sample; 2: a tool could not run, or nothing was checked.
# [CN] 本仓库的全部 linter，本地与 CI 用法一致（docs/Lint.md）。退出码 0：干净；1：有新结果、多余的基线行或规则样例失败；2：工具无法运行，或什么都没有检查。
set -euo pipefail
command -v python3 > /dev/null || { echo "error: python3 is required" >&2; exit 2; }
exec python3 -I "$(dirname "$0")/lint.py" "$@"
