#!/bin/bash
# Usage: scripts/ci-changes.sh <workflow file name> <before commit> <head commit>      (e.g. ios.yml)
#
# [EN] The decision of the `changes` job of every CI workflow (owner, 2026-12-02; reworked the same day): prints `code=true` (the CI jobs run) or
#      `code=false` (they are skipped). `code=false` only when (1) `scripts/ci-docs-only.sh` says every file of this push (before to head) is a
#      document, AND (2) the before commit has at least one run of this workflow and none of them is red (`failure`, `timed_out`,
#      `startup_failure`) or `cancelled` (GitHub API; needs GH_TOKEN). A run that is queued, in progress or successful does NOT force the jobs
#      to run: the macOS queue keeps the before run unfinished for hours, and the old rule "the before run must be completed and green" made
#      every documents push run the full CI (bug found 2026-12-02). `code=true` otherwise: no before commit (first push, manual run), an unknown
#      or force-pushed before commit, no run found, an API error, or a red or cancelled before run, so a documents commit on top of a red
#      commit never turns the branch green. A skipped documents head proves nothing about the code: read the runs of the last code commit.
#      Needs `concurrency: cancel-in-progress: false` in the workflow, or the documents run would cancel the code run of the previous head.
#      Never use a skip marker in a commit.
# [CN] 每个 CI 工作流的 `changes` job 的判断（owner，2026-12-02，当天改写）：输出 `code=true`（CI job 运行）或 `code=false`（跳过）。
#      只有同时满足 (1) `scripts/ci-docs-only.sh` 判定本次推送（before 到 head）的每个文件都是文档，且 (2) before 提交上该工作流至少有一次运行，
#      并且没有红色（`failure`、`timed_out`、`startup_failure`）或 `cancelled` 的运行（GitHub API，需要 GH_TOKEN）时才输出 `code=false`。
#      排队中、运行中或成功的运行不会强制 job 运行：macOS 排队会让 before 的运行数小时未结束，旧规则“before 必须已完成且为绿”会让每次文档推送
#      都跑全量 CI（2026-12-02 发现的 bug）。其他情况都是 `code=true`：没有 before 提交、before 未知或被强制推送覆盖、找不到运行、API 出错、
#      before 的运行为红或已取消，因此文档提交永远不会把红色分支变绿。被跳过的文档 head 不能证明代码没问题：请看最后一个代码提交的运行。
#      工作流必须设置 `concurrency: cancel-in-progress: false`，否则文档运行会取消上一个 head 的代码运行。提交信息中不要使用任何跳过标记。
set -euo pipefail
WORKFLOW="${1:?workflow file name}"
BEFORE="${2:-}"
HEAD_SHA="${3:-HEAD}"
DIR="$(cd "$(dirname "$0")" && pwd)"
CODE=true
if [ -n "$BEFORE" ] && [ "$(bash "$DIR/ci-docs-only.sh" "$BEFORE" "$HEAD_SHA")" = "docs_only=true" ]; then
    # Conclusions of every run of this workflow for the before commit: "total bad" (bad = red or cancelled). Any error gives "0 0", so the jobs run.
    COUNTS="$(gh api "repos/${GITHUB_REPOSITORY:?}/actions/workflows/$WORKFLOW/runs?head_sha=$BEFORE" \
        --jq '[.workflow_runs[] | .conclusion] | "\(length) \([.[] | select(. == "failure" or . == "timed_out" or . == "startup_failure" or . == "cancelled")] | length)"' 2> /dev/null || echo "0 0")"
    TOTAL="${COUNTS% *}"
    BAD="${COUNTS#* }"
    if [ "${TOTAL:-0}" -gt 0 ] && [ "${BAD:-1}" -eq 0 ]; then
        CODE=false
    fi
fi
echo "code=$CODE"
echo "Run the CI jobs: $CODE (workflow: $WORKFLOW, before: ${BEFORE:-none}, head: $HEAD_SHA)" >&2
