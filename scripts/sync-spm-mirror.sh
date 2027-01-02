#!/bin/bash
# Usage: scripts/sync-spm-mirror.sh [<branch>]                  e.g. scripts/sync-spm-mirror.sh master
#        scripts/sync-spm-mirror.sh --release <version> [<branch>]   release: sources of the tag <version>, mirror branch <branch> (default master), then the same tag on the mirror
#
# [EN] --release (added 2026-12-03, owner: the release script must also release the mirror): `.github/workflows/release.yml` calls it after
#      the release steps. The sources are those of this repository's tag <version>; they are copied into the mirror branch, then an
#      annotated tag <version> is put on the mirror commit and pushed. An existing mirror tag is never moved: when it already exists the
#      script only checks that its tree equals the tag's sources and stops with an error otherwise. The push needs write access to the
#      mirror, which GITHUB_TOKEN does not have: set CYL_SPM_MIRROR_TOKEN (the repository secret SPM_MIRROR_TOKEN, a fine-grained token
#      with Contents: read and write on ChenYilong/CYLTabBarController-Swift). Idempotent: a rerun after a failure continues.
# [CN] --release（2026-12-03 新增，owner 要求：发布脚本同时发布镜像）：`.github/workflows/release.yml` 在发布步骤中调用。源码取自本仓库
#      的 tag <version>，复制到镜像分支后，在镜像提交上打同名带注释 tag 并推送。已存在的镜像 tag 绝不移动：已存在时只检查其树与 tag 源码一致，
#      不一致则报错退出。推送镜像需要写权限，GITHUB_TOKEN 没有：设置 CYL_SPM_MIRROR_TOKEN（仓库 Secret SPM_MIRROR_TOKEN，对
#      ChenYilong/CYLTabBarController-Swift 具有 Contents 读写权限的细粒度 token）。可重复执行：失败后重跑会继续。
#
# [EN] Copies Package.swift, CYLTabBarController/, LICENSE, the agent skills (published as .agents/skills/) and .claude-plugin/ (each only when the commit has it) of a PUSHED branch of this repository into the same-named branch of the
#      source mirror ChenYilong/CYLTabBarController-Swift (docs/Swift-Package-Slimming.md); in the mirror, plugin.json is rewritten to name .agents/skills/ when the skills come from docs/instructions/skills. A project that depends on the mirror clones a few
#      megabytes, not the whole repository (issue 826). Never forces a push; the branch must already be on origin, so the mirror never
#      holds a commit that the source does not. Everything in the mirror is replaced by the archive, and its README.md is written from
#      scripts/spm-mirror-README.md. The mirror is the abandoned repository CYLTabBarController-Swift, which the owner released for this on 2026-12-02.
# [CN] 把本仓库某个【已推送】分支的 Package.swift、CYLTabBarController/、LICENSE，以及（提交中存在时的）agent skills（在镜像中位于 .agents/skills/）与 .claude-plugin/ 复制到源码镜像 ChenYilong/CYLTabBarController-Swift 的同名分支
#      （docs/Swift-Package-Slimming.md）；当 skills 来自 docs/instructions/skills 时，镜像中的 plugin.json 会改写为指向 .agents/skills/。依赖镜像的项目只克隆几 MB，而不是整个仓库（issue 826）。不会强制推送；分支必须已在 origin 上，
#      因此镜像不会有源仓库没有的提交。镜像中的内容全部以归档内容替换，其 README.md 由 scripts/spm-mirror-README.md 生成。
#      镜像使用已废弃的仓库 CYLTabBarController-Swift，所有者于 2026-12-02 授权用于此用途。
set -euo pipefail

RELEASE=""
if [[ "${1:-}" == "--release" ]]; then
    RELEASE="${2:?usage: $0 --release <version> [<branch>]}"
    shift 2
    BRANCH="${1:-master}"
else
    BRANCH="${1:-$(git rev-parse --abbrev-ref HEAD)}"
