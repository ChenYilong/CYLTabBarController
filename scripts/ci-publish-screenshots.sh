#!/bin/bash
# Run: scripts/ci-publish-screenshots.sh
#
# [EN] Lists the example screenshots of ONE workflow run in ONE pull request comment per lane (docs/instructions/ci-cd.md, "Example
#      screenshots as one pull request comment"). Platform neutral; nothing is committed anywhere.
#      A lane is one workflow of the pull request (iOS: ios.yml, lane `ios`; another lane, for example Android, calls this script from its own
#      workflow with SCREENSHOT_LANE=android). The script sees only the artifact files of its own run, so each lane has its own comment, found by
#      the marker `<!-- cyl-example-screenshots:<lane> -->`, and neither touches the other.
#      1. Lists the artifact files of this run (`gh api repos/<repo>/actions/runs/<run>/artifacts`, all pages) whose name starts with
#         `example-screenshot-<lane>-`; unexpired ones only; of two files with one name the newest. Writes them to the job summary.
#      2. Creates ONE comment (author github-actions[bot]) and updates it in place on every later run. A comment of another author with the
#         marker is never touched. With no artifact file, an existing comment of the lane is updated to say so (earlier links may have expired);
#         without one, nothing is created.
#      3. Writes nothing when the listing of artifact files or of comments failed (the reason goes to the summary and a warning annotation),
#         when the pull request head is no longer HEAD_SHA (a newer run owns the comment), or when the token cannot write (a pull request from
#         a fork): the summary then has the links. The exit code is 0 in all these cases.
#      The comment states what the listing returns (name, size, expiry date) and the retention of the workflow; it is cut below the 65536
#      characters GitHub allows.
#      Needs gh (its --jq is built in) and bash 3.2 or newer. Environment: GH_TOKEN (or GITHUB_TOKEN),
#      GITHUB_REPOSITORY, GITHUB_RUN_ID, SCREENSHOT_RETENTION_DAYS (required: the retention-days of the upload step); optional
#      SCREENSHOT_LANE (default ios), PR_NUMBER, HEAD_SHA (the pull request's head), GITHUB_SERVER_URL, GITHUB_STEP_SUMMARY.
# [CN] 每条 PR 评论按「通道」列出同一次 workflow 运行的示例截图（docs/instructions/ci-cd.md，“Example screenshots as one pull request comment”）。
#      与平台无关；不向任何地方提交文件。
#      一个通道对应 PR 的一个 workflow（iOS：ios.yml，通道 `ios`；其他通道，例如 Android，在自己的 workflow 中用 SCREENSHOT_LANE=android 调用本脚本）。
#      脚本只看得到本次运行自己的 artifact 文件，所以每个通道有自己的评论，用标记 `<!-- cyl-example-screenshots:<通道> -->` 查找，互不影响。
#      1. 列出本次运行中名称以 `example-screenshot-<通道>-` 开头的 artifact 文件（`gh api repos/<repo>/actions/runs/<run>/artifacts`，所有分页），
#         只要未过期的；同名取最新的一个。写入 job summary。
#      2. 创建一条评论（作者 github-actions[bot]），之后每次运行原地更新。其他作者带有标记的评论绝不修改。没有 artifact 文件时，已有的本通道评论
#         更新为“本次没有产出”（之前的链接可能已过期）；没有评论时不创建。
#      3. 以下情况不写评论：artifact 或评论的列表调用失败（原因写入 summary 与警告注解）、PR 的 head 已不是 HEAD_SHA（更新的运行负责评论）、
#         令牌无写权限（来自 fork 的 PR），此时 summary 中有链接。这些情况退出码都是 0。
#      评论只写列表返回的内容（名称、大小、过期日期）和 workflow 的保留天数；长度截断在 GitHub 允许的 65536 字符以内。
#      需要 gh 与 bash 3.2 及以上。环境变量：GH_TOKEN（或 GITHUB_TOKEN）、GITHUB_REPOSITORY、GITHUB_RUN_ID、SCREENSHOT_RETENTION_DAYS
#      （必填：上传步骤的 retention-days）；可选 SCREENSHOT_LANE（默认 ios）、PR_NUMBER、HEAD_SHA（PR 的 head）、GITHUB_SERVER_URL、GITHUB_STEP_SUMMARY。
set -euo pipefail

