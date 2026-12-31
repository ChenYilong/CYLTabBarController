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
#      documents commit never turns a red or unknown state green. The reference is any commit of the head's history (every parent) with a successful run of this workflow
#      and only documents, or nothing, between it and the head. No such commit within the last REFERENCE_DEPTH commits: CI runs. A manual run (workflow_dispatch) always runs the CI.
# [CN] 决定是否运行 CI 任务（owner，2026-12-02；复制自 CollectionViewClassifyMenu 的 scripts/ci-changes.sh，其做法来自
#      CYLDeallocBlockExecutor 的 `changes` job；取代本仓库的第一版：第一版要求 `before` 已完成且为绿，macOS 排队时该运行数小时未结束，
#      每次文档推送都跑全量 CI）：只有当参照提交以来改动的全部是文档（scripts/ci-docs-only.sh），并且该参照提交有同一 workflow 成功完成
#      的运行时，才输出 `code=false`，保证文档提交不会把红色或未知的状态变成绿色。参照提交为 head 历史（所有父提交）中任意一个本 workflow 运行成功、且与 head 只有文档差异或无差异的提交；最近
#      REFERENCE_DEPTH 个提交内没有这样的提交则运行 CI。手动运行（workflow_dispatch）总是运行 CI。
set -uo pipefail

WORKFLOW="${1:?usage: scripts/ci-changes.sh <workflow file>}"
REFERENCE_DEPTH="${REFERENCE_DEPTH:-50}"
cd "$(dirname "$0")/.." || exit 1
if [[ "${GITHUB_EVENT_NAME:-}" = "workflow_dispatch" ]]; then
    echo "Run the CI jobs: true (manual run)" >&2
    echo "code=true"
    exit 0
fi
HEAD_SHA="$(git rev-parse "${HEAD_SHA:-HEAD}^{commit}" 2> /dev/null)" || { echo "Run the CI jobs: true (head not found)" >&2; echo "code=true"; exit 0; }

# [EN] Whether this commit has a successful completed run of this workflow, asked per commit (fixed 2026-12-04: the earlier list of the newest
#      100 successful runs of the whole repository could drop a branch's reference). An API error counts as "no", so CI runs.
# [CN] 该提交是否有本 workflow 成功完成的运行，逐个提交查询（2026-12-04 修复：此前取全仓库最近 100 次成功运行的列表，分支的参照提交可能被挤出）。
#      API 出错按"否"处理，即运行 CI。
FAILED=0
green() {
    local ids id n
    ids="$(gh api "repos/$GITHUB_REPOSITORY/actions/workflows/$WORKFLOW/runs?head_sha=$1&status=success&per_page=5" --jq '.workflow_runs[].id' 2> /dev/null)" || { FAILED=$((FAILED + 1)); return 1; }
    # [EN] A run whose jobs were all skipped also ends in success but tested nothing: one job besides `changes` must have succeeded.
    # [CN] 任务全部跳过的运行同样以成功结束，但什么都没测：除 `changes` 外必须至少有一个任务成功。
    # [EN] Nor does the summary job `lint summary` (lint.yml) count: it succeeds when every language job was skipped.
    # [CN] 汇总 job `lint summary`（lint.yml）也不计：语言 job 全部跳过时它同样成功。
    # [EN] Nor does the gate `Merge conflicts` (ios.yml, ci-cd.md rule 25): it succeeds when the base merges, whatever else was skipped.
    #      It is matched as a prefix, so a copy named `Merge conflicts (<workflow>)` in another workflow does not count either.
    # [CN] 门禁 `Merge conflicts`（ios.yml，ci-cd.md 规则 25）同样不计：在基准分支能合并时就成功，不管其他 job 是否被跳过。
    #      按前缀匹配，因此其他 workflow 中名为 `Merge conflicts (<workflow>)` 的副本也不计。
    for id in $ids; do
        [[ "$id" =~ ^[0-9a-f]+$ ]] || continue
        n="$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$id/jobs?per_page=100" --jq '[.jobs[] | select(.conclusion == "success" and (.name | startswith("changes") | not) and (.name | startswith("Merge conflicts") | not) and .name != "lint summary")] | length' 2> /dev/null)" || { FAILED=$((FAILED + 1)); continue; }
        [[ "$n" =~ ^[0-9]+$ ]] && [[ "$n" -gt 0 ]] && return 0
    done
    return 1
}
docs_only_since() { local commit="$1"; [[ "$(bash scripts/ci-docs-only.sh "$commit" "$HEAD_SHA")" = "docs_only=true" ]]; }
# [EN] The head differs from this commit in documents only, or not at all (the same files as a commit whose run passed).
# [CN] head 与该提交只有文档差异，或完全没有差异（与运行通过的提交文件相同）。
untested_code_free() { local commit="$1"; git diff --no-renames --quiet "$commit" "$HEAD_SHA" 2> /dev/null || docs_only_since "$commit"; }

