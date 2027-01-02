#!/bin/sh
# Usage: scripts/ci-screenshot-comment.sh needed|push <folder>|comment <folder> <image repo commit>
#   needed:  env GH_TOKEN, GITHUB_REPOSITORY, PR_NUMBER. Writes needed=true|false to GITHUB_OUTPUT.
#   push:    env IMAGE_REPO_TOKEN, PR_NUMBER, HEAD_SHA, GITHUB_RUN_ID, GITHUB_RUN_ATTEMPT. Writes sha=<image repo commit> to GITHUB_OUTPUT.
#   comment: env GH_TOKEN, GITHUB_REPOSITORY, GITHUB_RUN_ID, GITHUB_RUN_ATTEMPT, GITHUB_SERVER_URL, PR_NUMBER, HEAD_SHA.
#
# [EN] Shows a pull request's example screenshots inline. The images live in the image repository
#      https://github.com/ChenYilong/ChenYilong, branch master, never in this repository (owner's rule, 2026-12-02):
#      CYLTabBarController/docs/assets/ci-pr-<number>-<run>-<attempt>-<name>.png. Each run adds new files and never
#      overwrites one (docs/Screenshot-Guidelines.md, "Where screenshots are stored"); the comment links them pinned to
#      the image commit that added them. One comment per pull request is created or updated. It is needed only when the
#      pull request changes a screenshot source: a file other than Markdown and tests under CYLTabBarController/,
#      CYLTabBarController_iOS/, CrossPlatform/ or Example*/. Only `push` sees IMAGE_REPO_TOKEN; it goes to git through a
#      credential helper, never into a URL, an argument, a file or the log. Never force pushes.
#      Wired into android.yml as the job `screenshot-comment`: it feeds this script the Android example previews.
# [CN] 在 PR 中内嵌显示示例截图。图片放在图片仓库 https://github.com/ChenYilong/ChenYilong 的 master 分支，从不放入本仓库
#      （所有者规则，2026-12-02）：CYLTabBarController/docs/assets/ci-pr-<编号>-<运行>-<尝试>-<名称>.png。每次运行都新增文件，
#      从不覆盖（docs/Screenshot-Guidelines.md，“存放位置”）；评论中的链接固定到添加该图片的图片仓库提交。每个 PR 只创建或更新一条
#      评论。仅当 PR 改动了截图来源时才需要：CYLTabBarController/、CYLTabBarController_iOS/、CrossPlatform/ 或 Example*/ 下
#      除 Markdown 与测试外的文件。只有 `push` 能看到 IMAGE_REPO_TOKEN；它经由 credential helper 交给 git，从不写入 URL、
#      参数、文件或日志。从不强制推送。已接入 android.yml 的 `screenshot-comment` job：它把 Android 示例预览交给本脚本。
set -eu
MARKER='<!-- cyl-example-screenshots -->'
ASSETS=CYLTabBarController/docs/assets
# [EN] IMAGE_REPO_URL: tests only. [CN] IMAGE_REPO_URL 仅供测试。
IMAGE_REPO_URL=${IMAGE_REPO_URL:-https://github.com/ChenYilong/ChenYilong.git}
: "${PR_NUMBER:?}"
PREFIX="ci-pr-$PR_NUMBER-${GITHUB_RUN_ID:-local}-${GITHUB_RUN_ATTEMPT:-1}-"

# [EN] The PNG files of the downloaded artifacts, one path per line. [CN] 下载的 artifact 中的 PNG，每行一个路径。
shots() {
  LIST=$(find "$1" -type f -name '*.png' | LC_ALL=C sort)
  [ -n "$LIST" ] || { echo "No PNG under $1" >&2; exit 1; }
  printf '%s\n' "$LIST"
}

# [EN] The file name in the image repository: the path under the folder with / as -, so that the same file name of two
#      artifacts (01.png of each Android example) never clashes. [CN] 图片仓库中的文件名：文件在文件夹下的相对路径，/ 换成 -，
#      这样不同 artifact 中的同名文件（各 Android 示例的 01.png）不会冲突。
shot_name() {
  REL=${2#"$1"/}
  printf '%s' "$REL" | tr '/' '-'
}

needed() {
  : "${GITHUB_REPOSITORY:?}" "${GITHUB_OUTPUT:?}"
  # [EN] A renamed file counts under both names. [CN] 改名文件按新旧两个路径判断。
  FILES=$(gh api --paginate "repos/$GITHUB_REPOSITORY/pulls/$PR_NUMBER/files" \
    --jq '.[] | .filename, (.previous_filename // empty)')
  SOURCES=$(printf '%s\n' "$FILES" \
    | grep -E '^(CYLTabBarController|CYLTabBarController_iOS|CrossPlatform|Example|Example-[A-Za-z0-9-]+)/' \
    | grep -vE '\.md$|(^|/)[^/]*Tests/|(^|/)TestSupport/' || true)
  if [ -z "$SOURCES" ]; then
    echo "No screenshot source changed; nothing to push or comment."
    echo "needed=false" >> "$GITHUB_OUTPUT"
  else
    echo "needed=true" >> "$GITHUB_OUTPUT"
  fi
}

push() {
  : "${HEAD_SHA:?}" "${GITHUB_OUTPUT:?}"
  [ -n "${IMAGE_REPO_TOKEN:-}" ] || { echo "::error::IMAGE_REPO_TOKEN is empty; nothing pushed."; exit 1; }
  SHOTS=$(shots "$1")
  CLONE=$(mktemp -d "${TMPDIR:-/tmp}/cyl-images.XXXXXX")
  trap 'rm -rf "$CLONE"' EXIT
  export GIT_TERMINAL_PROMPT=0
  # [EN] The image repository is large: clone anonymously, without blobs, and check out only this pull request's files.
  # [CN] 图片仓库很大：匿名克隆、不下载 blob，只检出本 PR 的文件。
  git -c http.version=HTTP/1.1 clone -q --depth 1 --filter=blob:none --no-checkout --single-branch --branch master \
    "$IMAGE_REPO_URL" "$CLONE/repo" >&2
  git -C "$CLONE/repo" sparse-checkout set --no-cone "/$ASSETS/$PREFIX*" >&2
  git -C "$CLONE/repo" checkout -q master >&2
  ATTEMPT=1
  while :; do
    BASE=$(git -C "$CLONE/repo" rev-parse HEAD)
    mkdir -p "$CLONE/repo/$ASSETS"
    while IFS= read -r FILE; do
      DEST="$CLONE/repo/$ASSETS/$PREFIX$(shot_name "$1" "$FILE")"
      # [EN] A name is never overwritten: a re-run is a new attempt with its own names. [CN] 文件名从不覆盖：重跑是新的 attempt，有自己的文件名。
      [ ! -e "$DEST" ] || { echo "::error::$(basename "$DEST") already exists in the image repository; nothing pushed."; exit 1; }
      cp "$FILE" "$DEST"
    done <<EOF
$SHOTS
EOF
    git -C "$CLONE/repo" add -A -- "$ASSETS" >&2
    if git -C "$CLONE/repo" diff --cached --quiet; then
      echo "No image to add; nothing to push."
      break
    fi
    git -C "$CLONE/repo" -c user.name='github-actions[bot]' \
      -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
      commit -q -m "chore(ci): example screenshots of CYLTabBarController PR $PR_NUMBER at $HEAD_SHA" >&2
    # shellcheck disable=SC2016 # git's shell expands the variable, so the value is never in an argument
    if git -C "$CLONE/repo" -c http.version=HTTP/1.1 -c credential.helper= \
      -c credential.helper='!f() { echo username=x-access-token; echo "password=$IMAGE_REPO_TOKEN"; }; f' \
      push -q origin HEAD:master >&2; then
      break
    fi
    # [EN] Same remote head: the push was refused (no access, branch protection). A new head: another run was first.
    # [CN] 远端提交未变：推送被拒绝（无权限、分支保护）。远端已前进：另一个运行先推送了。
    git -C "$CLONE/repo" -c http.version=HTTP/1.1 fetch -q origin master >&2
    if [ "$(git -C "$CLONE/repo" rev-parse FETCH_HEAD)" = "$BASE" ]; then
      echo "::error::ChenYilong/ChenYilong refused the push (token access or branch protection); nothing pushed."
      exit 1
    fi
    if [ "$ATTEMPT" -ge 3 ]; then
      echo "::error::The push lost the race $ATTEMPT times; nothing pushed."
      exit 1
    fi
    ATTEMPT=$((ATTEMPT + 1))
    git -C "$CLONE/repo" reset -q --hard "$BASE" >&2
    git -C "$CLONE/repo" -c http.version=HTTP/1.1 pull -q --ff-only origin master >&2
  done
  SHA=$(git -C "$CLONE/repo" rev-parse HEAD)
  echo "Image repository commit: $SHA"
  echo "sha=$SHA" >> "$GITHUB_OUTPUT"
}

comment() {
  : "${GITHUB_REPOSITORY:?}" "${GITHUB_RUN_ID:?}" "${GITHUB_SERVER_URL:?}" "${HEAD_SHA:?}"
  IMAGE_SHA=$2
  SHOTS=$(shots "$1")
  # [EN] Links pinned to the image commit, so a later run cannot change them. [CN] 链接固定到图片提交，后续运行不会改变它们。
  RAW=https://raw.githubusercontent.com/ChenYilong/ChenYilong/$IMAGE_SHA/$ASSETS
  # [EN] Four images per row. [CN] 每行四张。
  TABLE=$(printf '%s\n' "$SHOTS" | {
    COLUMN=0
    echo '<table>'
    while IFS= read -r FILE; do
      RAWNAME=$(shot_name "$1" "$FILE")
      RAWNAME=${RAWNAME%.png}
      NAME=$(printf '%s' "$RAWNAME" | LC_ALL=C tr -c 'A-Za-z0-9._@-' '_')
      URLNAME=$(printf '%s' "$RAWNAME" | LC_ALL=C sed -e 's/%/%25/g' -e 's/"/%22/g' -e 's/</%3C/g' -e 's/>/%3E/g' -e 's/ /%20/g' -e 's/#/%23/g' -e 's/?/%3F/g')
      if [ "$COLUMN" = 0 ]; then echo '<tr>'; fi
      echo "<td><img src=\"$RAW/$PREFIX$URLNAME.png\" width=\"180\" alt=\"$NAME\"><br>$NAME</td>"
      COLUMN=$(((COLUMN + 1) % 4))
      if [ "$COLUMN" = 0 ]; then echo '</tr>'; fi
    done
    if [ "$COLUMN" != 0 ]; then echo '</tr>'; fi
    echo '</table>'
  })
  BODY="$MARKER
### Example screenshots

Commit $HEAD_SHA, [run $GITHUB_RUN_ID]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID).

$TABLE

The image links are pinned to commit $IMAGE_SHA of ChenYilong/ChenYilong: [$IMAGE_SHA](https://github.com/ChenYilong/ChenYilong/commit/$IMAGE_SHA)."

  IDS=$(gh api --paginate "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" \
    --jq ".[] | select(.user.login == \"github-actions[bot]\" and (.body | startswith(\"$MARKER\"))) | .id")
  ID=$(printf '%s\n' "$IDS" | head -n 1)
  if [ -n "$ID" ]; then
    gh api --method PATCH "repos/$GITHUB_REPOSITORY/issues/comments/$ID" -f body="$BODY" > /dev/null
    echo "Updated comment $ID"
  else
    gh api --method POST "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" -f body="$BODY" > /dev/null
    echo "Created the comment"
  fi
}

case "${1:-}" in
  needed) needed ;;
  push) push "${2:?folder}" ;;
  comment) comment "${2:?folder}" "${3:?image repo commit}" ;;
  *) echo "usage: $0 needed|push <folder>|comment <folder> <image repo commit>" >&2; exit 2 ;;
esac
