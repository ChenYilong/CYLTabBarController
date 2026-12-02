#!/bin/bash
# Usage: scripts/ci-changes.sh <workflow file name> <before commit> <head commit>      (e.g. ios.yml)
#
# [EN] The decision of the `changes` job of every CI workflow (owner, 2026-12-02): prints `code=true` (the CI jobs run) or `code=false` (they
#      are skipped). `code=false` only when (1) `scripts/ci-docs-only.sh` says every file of this push (before to head) is a document, AND (2) a
#      completed run of this workflow for the before commit has the conclusion `success` (GitHub API; needs GH_TOKEN). Any other case is
#      `code=true`: no before commit (first push, manual run), an unknown or force-pushed before commit, or a before commit whose run was red,
#      cancelled or never finished, so a documents commit on top of a red commit never turns the branch green. Never use a skip marker in a commit.
# [CN] 每个 CI 工作流的 `changes` job 的判断：输出 `code=true`（CI job 运行）或 `code=false`（跳过）。只有同时满足 (1) `scripts/ci-docs-only.sh`
#      判定本次推送（before 到 head）的每个文件都是文档，且 (2) 该工作流在 before 提交上有已完成且结论为 `success` 的运行（GitHub API，需要 GH_TOKEN）
#      时才输出 `code=false`。其他情况都是 `code=true`：没有 before 提交（首次推送、手动运行）、before 未知或被强制推送覆盖、或 before 的运行为红、
#      已取消或未结束，因此文档提交永远不会把红色分支变绿。提交信息中不要使用任何跳过标记。
set -euo pipefail
WORKFLOW="${1:?workflow file name}"
BEFORE="${2:-}"
HEAD_SHA="${3:-HEAD}"
DIR="$(cd "$(dirname "$0")" && pwd)"
CODE=true
if [ -n "$BEFORE" ] && [ "$(bash "$DIR/ci-docs-only.sh" "$BEFORE" "$HEAD_SHA")" = "docs_only=true" ]; then
    OK="$(gh api "repos/${GITHUB_REPOSITORY:?}/actions/workflows/$WORKFLOW/runs?head_sha=$BEFORE&status=completed" \
        --jq '[.workflow_runs[] | select(.conclusion == "success")] | length' 2> /dev/null || echo 0)"
    if [ "${OK:-0}" -gt 0 ]; then
        CODE=false
    fi
fi
echo "code=$CODE"
echo "Run the CI jobs: $CODE (workflow: $WORKFLOW, before: ${BEFORE:-none}, head: $HEAD_SHA)" >&2