fi
MIRROR_URL="${CYL_SPM_MIRROR_URL:-https://github.com/ChenYilong/CYLTabBarController-Swift.git}"
cd "$(dirname "$0")/.."
SRC="$PWD"

if [[ -n "$RELEASE" ]]; then
    git fetch -q origin "refs/tags/$RELEASE:refs/tags/$RELEASE" 2> /dev/null || true
    SHA="$(git rev-parse --verify -q "refs/tags/$RELEASE^{commit}")" || { echo "error: no tag $RELEASE in this repository" >&2; exit 1; }
    if [[ -z "$(git branch -r --contains "$SHA" 2> /dev/null)" ]]; then
        echo "error: the commit $SHA of tag $RELEASE is on no origin branch" >&2
        exit 1
    fi
else
    git fetch -q origin "$BRANCH"
    SHA="$(git rev-parse "origin/$BRANCH")"
    if ! git merge-base --is-ancestor "$SHA" "origin/$BRANCH"; then
        echo "error: $SHA is not on origin/$BRANCH" >&2
        exit 1
    fi
fi
# [EN] A token for pushes to the mirror (see the header). [CN] 推送镜像用的 token（见文件头）。
GIT_MIRROR=(git)
if [[ -n "${CYL_SPM_MIRROR_TOKEN:-}" ]]; then
    GIT_MIRROR=(git -c "http.extraheader=AUTHORIZATION: basic $(printf 'x-access-token:%s' "$CYL_SPM_MIRROR_TOKEN" | base64 | tr -d '\n')")
