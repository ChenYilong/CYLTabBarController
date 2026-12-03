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

# [EN] Whether this commit has a successful completed run of this workflow, asked per commit (fixed 2026-12-04: the earlier list of the newest
#      100 successful runs of the whole repository could drop a branch's reference). An API error counts as "no", so CI runs.
# [CN] 该提交是否有本 workflow 成功完成的运行，逐个提交查询（2026-12-04 修复：此前取全仓库最近 100 次成功运行的列表，分支的参照提交可能被挤出）。
#      API 出错按"否"处理，即运行 CI。
green() {
    local n
    n="$(gh api "repos/$GITHUB_REPOSITORY/actions/workflows/$WORKFLOW/runs?head_sha=$1&status=success&per_page=1" --jq '.total_count' 2> /dev/null)" || return 1
    [[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -gt 0 ]
}
docs_only_since() { [ "$(bash scripts/ci-docs-only.sh "$1" "$HEAD_SHA")" = "docs_only=true" ]; }

# [EN] Candidates, nearest first: `before` (the previous push), then the head's first-parent history. Fixed 2026-12-04: the pull request's base
#      was tried before the history, so when `before` had no green run yet the reference jumped to the base and every code commit of the branch
#      counted. The walk stops at the first candidate with code changed since it: an older one cannot allow a skip.
# [CN] 候选提交，由近到远：`before`（上一次推送），然后是 head 的第一父提交历史。2026-12-04 修复：此前 PR 基准排在历史之前，`before` 尚无绿色运行时
#      参照会直接跳到基准，分支上所有代码提交都被计入。遇到"其后改过代码"的候选即停止：更早的提交不可能允许跳过。
CANDIDATES="$( { c="${BEFORE:-}"
        [ -n "$c" ] && git cat-file -e "$c^{commit}" 2> /dev/null && git merge-base --is-ancestor "$c" "$HEAD_SHA" 2> /dev/null && git rev-parse "$c^{commit}"
    git rev-list --first-parent --max-count="$REFERENCE_DEPTH" "$HEAD_SHA^" 2> /dev/null; } | awk '!seen[$0]++')"

CODE=true
REASON="no commit with only documents after it has a successful $WORKFLOW run"
# [EN] First (2026-12-04, owner, CYLDeallocBlockExecutor PR 54): a pull request that changes only documents since its merge base needs no CI,
#      whatever state its base is in; a red or queued base has checks of its own. Otherwise the walk below decides; it needs a green reference.
# [CN] 首先（2026-12-04，owner，CYLDeallocBlockExecutor PR 54）：自合并基点以来只改文档的 PR 不需要 CI，与基准状态无关；红色或排队中的基准有它
#      自己的检查。否则由下面的回溯决定，回溯要求参照提交为绿色。
if [ -n "${BASE_SHA:-}" ]; then
    MERGE_BASE="$(git merge-base "$BASE_SHA" "$HEAD_SHA" 2> /dev/null || true)"
    if [ -n "$MERGE_BASE" ] && docs_only_since "$MERGE_BASE"; then
        CODE=false
        REASON="the pull request changes only documents since its merge base $MERGE_BASE"
        CANDIDATES=""
    fi
fi
for c in $CANDIDATES; do
    docs_only_since "$c" || { REASON="code changed since $c, and no later commit has a successful $WORKFLOW run"; break; }
    if green "$c"; then
        CODE=false
        REASON="documents only since $c, whose $WORKFLOW run succeeded"
        break
    fi
done
echo "Run the CI jobs: $CODE ($REASON; head $HEAD_SHA)" >&2
echo "code=$CODE"
