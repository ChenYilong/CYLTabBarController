#!/bin/bash
# Usage: scripts/ci-docs-only.sh <reference commit> <head commit>
#
# [EN] Decides whether the changes between two commits are only documents, so that the CI jobs need no new run (owner, 2026-12-02; copied
#      from CollectionViewClassifyMenu's scripts/ci-docs-only.sh, which follows CYLDeallocBlockExecutor's Tests/ci-docs-only.sh). Prints
#      `docs_only=true` when every file changed between the two commits is a document, otherwise `docs_only=false`. A document is: any
#      Markdown file, anything under docs/, and LICENSE. Workflows, scripts, sources, resources, build files and lock files are code.
#      An empty, all-zero or unknown <reference> (first push, force push, manual run), or no change at all, means `false`: CI runs.
#      scripts/ci-changes.sh calls it with the nearest earlier commit that has a successful run of the workflow.
# [CN] 判断两次提交之间改动的是否只有文档，从而 CI 任务无需重新运行（2026-12-02 owner 要求；复制自 CollectionViewClassifyMenu 的
#      scripts/ci-docs-only.sh，其做法来自 CYLDeallocBlockExecutor 的 Tests/ci-docs-only.sh）。改动的文件全是文档时输出 `docs_only=true`，
#      否则输出 `docs_only=false`。文档指：任意 Markdown 文件、docs/ 下的一切、LICENSE。工作流、脚本、源码、资源、构建文件与锁文件都算代码。
#      <reference> 为空、全零或未知（首次推送、强推、手动运行），或者没有任何改动时输出 `false`：CI 照常运行。
#      scripts/ci-changes.sh 以最近一个工作流运行成功的较早提交为参照调用本脚本。
set -euo pipefail
BEFORE="${1:-}"
HEAD_SHA="${2:-HEAD}"
if [[ -z "$BEFORE" ]] || [[ "$BEFORE" = "0000000000000000000000000000000000000000" ]] || ! git cat-file -e "$BEFORE^{commit}" 2> /dev/null; then
  echo "docs_only=false"
  exit 0
fi
# [EN] --no-renames: a rename lists both paths, so moving code into docs/ or renaming it to .md still counts as code.
# [CN] --no-renames：重命名同时列出新旧路径，把代码移进 docs/ 或改名为 .md 仍算代码改动。
CHANGED="$(git diff --no-renames --name-only "$BEFORE" "$HEAD_SHA")"
CODE="$(printf '%s\n' "$CHANGED" | grep -v -E '(\.md$|^docs/|^LICENSE$)' || true)"
if [[ -n "$CHANGED" ]] && [[ -z "$CODE" ]]; then
  echo "docs_only=true"
else
  echo "docs_only=false"
fi
