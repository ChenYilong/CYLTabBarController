#!/bin/sh
# Prints the newest release of CYLTabBarController (or of another ChenYilong library) from its slim `-Swift` mirror.
#
#   scripts/latest-cyl-commit.sh                  # <tag> <mirror url>
#   scripts/latest-cyl-commit.sh --tag            # the tag only, e.g. 1.101.2
#   scripts/latest-cyl-commit.sh --package        # the SwiftPM line: .package(url: "<mirror url>", from: "<tag>")
#   scripts/latest-cyl-commit.sh --source-commit  # the old output: newest commit of the FULL repository on any branch
#
# [EN] Dependencies go through the `-Swift` mirror, never the library repository itself (owner, 2026-12-09; issue 826):
#      the full CYLTabBarController repository is hundreds of MB and a fetch of every branch took over ten minutes.
#      The default reads the mirror's tags with `git ls-remote`, which downloads no commits or files.
#      $CYL_REPO_URL picks another library (its mirror is the same URL with `-Swift`); $CYL_MIRROR_URL sets the mirror directly.
#      `--sha` and `--podfile` (CocoaPods commit pins) were removed with CocoaPods (2026-12-06); use `--package`.
# [CN] 依赖一律通过 `-Swift` 镜像，而不是库仓库本身（所有者，2026-12-09；issue 826）：完整的 CYLTabBarController 仓库有数百 MB，
#      拉取所有分支要十几分钟。默认用 `git ls-remote` 读取镜像的 tag，不下载任何提交或文件。
#      $CYL_REPO_URL 选择其他库（镜像为同名加 `-Swift`）；$CYL_MIRROR_URL 直接指定镜像。
#      `--sha` 与 `--podfile`（CocoaPods 提交固定）已随 CocoaPods 移除（2026-12-06）；请用 `--package`。
set -eu

REPO="${CYL_REPO_URL:-https://github.com/ChenYilong/CYLTabBarController.git}"
REPO="${REPO%.git}"
MIRROR="${CYL_MIRROR_URL:-${REPO%-Swift}-Swift.git}"
MODE="${1:-}"

latest_tag() {
    git -c http.version=HTTP/1.1 ls-remote --tags --refs --sort=-v:refname "$MIRROR" 'refs/tags/*' \
        | awk '{ sub("refs/tags/", "", $2); print $2 }' | grep -E '^[0-9]+(\.[0-9]+)*$' | head -1
}

case "$MODE" in
    ""|--tag|--package)
        TAG="$(latest_tag)"
        [ -n "$TAG" ] || { echo "no release tag found in $MIRROR" >&2; exit 1; }
        case "$MODE" in
            --tag) echo "$TAG" ;;
            --package) echo ".package(url: \"$MIRROR\", from: \"$TAG\")" ;;
            *) echo "$TAG $MIRROR" ;;
        esac ;;
    --source-commit)
        # [EN] Slow: fetches the commits of every branch of the full repository. Only for checking a change that is not released.
        # [CN] 很慢：拉取完整仓库所有分支的提交。仅用于检查尚未发布的改动。
        CACHE="${CYL_COMMIT_CACHE:-${TMPDIR:-/tmp}/cyl-latest-commit.git}"
        echo "warning: fetching every branch of $REPO.git (slow); dependencies use the mirror: $0 --package" >&2
        [ -d "$CACHE" ] || git init --bare -q "$CACHE"
        git -c http.version=HTTP/1.1 -C "$CACHE" fetch -q --prune --no-tags --filter=blob:none "$REPO.git" '+refs/heads/*:refs/remotes/origin/*'
        git -C "$CACHE" for-each-ref --sort=-committerdate --count=1 \
            --format='%(objectname) %(committerdate:iso-strict) %(refname:lstrip=3)' refs/remotes/origin ;;
    --sha|--podfile)
        echo "$MODE was removed with CocoaPods (2026-12-06): depend on the mirror, $0 --package" >&2; exit 2 ;;
    *) echo "usage: $0 [--tag | --package | --source-commit]" >&2; exit 2 ;;
esac
