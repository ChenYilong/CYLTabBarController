#!/bin/bash
# Usage: scripts/sync-spm-mirror.sh [<branch>]     e.g. scripts/sync-spm-mirror.sh master
#
# [EN] Copies Package.swift, CYLTabBarController/ and LICENSE of a PUSHED branch of this repository into the same-named branch of the
#      source mirror ChenYilong/CYLTabBarController-Swift (docs/Swift-Package-Slimming.md). A project that depends on the mirror clones a few
#      megabytes, not the whole repository (issue 826). Never forces a push; the branch must already be on origin, so the mirror never
#      holds a commit that the source does not. Everything in the mirror is replaced by the archive, and its README.md is written from
#      scripts/spm-mirror-README.md. The mirror is the abandoned repository CYLTabBarController-Swift, which the owner released for this on 2026-12-02.
# [CN] 把本仓库某个【已推送】分支的 Package.swift、CYLTabBarController/ 与 LICENSE 复制到源码镜像 ChenYilong/CYLTabBarController-Swift 的同名分支
#      （docs/Swift-Package-Slimming.md）。依赖镜像的项目只克隆几 MB，而不是整个仓库（issue 826）。不会强制推送；分支必须已在 origin 上，
#      因此镜像不会有源仓库没有的提交。镜像中的内容全部以归档内容替换，其 README.md 由 scripts/spm-mirror-README.md 生成。
#      镜像使用已废弃的仓库 CYLTabBarController-Swift，所有者于 2026-12-02 授权用于此用途。
set -euo pipefail

BRANCH="${1:-$(git rev-parse --abbrev-ref HEAD)}"
MIRROR_URL="${CYL_SPM_MIRROR_URL:-https://github.com/ChenYilong/CYLTabBarController-Swift.git}"
cd "$(dirname "$0")/.."
SRC="$PWD"

git fetch -q origin "$BRANCH"
SHA="$(git rev-parse "origin/$BRANCH")"
if ! git merge-base --is-ancestor "$SHA" "origin/$BRANCH"; then
    echo "error: $SHA is not on origin/$BRANCH" >&2
    exit 1
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-spm-mirror.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/archive" "$WORK/mirror"
git archive "$SHA" Package.swift CYLTabBarController LICENSE | tar -x -C "$WORK/archive"

if git ls-remote --exit-code --heads "$MIRROR_URL" "$BRANCH" > /dev/null 2>&1; then
    git clone -q --depth 1 --branch "$BRANCH" "$MIRROR_URL" "$WORK/mirror"
else
    git clone -q "$MIRROR_URL" "$WORK/mirror" 2> /dev/null || git -C "$WORK/mirror" init -q
    git -C "$WORK/mirror" checkout -q -B "$BRANCH"
fi
rsync -a --delete --exclude '.git' "$WORK/archive/" "$WORK/mirror/"
# [EN] The README describes this branch's own manifest: its products, and the traits only when it has them. [CN] README 描述本分支自己的清单：产品，以及（仅当有时）traits。
PRODUCTS="$(grep -o 'library(name: "[^"]*"' "$WORK/archive/Package.swift" | sed 's/library(name: //' | tr -d '"' | paste -sd, - | sed 's/,/, /g')"
README_SED=(-e "s|@SHA@|$SHA|g" -e "s|@BRANCH@|$BRANCH|g" -e "s|@PRODUCTS@|$PRODUCTS|g")
if grep -q '\.trait(name:' "$WORK/archive/Package.swift"; then
    # [EN] The trait list comes from the manifest: `.trait(name: "X"` entries, and `.default(enabledTraits: [...])` for the defaults. [CN] trait 列表取自清单。
    TRAITS="$(grep -o '\.trait(name: "[^"]*"' "$WORK/archive/Package.swift" | sed 's/.trait(name: //' | tr -d '"' | paste -sd, - | sed 's/,/, /g')"
    DEFAULTS="$(grep -o 'default(enabledTraits: \[[^]]*\]' "$WORK/archive/Package.swift" | sed 's/.*\[//' | tr -d '"]')"
    README_SED+=(-e 's|// @TRAITS_BEGIN@ ||' -e '/@TRAITS_END@/d' -e "s|@TRAITS_NOTE@|Traits of this branch: $TRAITS (on by default: $DEFAULTS); \`traits: []\` switches all of them off, and naming a trait replaces the defaults. |")
else
    README_SED+=(-e '/@TRAITS_BEGIN@/,/@TRAITS_END@/d' -e 's|@TRAITS_NOTE@||')
fi
sed "${README_SED[@]}" "$SRC/scripts/spm-mirror-README.md" > "$WORK/mirror/README.md"
cd "$WORK/mirror"
git add -A
if git diff --cached --quiet; then
    echo "Mirror branch $BRANCH is already at $SHA."
    exit 0
fi
git commit -q -m "Sync from ChenYilong/CYLTabBarController@$SHA ($BRANCH)"
git remote get-url origin > /dev/null 2>&1 || git remote add origin "$MIRROR_URL"
git push -q origin "HEAD:refs/heads/$BRANCH"
echo "Mirror branch $BRANCH is now at $(git rev-parse --short HEAD) (source $SHA)."
