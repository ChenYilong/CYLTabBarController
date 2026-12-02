#!/bin/bash
# Usage: scripts/ci-docs-only.sh <before commit> <head commit>
#
# [EN] Decides whether a push changed only documents, so that CI needs no new run (owner, 2026-12-02; the approach of
#      CYLDeallocBlockExecutor `Tests/ci-docs-only.sh`). Prints `docs_only=true` when every file changed between the two commits is
#      a document, otherwise `docs_only=false`. A document is: any Markdown file (README, AGENTS.md, CLAUDE.md, instructions.md, every
#      SKILL.md), anything under `docs/` or `assets/` (README images), `LICENSE`, `UPSTREAM-LICENSE` files of the skills and
#      `.github/FUNDING.yml`. Workflows, scripts, sources, resources, build files and lock files are code. A missing, all-zero or unknown
#      <before> (first push, force push, manual run) and equal commits mean `false`: CI runs.
# [CN] 判断一次推送是否只修改了文档，从而不需要新的 CI 运行（所有者，2026-12-02；做法取自 CYLDeallocBlockExecutor 的 `Tests/ci-docs-only.sh`）。
#      两个提交之间改动的每个文件都是文档时输出 `docs_only=true`，否则输出 `docs_only=false`。文档指：任何 Markdown 文件、`docs/` 与 `assets/`
#      下的内容、`LICENSE`、各技能的 `UPSTREAM-LICENSE` 与 `.github/FUNDING.yml`。工作流、脚本、源码、资源、构建文件与锁文件都是代码。
#      <before> 缺失、全 0 或未知（首次推送、强制推送、手动运行）以及两个提交相同时输出 `false`：CI 运行。
set -euo pipefail
BEFORE="${1:-}"
HEAD_SHA="${2:-HEAD}"
if [ -z "$BEFORE" ] || [ "$BEFORE" = "0000000000000000000000000000000000000000" ] || ! git cat-file -e "$BEFORE^{commit}" 2> /dev/null; then
    echo "docs_only=false"
    exit 0
fi
CHANGED="$(git diff --name-only "$BEFORE" "$HEAD_SHA")"
CODE="$(printf '%s\n' "$CHANGED" | grep -v -E '(^$|\.md$|^docs/|^assets/|^LICENSE$|/UPSTREAM-LICENSE$|^\.github/FUNDING\.yml$)' || true)"
if [ -z "$CODE" ] && [ -n "$CHANGED" ]; then
    echo "docs_only=true"
else
    echo "docs_only=false"
fi
