#!/bin/bash
# Usage: scripts/release.sh tag <x.y.z>
#
# [EN] A release tag goes on BOTH repositories (owner, 2026-12-06): this one and the SwiftPM source mirror CYLTabBarController-Swift.
#      Never tag by hand. The mirror is tagged first and this repository last, so `from: "<x.y.z>"` already resolves when the
#      version appears here (the Release workflow may queue for minutes; 1.100.5 was missing on the mirror for 9 minutes).
#      Run it on the merged commit of master with a clean working tree. If the main tag already exists and the mirror tag does not,
#      it only adds the mirror tag. Rerunning is safe; no tag is ever moved. The workflow's mirror step stays as a check.
# [CN] 发布 tag 必须同时打在两个仓库（所有者，2026-12-06）：本仓库与 SwiftPM 源码镜像 CYLTabBarController-Swift。不要手工打 tag。
#      先给镜像打 tag，最后给本仓库打，因此版本在本仓库出现时 `from: "<x.y.z>"` 已可解析（发布流程可能排队数分钟；1.100.5 时镜像缺了
#      9 分钟）。在 master 的合并提交上、工作区干净时运行。主仓库已有 tag 而镜像没有时，只补镜像 tag。可重复执行；任何 tag 都不移动。
#
# Environment (for rehearsals): CYL_RELEASE_REMOTE (default origin), CYL_SPM_MIRROR_URL (default the mirror over SSH).
set -euo pipefail

VERSION="${1:?usage: scripts/release.sh tag <x.y.z>}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "error: '$VERSION' is not x.y.z" >&2; exit 2; }
cd "$(dirname "$0")/.."
export COPYFILE_DISABLE=1
REMOTE="${CYL_RELEASE_REMOTE:-origin}"
MIRROR="${CYL_SPM_MIRROR_URL:-git@github.com:ChenYilong/CYLTabBarController-Swift.git}"

# The commit of the tag on a repository, empty when it has none. 某仓库上该 tag 指向的提交，没有则为空。
tag_commit() { git ls-remote "$1" "refs/tags/$VERSION^{}" | cut -f1; }

# [EN] Only the selected remote is fetched (CYL_RELEASE_REMOTE, a name or a URL). The explicit remote-tracking ref lets the mirror
#      script find the commit (`git branch -r --contains`), also in a clone whose fetch refspec names one branch.
# [CN] 只拉取所选远端（CYL_RELEASE_REMOTE，名称或 URL）。显式写入远端跟踪引用，镜像脚本才能找到该提交（`git branch -r --contains`），
#      fetch 配置只含单个分支的克隆也适用。
git fetch -q "$REMOTE" +refs/heads/master:refs/remotes/cyl-release/master
MASTER="$(git rev-parse refs/remotes/cyl-release/master)"
MAIN="$(tag_commit "$REMOTE")"
CREATED=""

if [[ -n "$MAIN" ]]; then
    echo "$VERSION is already on $REMOTE ($MAIN): only the mirror is checked or completed."
    git fetch -q "$REMOTE" "refs/tags/$VERSION:refs/tags/$VERSION"
    SHA="$MAIN"
else
    [[ -z "$(git status --porcelain --untracked-files=no)" ]] || { echo "error: the working tree has changes" >&2; exit 1; }
    SHA="$(git rev-parse HEAD)"
    [[ "$SHA" == "$MASTER" ]] || { echo "error: HEAD $SHA is not the tip of $REMOTE/master ($MASTER)" >&2; exit 1; }
    scripts/release.sh check-tag "$VERSION"
    if git rev-parse -q --verify "refs/tags/$VERSION" > /dev/null; then
        [[ "$(git rev-parse "refs/tags/$VERSION^{commit}")" == "$SHA" ]] || { echo "error: a local tag $VERSION points elsewhere" >&2; exit 1; }
    else
        git tag -a "$VERSION" -m "$VERSION"
        CREATED=1
    fi
fi
# [EN] The mirror's master gets the sources of the tagged commit: an old version must not roll it back. [CN] 镜像 master 会得到该 tag 的源码：旧版本不得使其回退。
if [[ "$SHA" != "$MASTER" && -z "$(git ls-remote "$MIRROR" "refs/tags/$VERSION")" ]]; then
    echo "error: $VERSION ($SHA) is older than $REMOTE/master; syncing it would roll the mirror's master back" >&2
    exit 1
fi

# A tag this run created is removed again when the mirror never got it. 本次创建但镜像未得到的本地 tag 要删除。
cleanup() {
    if [[ -n "$CREATED" && -z "$(git ls-remote "$MIRROR" "refs/tags/$VERSION" 2> /dev/null)" ]]; then
        git tag -d "$VERSION" > /dev/null
    fi
}
trap cleanup EXIT

CYL_SPM_MIRROR_URL="$MIRROR" scripts/sync-spm-mirror.sh --release "$VERSION" master
MIRRORED="$(tag_commit "$MIRROR")"
[[ -n "$MIRRORED" ]] || { echo "error: the mirror has no tag $VERSION; $REMOTE was not tagged" >&2; exit 1; }

if [[ -z "$MAIN" ]]; then
    git push -q "$REMOTE" "refs/tags/$VERSION"
    MAIN="$(tag_commit "$REMOTE")"
    [[ "$MAIN" == "$SHA" ]] || { echo "error: $REMOTE does not show tag $VERSION at $SHA" >&2; exit 1; }
fi
echo "$VERSION tagged on both repositories: main $MAIN, mirror $MIRRORED"