# [EN] Candidates: `before` (the previous push), then the head's history through every parent, newest first (2026-12-04, CYLSearchViewController
#      PR 24: behind a merge whose own run is not green, the green run is on the second parent). Every candidate is tried. Fixed 2026-12-04: the pull request's base
#      was tried before the history, so when `before` had no green run yet the reference jumped to the base and every code commit of the branch
#      counted. Only candidates with no code after them are asked for a run.
# [CN] 候选提交：`before`（上一次推送），然后是 head 经由所有父提交的历史，新的在前（2026-12-04，CYLSearchViewController PR 24：合并提交自身运行
#      不为绿时，绿色运行在第二父提交上）。逐个尝试每个候选，只对"其后没有代码改动"的候选查询运行。2026-12-04 另修复：此前 PR 基准排在历史之前。
CANDIDATES="$( { c="${BEFORE:-}"
        [[ -n "$c" ]] && git cat-file -e "$c^{commit}" 2> /dev/null && git merge-base --is-ancestor "$c" "$HEAD_SHA" 2> /dev/null && git rev-parse "$c^{commit}"
    git rev-list --date-order --max-count="$REFERENCE_DEPTH" "$HEAD_SHA" 2> /dev/null; } | awk '!seen[$0]++')"

CODE=true
REASON="no commit with only documents after it has a successful $WORKFLOW run among the last $REFERENCE_DEPTH"
# [EN] First (2026-12-04, owner, CYLDeallocBlockExecutor PR 54): a pull request that changes only documents since its merge base needs no CI,
#      whatever state its base is in; a red or queued base has checks of its own. Otherwise the walk below decides; it needs a green reference.
# [CN] 首先（2026-12-04，owner，CYLDeallocBlockExecutor PR 54）：自合并基点以来只改文档的 PR 不需要 CI，与基准状态无关；红色或排队中的基准有它
#      自己的检查。否则由下面的回溯决定，回溯要求参照提交为绿色。
if [[ -n "${BASE_SHA:-}" ]]; then
    MERGE_BASE="$(git merge-base "$BASE_SHA" "$HEAD_SHA" 2> /dev/null || true)"
    if [[ -n "$MERGE_BASE" ]] && docs_only_since "$MERGE_BASE"; then
        CODE=false
        REASON="the pull request changes only documents since its merge base $MERGE_BASE"
        CANDIDATES=""
    fi
fi
for c in $CANDIDATES; do
    untested_code_free "$c" || continue
    if green "$c"; then
        CODE=false
        REASON="documents only since $c, whose $WORKFLOW run succeeded"
        break
    fi
done
# [EN] A failed lookup is unknown, not "no green run" (ci-cd rule 11). [CN] 查询失败是"未知"，不是"没有绿色运行"。
[[ "$CODE" = true ]] && [[ "$FAILED" -gt 0 ]] && REASON="$REASON; $FAILED API lookups failed: unknown, CI runs"
echo "Run the CI jobs: $CODE ($REASON; head $HEAD_SHA)" >&2
echo "code=$CODE"