LANE=${SCREENSHOT_LANE:-ios}
if [[ ! "$LANE" =~ ^[a-z0-9][a-z0-9-]*$ ]]; then
  echo "error: SCREENSHOT_LANE must be lower case letters, digits and dashes (got '$LANE')" >&2
  exit 2
fi
DAYS=${SCREENSHOT_RETENTION_DAYS:-}
if [[ ! "$DAYS" =~ ^[0-9]+$ ]]; then
  echo "error: SCREENSHOT_RETENTION_DAYS (the retention-days of the upload step) must be set to a number" >&2
  exit 2
fi
MARKER="<!-- cyl-example-screenshots:$LANE -->"
PREFIX="example-screenshot-$LANE-"
BOT="github-actions[bot]"
SERVER_URL=${GITHUB_SERVER_URL:-https://github.com}
RUN_URL="$SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
SUMMARY=${GITHUB_STEP_SUMMARY:-/dev/null}
HEAD=${HEAD_SHA:-}
MAX_BODY=60000
export GH_TOKEN=${GH_TOKEN:-${GITHUB_TOKEN:-}}
ERRFILE=$(mktemp)
trap 'rm -f "$ERRFILE"' EXIT

# [EN] One line of gh's stderr, safe inside a summary line and a workflow command. [CN] gh 的 stderr 压成一行，可安全用于 summary 和 workflow 命令。
oneline() { tr '\r\n' '  ' < "$ERRFILE" | sed -e 's/::/: :/g' -e 's/[[:space:]]*$//' | cut -c1-300; }
# [EN] A problem that is not a failure: the annotation, the summary line, the exit code stays 0. [CN] 不算失败的问题：注解、summary 行，退出码仍为 0。
problem() {
  echo "::warning title=Example screenshots ($LANE)::$1"
  echo "warning: $1" >&2
  printf '%s\n' "$1" >> "$SUMMARY"
}

# [EN] 1. The artifact files of this run, one "<id> TAB <name> TAB <size> TAB <expires_at>" per line. gh applies --jq to each page.
# [CN] 1. 本次运行的 artifact 文件，每行 "<id> TAB <name> TAB <size> TAB <expires_at>"。gh 对每一页分别应用 --jq。
FILTER='.artifacts[] | select(.expired | not) | select(.name | startswith("'"$PREFIX"'")) | "\(.id)\t\(.name)\t\(.size_in_bytes)\t\(.expires_at)"'
if ! LISTING=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID/artifacts" --paginate --jq "$FILTER" 2> "$ERRFILE"); then
  problem "Could not list the artifact files of the run: $(oneline)"
  exit 0
fi
# [EN] Newest id per name (two uploads of one name), then by name. [CN] 每个名称取最新的 id（同名上传两次），再按名称排序。
LISTING=$(printf '%s\n' "$LISTING" | sort -t $'\t' -k2,2 -k1,1nr | awk -F'\t' 'NF && !seen[$2]++')

LINES=""
COUNT=0
while IFS=$'\t' read -r id name size expires; do
  [[ -n "$id" ]] || continue
  if [[ ! "$id" =~ ^[0-9]+$ || ! "$name" =~ ^example-screenshot-[A-Za-z0-9._-]+$ ]]; then
    echo "warning: skipping the artifact file '$name' (id '$id'): the name may hold only letters, digits, dot, dash and underscore" >&2
    continue
  fi
  [[ "$size" =~ ^[0-9]+$ ]] || size=0
  LINES+="- [$name]($RUN_URL/artifacts/$id) ($((size / 1024)) KB, expires ${expires:0:10})"$'\n'
  COUNT=$((COUNT + 1))
done <<< "$LISTING"

HEADING="$MARKER"$'\n'"### Example screenshots ($LANE)"$'\n\n'
if [[ "$COUNT" -eq 0 ]]; then
  BODY="${HEADING}[Run $GITHUB_RUN_ID]($RUN_URL)${HEAD:+, commit ${HEAD:0:7},} produced no example screenshot for the lane \`$LANE\`. Links of earlier runs may have expired."$'\n'
  SUMMARY_TEXT="No example screenshot was produced by [this run]($RUN_URL) for the lane $LANE."
else
  INTRO="Files uploaded by [run $GITHUB_RUN_ID]($RUN_URL)${HEAD:+ for commit ${HEAD:0:7}}, as GitHub lists them: name, size, expiry date. The files are kept $DAYS days after the upload. This list is written after the last job of the run has finished, which can take hours."$'\n\n'
  # [EN] Cut below GitHub's 65536 characters: whole lines, then a note with the number left out. [CN] 在 GitHub 的 65536 字符以内截断：保留完整的行，再注明省略的数量。
  KEPT=""
  OMITTED=0
  while IFS= read -r line; do
    [[ -n "$line" ]] || continue
    if [[ $((${#HEADING} + ${#INTRO} + ${#KEPT} + ${#line} + 1)) -gt $MAX_BODY ]]; then
      OMITTED=$((OMITTED + 1))
    else
      KEPT+="$line"$'\n'
    fi
  done <<< "$LINES"
  BODY="$HEADING$INTRO$KEPT"
  if [[ "$OMITTED" -gt 0 ]]; then
    BODY+=$'\n'"$OMITTED more file(s) are not listed (the comment length limit); see the artifact list of the [run]($RUN_URL)."$'\n'
  fi
  SUMMARY_TEXT=${BODY#"$HEADING"}
fi
printf '%s\n' "$SUMMARY_TEXT" >> "$SUMMARY"

if [[ -z "${PR_NUMBER:-}" ]]; then
  exit 0
fi

# [EN] 2. The comment of this lane: the marker AND the author github-actions[bot] (a person's comment that starts with the marker is not ours).
#      The first one is updated (the oldest); a second one is only reported. A failing lookup writes nothing: it must never make a duplicate.
# [CN] 2. 本通道的评论：标记且作者是 github-actions[bot]（某人写的以标记开头的评论不是我们的）。更新第一条（最早的）；第二条只报告。
#      查找失败时什么都不写：绝不能产生重复评论。
LOOKUP='.[] | select(.user.login == "'"$BOT"'") | select(.body | startswith("'"$MARKER"'")) | .id'
if ! EXISTING=$(gh api "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" --paginate --jq "$LOOKUP" 2> "$ERRFILE"); then
  problem "Could not list the comments of pull request $PR_NUMBER, so no comment was written: $(oneline)"
  exit 0
fi
ID=$(printf '%s\n' "$EXISTING" | sed -n 1p)
if [[ "$(printf '%s\n' "$EXISTING" | grep -c '[0-9]' || true)" -gt 1 ]]; then
  echo "warning: more than one $BOT comment with the marker of the lane $LANE; updating the first" >&2
fi
if [[ -z "$ID" && "$COUNT" -eq 0 ]]; then
  exit 0
fi

# [EN] A run for an older head must not overwrite the links of a newer one. [CN] 针对旧 head 的运行不能覆盖新 head 的链接。
if [[ -n "$HEAD" ]]; then
  if ! CURRENT=$(gh api "repos/$GITHUB_REPOSITORY/pulls/$PR_NUMBER" --jq '.head.sha' 2> "$ERRFILE"); then
    problem "Could not read the head of pull request $PR_NUMBER, so no comment was written: $(oneline)"
    exit 0
  fi
  if [[ "$CURRENT" != "$HEAD" ]]; then
    problem "The head of pull request $PR_NUMBER is now ${CURRENT:0:7}, not ${HEAD:0:7}: this run does not write the comment."
    exit 0
  fi
fi

# [EN] Writing can fail (a read-only token on a fork pull request): a warning, the links are in the job summary. [CN] 写入可能失败（fork PR 的只读令牌）：警告，链接在 job summary 中。
if [[ -n "$ID" ]]; then
  gh api -X PATCH "repos/$GITHUB_REPOSITORY/issues/comments/$ID" -f body="$BODY" > /dev/null 2> "$ERRFILE" \
    || problem "Could not update the comment (the links are in this summary): $(oneline)"
else
  gh api "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" -f body="$BODY" > /dev/null 2> "$ERRFILE" \
    || problem "Could not write the comment (the links are in this summary): $(oneline)"
fi
exit 0
