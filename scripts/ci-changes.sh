#!/bin/bash
# Usage (in a workflow's `changes` job): scripts/ci-changes.sh <workflow file>
#   env: GH_TOKEN, GITHUB_REPOSITORY, HEAD_SHA (pull_request.head.sha || sha), BEFORE (github.event.before, optional),
#        BASE_SHA (github.event.pull_request.base.sha, empty on push)
# Prints `code=true` or `code=false` (append it to $GITHUB_OUTPUT).
#
# [EN] Decides whether the CI jobs run (owner, 2026-12-02; copied from CollectionViewClassifyMenu's scripts/ci-changes.sh, the approach of
#      CYLDeallocBlockExecutor's `changes` job; replaces this repository's first version, which needed a completed green `before` run and so
#      ran the full CI for every documents push while the macOS queue kept that run unfinished): `code=false` only when every file changed since a
#      reference commit is a document (scripts/ci-docs-only.sh) and that reference has a successful completed run of the same workflow, so a
#      documents commit never turns a red or unknown state green. The reference is the nearest commit before the head, in its first-parent
#      history (the previous push `before` and a pull request's base included), whose run of this workflow succeeded. No such commit within
#      the last REFERENCE_DEPTH commits, or code changed since it: CI runs. A manual run (workflow_dispatch) always runs the CI.
# [CN] 决定是否运行 CI 任务（owner，2026-12-02；复制自 CollectionViewClassifyMenu 的 scripts/ci-changes.sh，其做法来自
#      CYLDeallocBlockExecutor 的 `changes` job；取代本仓库的第一版：第一版要求 `before` 已完成且为绿，macOS 排队时该运行数小时未结束，
#      每次文档推送都跑全量 CI）：只有当参照提交以来改动的全部是文档（scripts/ci-docs-only.sh），并且该参照提交有同一 workflow 成功完成
#      的运行时，才输出 `code=false`，保证文档提交不会把红色或未知的状态变成绿色。参照提交为 head 之前、其第一父提交历史中（包括上一次推送
#      `before` 与 PR 的基准）最近的一个本 workflow 运行成功的提交。最近 REFERENCE_DEPTH 个提交内没有这样的提交，或其后改了代码：运行 CI。
#      手动运行（workflow_dispatch）总是运行 CI。
set -uo pipefail

WORKFLOW="${1:?usage: scripts/ci-changes.sh <workflow file>}"
REFERENCE_DEPTH="${REFERENCE_DEPTH:-50}"
cd "$(dirname "$0")/.." || exit 1
if [ "${GITHUB_EVENT_NAME:-}" = "workflow_dispatch" ]; then
    echo "Run the CI jobs: true (manual run)" >&2
    echo "code=true"
    exit 0
fi
HEAD_SHA="$(git rev-parse "${HEAD_SHA:-HEAD}^{commit}" 2> /dev/null)" || { echo "Run the CI jobs: true (head not found)" >&2; echo "code=true"; exit 0; }

# [EN] Commits with a successful completed run of this workflow (the newest 100 such runs). [CN] 本 workflow 成功完成的运行所对应的提交（最近 100 次）。
GREEN="$(gh api "repos/$GITHUB_REPOSITORY/actions/workflows/$WORKFLOW/runs?status=success&per_page=100" \
    --jq '.workflow_runs[].head_sha' 2> /dev/null | sort -u)"

# [EN] Candidates, nearest first: `before`, the pull request's base, then the head's first-parent history.
# [CN] 候选提交，由近到远：`before`、PR 的基准，然后是 head 的第一父提交历史。
CANDIDATES="$( { for c in "${BEFORE:-}" "${BASE_SHA:-}"; do
        [ -n "$c" ] && git cat-file -e "$c^{commit}" 2> /dev/null && git merge-base --is-ancestor "$c" "$HEAD_SHA" 2> /dev/null && echo "$c"
    done
    git rev-list --first-parent --max-count="$REFERENCE_DEPTH" "$HEAD_SHA^" 2> /dev/null; } | awk '!seen[$0]++')"
if [ -n "${BASE_SHA:-}" ] && git cat-file -e "$BASE_SHA^{commit}" 2> /dev/null && ! git merge-base --is-ancestor "$BASE_SHA" "$HEAD_SHA" 2> /dev/null; then
    # [EN] The base moved on since the branch started: compare from the merge base, but require the base's own run to be green.
    # [CN] 分支创建后基准又前进了：从合并基点比较，但要求基准自身的运行为成功。
    MERGE_BASE="$(git merge-base "$BASE_SHA" "$HEAD_SHA" 2> /dev/null || true)"
else
    MERGE_BASE=""
fi

REF=""
if [ -n "$MERGE_BASE" ] && printf '%s\n' "$GREEN" | grep -qx "$BASE_SHA"; then
    REF="$MERGE_BASE"; RUN_SHA="$BASE_SHA"
else
    for c in $CANDIDATES; do
        if printf '%s\n' "$GREEN" | grep -qx "$c"; then REF="$c"; RUN_SHA="$c"; break; fi
    done
fi

CODE=true
if [ -z "$REF" ]; then
    REASON="no commit with a successful $WORKFLOW run among the last $REFERENCE_DEPTH"
elif [ "$(bash scripts/ci-docs-only.sh "$REF" "$HEAD_SHA")" = "docs_only=true" ]; then
    CODE=false
    REASON="documents only since $REF, whose $WORKFLOW run (on $RUN_SHA) succeeded"
else
    REASON="code changed since $REF, the nearest commit with a successful $WORKFLOW run"
fi
echo "Run the CI jobs: $CODE ($REASON; head $HEAD_SHA)" >&2
echo "code=$CODE"