fi
if [[ -n "$RELEASE" && "$MIRROR_URL" == https://* && -z "${CYL_SPM_MIRROR_TOKEN:-}" ]]; then
    echo "error: --release needs CYL_SPM_MIRROR_TOKEN (write access to $MIRROR_URL)" >&2
    exit 1
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-spm-mirror.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/archive" "$WORK/mirror"
# [EN] The agent skills and their Claude Code plugin manifests travel with the mirror (docs/instructions/learn-codebase/README.md, sections 9 and 10); a commit that predates them simply has neither.
# [CN] Agent skills 及其 Claude Code 插件清单随镜像一起发布（docs/instructions/learn-codebase/README.md 第 9、10 节）；早于它们的提交没有这些路径，则跳过。
PATHS=(Package.swift CYLTabBarController LICENSE)
# [EN] The skills live in docs/instructions/skills and .agents/skills is a symlink to it; an older commit has a real .agents/skills folder.
#      `git archive` of the symlink would publish only the link, so the real folder is archived and published as .agents/skills.
# [CN] skills 位于 docs/instructions/skills，.agents/skills 是指向它的符号链接；较早的提交中 .agents/skills 是真实目录。
#      `git archive` 归档符号链接只会发布链接本身，因此归档真实目录，并以 .agents/skills 发布。
SKILLS_SOURCE=""
for candidate in docs/instructions/skills .agents/skills; do
    if [[ "$(git cat-file -t "$SHA:$candidate" 2> /dev/null || true)" == tree ]]; then
        SKILLS_SOURCE="$candidate"
        PATHS+=("$candidate")
        break
    fi
done
if git cat-file -e "$SHA:.claude-plugin" 2> /dev/null; then PATHS+=(.claude-plugin); fi
git archive "$SHA" "${PATHS[@]}" | tar -x -C "$WORK/archive"
if [[ "$SKILLS_SOURCE" == docs/instructions/skills ]]; then
    mkdir "$WORK/archive/.agents"
    mv "$WORK/archive/docs/instructions/skills" "$WORK/archive/.agents/skills"
    rmdir "$WORK/archive/docs/instructions" "$WORK/archive/docs"
    # [EN] plugin.json names the skills where they are here; the mirror has them in .agents/skills, so its copy is rewritten.
    # [CN] plugin.json 写的是本仓库中的 skills 路径；镜像中它们位于 .agents/skills，因此改写镜像中的副本。
    if [[ -f "$WORK/archive/.claude-plugin/plugin.json" ]]; then
        sed 's|\./docs/instructions/skills/|./.agents/skills/|g' "$WORK/archive/.claude-plugin/plugin.json" > "$WORK/plugin.json"
        mv "$WORK/plugin.json" "$WORK/archive/.claude-plugin/plugin.json"
        # [EN] Stop before the mirror is changed when a quoted manifest entry still names the docs path (a backstop for the rewrite above). [CN] 若带引号的清单条目仍指向 docs 路径（上面改写的兜底），在改动镜像之前停止。
        if grep -q '"\./docs/instructions/skills["/]' "$WORK/archive/.claude-plugin/plugin.json"; then
            echo "error: the mirror's .claude-plugin/plugin.json still names docs/instructions/skills" >&2
            exit 1
        fi
    fi
fi

if "${GIT_MIRROR[@]}" ls-remote --exit-code --heads "$MIRROR_URL" "$BRANCH" > /dev/null 2>&1; then
    "${GIT_MIRROR[@]}" clone -q --depth 1 --branch "$BRANCH" "$MIRROR_URL" "$WORK/mirror"
else
    "${GIT_MIRROR[@]}" clone -q "$MIRROR_URL" "$WORK/mirror" 2> /dev/null || git -C "$WORK/mirror" init -q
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
git remote get-url origin > /dev/null 2>&1 || git remote add origin "$MIRROR_URL"
git add -A
if git diff --cached --quiet; then
    echo "Mirror branch $BRANCH is already at $SHA."
else
    git -c user.name="${GIT_AUTHOR_NAME:-github-actions[bot]}" -c user.email="${GIT_AUTHOR_EMAIL:-41898282+github-actions[bot]@users.noreply.github.com}" commit -q -m "Sync from ChenYilong/CYLTabBarController@$SHA ($BRANCH)"
    "${GIT_MIRROR[@]}" push -q origin "HEAD:refs/heads/$BRANCH"
    echo "Mirror branch $BRANCH is now at $(git rev-parse --short HEAD) (source $SHA)."
fi
[[ -n "$RELEASE" ]] || exit 0
# [EN] The same version tag on the mirror: never moved, only checked when it exists. [CN] 镜像上的同名版本 tag：已存在时只检查，不移动。
if "${GIT_MIRROR[@]}" ls-remote --exit-code --tags origin "refs/tags/$RELEASE" > /dev/null 2>&1; then
    "${GIT_MIRROR[@]}" fetch -q origin "refs/tags/$RELEASE:refs/tags/$RELEASE"
    if [[ "$(git rev-parse "refs/tags/$RELEASE^{tree}")" == "$(git rev-parse "HEAD^{tree}")" ]]; then
        echo "Mirror tag $RELEASE already exists with the sources of $SHA."
        exit 0
    fi
    # [EN] A tag made earlier from another branch state: compare with the tag's own sources instead of the branch head. [CN] 较早从其他分支状态打的 tag：与 tag 自身源码比较。
    rm -rf "$WORK/tagtree" && mkdir "$WORK/tagtree" && git archive "refs/tags/$RELEASE" | tar -x -C "$WORK/tagtree"
    if diff -rq -x README.md -x .git "$WORK/archive" "$WORK/tagtree" > /dev/null; then
        echo "Mirror tag $RELEASE already exists with the sources of $SHA (branch head differs only in README.md)."
        exit 0
    fi
    echo "error: mirror tag $RELEASE exists but its sources differ from tag $RELEASE of the source repository; a tag is never moved." >&2
    exit 1
fi
git -c user.name="${GIT_AUTHOR_NAME:-github-actions[bot]}" -c user.email="${GIT_AUTHOR_EMAIL:-41898282+github-actions[bot]@users.noreply.github.com}" tag -a "$RELEASE" -m "$RELEASE: source mirror of ChenYilong/CYLTabBarController $RELEASE (sources of $SHA)"
"${GIT_MIRROR[@]}" push -q origin "refs/tags/$RELEASE"
echo "Mirror tag $RELEASE is on $(git rev-parse --short HEAD) (source $SHA)."
