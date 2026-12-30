#!/bin/bash
# Run (in the checkout of a pull request head, with the base branch fetched as origin/<base>):
#   BASE_REF=<base branch> scripts/ci-merge-conflicts.sh      or      scripts/ci-merge-conflicts.sh <base branch>
# Exit 0: the base branch merges into HEAD without conflicts (or HEAD already contains it). Exit 1: a merge conflict, the files are listed.
# Exit 2: the test could not run (no base branch given, or origin/<base> not found); that is never a pass.
#
# [EN] The "Merge conflicts" gate (docs/instructions/ci-cd.md, rule 25; first job of ios.yml). It merges origin/<base> into HEAD with
#      `--no-commit --no-ff`, which is what GitHub would have to do to merge the pull request, then undoes the merge, so the checkout is
#      left as it was found. It needs no token and no git identity beyond the throw-away one below. It tests the base as fetched now, so a
#      re-run after the base moved sees the new base. It finds textual conflicts only: a merge that is clean but breaks the build is for the other jobs.
# [CN] "Merge conflicts" 门禁（docs/instructions/ci-cd.md，规则 25；ios.yml 的第一个 job）。用 `--no-commit --no-ff` 把 origin/<base> 合并进
#      HEAD（GitHub 合并该 PR 时要做的事），随后撤销合并，检出目录保持原样。不需要令牌，也不需要下面这个一次性身份之外的 git 身份。
#      测试的是此刻取到的基准分支，所以基准分支前进后重新运行能看到新基准。只能发现文本冲突：合并干净但会破坏构建的情况交给其他 job。
set -uo pipefail

BASE_REF="${1:-${BASE_REF:-}}"
if [[ -z "$BASE_REF" ]]; then
    echo "::error::ci-merge-conflicts.sh: no base branch (give it as the argument or in BASE_REF)" >&2
    exit 2
fi
if ! git rev-parse --verify --quiet "origin/$BASE_REF^{commit}" > /dev/null; then
    echo "::error::ci-merge-conflicts.sh: origin/$BASE_REF not found; fetch the base branch first (checkout with fetch-depth: 0)" >&2
    exit 2
fi

# [EN] Undo the merge on every way out. `git merge --abort` fails when no merge is pending (already up to date): nothing to undo then.
# [CN] 无论如何退出都撤销合并。没有进行中的合并（已是最新）时 `git merge --abort` 会失败：此时无需撤销。
trap 'git merge --abort > /dev/null 2>&1 || true' EXIT

if git -c user.name=ci -c user.email=ci@localhost merge --no-commit --no-ff "origin/$BASE_REF"; then
    echo "Merge conflicts: none; origin/$BASE_REF merges into $(git rev-parse --short HEAD)"
    exit 0
fi

# [EN] A merge that failed without conflicts (unrelated histories, a dirty checkout) lists no file: still a failure, with its own message.
# [CN] 合并失败但没有冲突文件（历史不相关、检出目录不干净）：同样失败，信息不同。
FILES="$(git diff --name-only --diff-filter=U)"
if [[ -z "$FILES" ]]; then
    echo "::error::Cannot merge $BASE_REF into this pull request head, and git lists no conflicting file (see the git message above)."
    exit 1
fi
echo "::error::Cannot merge $BASE_REF into this pull request head. Resolve the merge conflicts; no CI job runs until then."
echo "Conflicting files:"
while IFS= read -r f; do echo "  $f"; done <<< "$FILES"
exit 1
