#!/bin/bash
# Run: scripts/ci-publish-screenshots.sh
#
# [EN] Links the example screenshots of a CI run in ONE pull request comment (docs/instructions/ci-cd.md, rule 25). Platform neutral.
#      1. Lists the artifact files of this run (`gh api repos/<repo>/actions/runs/<run>/artifacts`) and keeps those whose name starts with
#         `example-screenshot-` (iOS: `example-screenshot-<demo>`; another lane, for example Android: `example-screenshot-android-<example>`).
#      2. Writes one link per artifact file and the link to the run to the job summary.
#      3. Creates ONE comment on the pull request, found by the marker below, and updates it in place on every later run.
#      Nothing is committed anywhere. GitHub shows no image inline from an artifact file: a link downloads a zip file from the run page
#      (signed in to GitHub), and artifact files expire after SCREENSHOT_RETENTION_DAYS days (the retention-days of the upload step); the
#      comment says so. A token that cannot comment (a pull request from a fork) only gets the summary; the script still exits 0.
#      No artifact file: no comment is created or changed (the earlier comment keeps the links of the last run that had screenshots).
#      Needs gh and bash 3.2 or newer. Environment: GH_TOKEN (or GITHUB_TOKEN), GITHUB_REPOSITORY, GITHUB_RUN_ID; optional
#      GITHUB_SERVER_URL, GITHUB_STEP_SUMMARY, PR_NUMBER, HEAD_SHA (the pull request's head), SCREENSHOT_RETENTION_DAYS (default 14).
# [CN] 在一条 PR 评论中链接 CI 运行的示例截图（docs/instructions/ci-cd.md，规则 25）。与平台无关。
#      1. 列出本次运行的 artifact 文件（`gh api repos/<repo>/actions/runs/<run>/artifacts`），保留名称以 `example-screenshot-` 开头的
#         （iOS：`example-screenshot-<demo>`；其他平台，例如 Android：`example-screenshot-android-<example>`）。
#      2. 把每个 artifact 文件的链接和运行页面的链接写入 job summary。
#      3. 在 PR 上创建一条评论（用下面的标记查找），之后每次运行原地更新。
#      不向任何地方提交文件。GitHub 不会在评论中内联显示 artifact 里的图片：链接会从运行页面下载 zip 文件（需登录 GitHub），
#      artifact 文件在 SCREENSHOT_RETENTION_DAYS 天后过期（即上传步骤的 retention-days）；评论中会这样说明。令牌无法评论
#      （来自 fork 的 PR）时只写 summary，脚本仍以 0 退出。没有 artifact 文件：不创建也不修改评论（之前的评论保留最近一次有截图的运行的链接）。
#      需要 gh 与 bash 3.2 及以上。环境变量：GH_TOKEN（或 GITHUB_TOKEN）、GITHUB_REPOSITORY、GITHUB_RUN_ID；可选 GITHUB_SERVER_URL、
#      GITHUB_STEP_SUMMARY、PR_NUMBER、HEAD_SHA（PR 的 head）、SCREENSHOT_RETENTION_DAYS（默认 14）。
set -euo pipefail

MARKER="<!-- cyl-example-screenshots -->"
PREFIX="example-screenshot-"
SERVER_URL=${GITHUB_SERVER_URL:-https://github.com}
RUN_URL="$SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
SUMMARY=${GITHUB_STEP_SUMMARY:-/dev/null}
DAYS=${SCREENSHOT_RETENTION_DAYS:-14}
HEAD=${HEAD_SHA:-${GITHUB_SHA:-unknown}}
export GH_TOKEN=${GH_TOKEN:-${GITHUB_TOKEN:-}}

# [EN] The artifact files of this run, one "<id><TAB><name>" per line. A failed call is a warning: there is then nothing to link.
#      Every line is checked (a numeric id, a name of letters, digits, dot, dash and underscore): the name goes into a comment.
# [CN] 本次运行的 artifact 文件，每行 "<id><TAB><name>"。调用失败只是警告：此时没有可链接的内容。
#      每一行都会检查（数字 id；名称只含字母、数字、点、短横线、下划线）：名称会写进评论。
LISTING=""
if ! LISTING=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID/artifacts" --paginate \
  --jq ".artifacts[] | select(.expired | not) | select(.name | startswith(\"$PREFIX\")) | \"\\(.id)\\t\\(.name)\"" 2> /dev/null); then
  echo "warning: could not list the artifact files of the run; nothing to link" >&2
  LISTING=""
fi
LINKS=""
COUNT=0
while IFS=$'\t' read -r id name; do
  [[ -n "$id" ]] || continue
  if [[ ! "$id" =~ ^[0-9]+$ || ! "$name" =~ ^example-screenshot-[A-Za-z0-9._-]+$ ]]; then
    echo "warning: skipping the artifact file '$name' (id '$id'): the id must be a number and the name only letters, digits, dot, dash and underscore" >&2
    continue
  fi
  LINKS+="- [$name]($RUN_URL/artifacts/$id)"$'\n'
  COUNT=$((COUNT + 1))
done < <(printf '%s\n' "$LISTING" | sort -t $'\t' -k2)

if [[ "$COUNT" -eq 0 ]]; then
  printf '%s\n' "No example screenshot was produced; see the jobs of [this run]($RUN_URL)." >> "$SUMMARY"
  echo "No example screenshot artifact file in this run; no comment written"
  exit 0
fi

BODY="$MARKER"$'\n'"### Example screenshots"$'\n\n'
BODY+="From [run $GITHUB_RUN_ID]($RUN_URL), commit ${HEAD:0:7}. GitHub shows no image inline from a run's artifact file: each link downloads a zip file with the PNG screenshot from the run page (you must be signed in to GitHub). The files expire $DAYS days after the run."$'\n\n'
BODY+="$LINKS"
printf '%s\n' "$BODY" >> "$SUMMARY"

# [EN] One comment per pull request, found by the marker, updated in place. Not without a pull request. A listing that fails must not
#      lead to a second comment: then nothing is written. A failure to write is a warning (a fork's read-only token): the summary has the links.
# [CN] 每个 PR 一条评论，用标记查找，原地更新。没有 PR 时不写。列出评论失败时不能再创建第二条评论：此时什么都不写。
#      写入失败只是警告（fork 的只读令牌）：summary 中有链接。
if [[ -n "${PR_NUMBER:-}" ]]; then
  if ! EXISTING=$(gh api "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" --paginate \
    --jq ".[] | select(.body | startswith(\"$MARKER\")) | .id" 2> /dev/null); then
    echo "warning: could not list the comments of pull request $PR_NUMBER; no comment written" >&2
  else
    ID=$(printf '%s\n' "$EXISTING" | sed -n 1p)
    if [[ -n "$ID" && ! "$ID" =~ ^[0-9]+$ ]]; then
      echo "warning: unexpected comment id '$ID'; no comment written" >&2
    elif [[ -n "$ID" ]]; then
      gh api -X PATCH "repos/$GITHUB_REPOSITORY/issues/comments/$ID" -f body="$BODY" > /dev/null \
        || echo "warning: could not update the comment (read-only token?); the links are in the job summary" >&2
    else
      gh api "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" -f body="$BODY" > /dev/null \
        || echo "warning: could not comment (read-only token?); the links are in the job summary" >&2
    fi
  fi
fi
exit 0
