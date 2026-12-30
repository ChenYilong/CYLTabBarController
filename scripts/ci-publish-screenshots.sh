#!/bin/bash
# Run: scripts/ci-publish-screenshots.sh <folder that holds the PNG files>
#
# [EN] Shows the example screenshots of a CI run without a download (docs/instructions/ci-cd.md, rule 25). Platform neutral:
#      a folder of PNG files in (searched three levels deep), one pull request comment out.
#      1. Commits the PNGs to the orphan branch `ci-screenshots`, under pr-<number>/ (or <branch name>/ without a pull
#         request), replacing the previous files of that folder only when every expected screenshot is present. An incomplete
#         set leaves the existing screenshots and comment unchanged. The branch and its README are created on the first run.
#      2. Writes the images to the job summary.
#      3. Creates ONE comment on the pull request, found by the marker below, and updates it in place on every later run.
#      A token that cannot push (a pull request from a fork) only links the artifact files; the script still exits 0. A folder
#      without a PNG file changes nothing on the branch and writes no comment (a failed capture must not erase a good one).
#      Needs git, gh and bash 3.2 or newer. Environment: GITHUB_TOKEN (also as GH_TOKEN for gh), GITHUB_REPOSITORY,
#      GITHUB_RUN_ID; optional GITHUB_SERVER_URL, GITHUB_STEP_SUMMARY, PR_NUMBER, HEAD_SHA (the pull request's head; GITHUB_SHA
#      is the temporary merge commit), GITHUB_REF_NAME, newline-separated EXPECTED_SCREENSHOTS (relative PNG paths),
#      CI_SCREENSHOTS_RETRY_SLEEP (seconds per push attempt, default 2).
# [CN] 让 CI 运行的示例截图无需下载即可查看（docs/instructions/ci-cd.md，规则 25）。与平台无关：输入一个放有 PNG 的文件夹（向下搜索三层），
#      输出一条 PR 评论。
#      1. 仅当所有预期截图都存在时，才把 PNG 提交到孤儿分支 `ci-screenshots` 的 pr-<编号>/ 下（没有 PR 时用 <分支名>/），替换该文件夹原有的文件；
#         截图不完整时保留已有截图和评论不变。分支及其 README 在第一次运行时创建。
#      2. 把图片写入 job summary。
#      3. 在 PR 上创建一条评论（用下面的标记查找），之后每次运行原地更新。
#      无法推送的令牌（来自 fork 的 PR）只链接 artifact，脚本仍以 0 退出。文件夹里没有 PNG 时分支不变、不写评论（失败的截图不能抹掉好的截图）。
#      需要 git、gh 和 bash 3.2 及以上。环境变量：GITHUB_TOKEN（gh 也用 GH_TOKEN）、GITHUB_REPOSITORY、GITHUB_RUN_ID；
#      可选 GITHUB_SERVER_URL、GITHUB_STEP_SUMMARY、PR_NUMBER、HEAD_SHA（PR 的 head；GITHUB_SHA 是临时合并提交）、GITHUB_REF_NAME、
#      EXPECTED_SCREENSHOTS（换行分隔的相对 PNG 路径）、CI_SCREENSHOTS_RETRY_SLEEP（每次推送尝试的等待秒数，默认 2）。
set -euo pipefail

SOURCE=$(cd "${1:?the folder of PNG files is missing}" && pwd)
BRANCH=ci-screenshots
MARKER="<!-- cyl-example-screenshots -->"
SERVER_URL=${GITHUB_SERVER_URL:-https://github.com}
RUN_URL="$SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
SUMMARY=${GITHUB_STEP_SUMMARY:-/dev/null}
RETRY_SLEEP=${CI_SCREENSHOTS_RETRY_SLEEP:-2}
EXPECTED_SCREENSHOTS=${EXPECTED_SCREENSHOTS:-}
if [[ -n "${PR_NUMBER:-}" ]]; then FOLDER="pr-$PR_NUMBER"; else FOLDER="${GITHUB_REF_NAME:-manual}"; fi
FOLDER=${FOLDER//\//-}
HEAD=${HEAD_SHA:-${GITHUB_SHA:-unknown}}

# [EN] The PNG files, one path per line (no `mapfile` and no empty array: both fail on the bash 3.2 of macOS). Relative paths are
#      preserved below the published folder; unsafe URL or HTML characters and paths with a `.git` component are skipped.
# [CN] PNG 文件，每行一个路径（不用 `mapfile`，也不用空数组：两者在 macOS 的 bash 3.2 上都会失败）。发布文件夹下保留相对路径；不安全的 URL 或 HTML 字符，或含 `.git` 路径段的文件会被跳过。
safe_relative_path() {
  [[ "$1" =~ ^[A-Za-z0-9._-]+(/[A-Za-z0-9._-]+)*$ ]] && [[ "/$1/" != *"/../"* ]] && [[ "/$1/" != *"/.git/"* ]]
}
contains_name() {
  local haystack=$'\n'"$1"$'\n'
  [[ "$haystack" == *$'\n'"$2"$'\n'* ]]
}

PATHS=""
NAMES=""
COUNT=0
while IFS= read -r path; do
  name=${path#"$SOURCE"/}
  if ! safe_relative_path "$name"; then
    echo "warning: skipping $name: only letters, digits, dot, dash, underscore and directory separators are allowed" >&2
    continue
  fi
  PATHS+="$path"$'\n'
  NAMES+="$name"$'\n'
  COUNT=$((COUNT + 1))
done < <(find "$SOURCE" -maxdepth 3 -name '*.png' -size +0 | sort)

INCOMPLETE=0
MISSING=""
while IFS= read -r expected; do
  [[ -n "$expected" ]] || continue
  if ! safe_relative_path "$expected" || [[ "$expected" != *.png ]]; then
    echo "warning: invalid expected screenshot path: $expected" >&2
    INCOMPLETE=1
  elif ! contains_name "$NAMES" "$expected"; then
    MISSING+="$expected"$'\n'
    INCOMPLETE=1
  fi
done <<< "$EXPECTED_SCREENSHOTS"
if [[ "$INCOMPLETE" -eq 1 ]]; then
  echo "warning: not all expected screenshots were produced; published screenshots and the comment will be left unchanged" >&2
fi
echo "Found $COUNT screenshot(s) in $SOURCE"

# [EN] Pushes the folder and prints ONLY the commit id of the branch on its last line. Every git message goes to /dev/null: a rerun with
#      the same screenshots makes `git commit` print "nothing to commit" on stdout, and `SHA=$(publish)` took that text as part of the id.
# [CN] 推送该文件夹，只在最后一行输出分支的提交 id。所有 git 输出都丢弃：用相同截图重跑时，`git commit` 会在 stdout 打印 "nothing to commit"，
#      而 `SHA=$(publish)` 把这段文字当成了 id 的一部分。
publish() {
  local work attempt path
  work=$(mktemp -d)
  # [EN] Runs inside `$(...)`: the trap fires when that subshell ends. [CN] 在 `$(...)` 中运行：子 shell 结束时触发 trap。
  trap 'rm -rf "$work"' EXIT
  {
    git -C "$work" init -q
    git -C "$work" config user.name "github-actions[bot]"
    git -C "$work" config user.email "41898282+github-actions[bot]@users.noreply.github.com"
    git -C "$work" config commit.gpgsign false
    git -C "$work" remote add origin "https://x-access-token:$GITHUB_TOKEN@github.com/$GITHUB_REPOSITORY.git"
  } >/dev/null 2>&1 || return 1
  for attempt in 1 2 3 4; do
    if git -C "$work" fetch -q --depth 1 origin "$BRANCH" >/dev/null 2>&1; then
      git -C "$work" checkout -q -B "$BRANCH" FETCH_HEAD >/dev/null 2>&1 || return 1
    else
      # [EN] The first run: an orphan branch with a README. [CN] 第一次运行：带 README 的孤儿分支。
      git -C "$work" checkout -q --orphan "$BRANCH" >/dev/null 2>&1 || return 1
      git -C "$work" rm -rq --cached . >/dev/null 2>&1 || true
      printf '# CI example screenshots\n\nWritten by scripts/ci-publish-screenshots.sh; one folder per pull request or branch.\n' \
        > "$work/README.md"
    fi
    rm -rf "${work:?}/$FOLDER"
    mkdir -p "$work/$FOLDER"
    while IFS= read -r path; do
      [[ -n "$path" ]] || continue
      name=${path#"$SOURCE"/}
      mkdir -p "$work/$FOLDER/$(dirname "$name")"
      cp "$path" "$work/$FOLDER/$name"
    done <<< "$PATHS"
    git -C "$work" add -A >/dev/null 2>&1
    # [EN] Nothing changed (a rerun, same screenshots): no new commit, the branch head stays. [CN] 没有变化（用相同截图重跑）：不产生新提交，分支 head 不变。
    git -C "$work" commit -q -m "Screenshots of $FOLDER from run $GITHUB_RUN_ID" >/dev/null 2>&1 || true
    if git -C "$work" push -q origin "$BRANCH" >/dev/null 2>&1; then
      git -C "$work" rev-parse HEAD
      return 0
    fi
    if [[ "$attempt" -lt 4 ]]; then
      echo "Push attempt $attempt was rejected; retrying on the new branch head" >&2
      sleep $((attempt * RETRY_SLEEP))
    fi
  done
  return 1
}

SHA=""
if [[ "$COUNT" -gt 0 && "$INCOMPLETE" -eq 0 ]]; then
  if OUTPUT=$(publish); then
    SHA=$(printf '%s\n' "$OUTPUT" | tail -n 1)
    if [[ ! "$SHA" =~ ^[0-9a-f]{40}$ ]]; then
      echo "warning: the branch head is not a commit id ($SHA); linking the artifact files only" >&2
      SHA=""
    fi
  else
    echo "warning: could not push to $BRANCH (read-only token?); linking the artifact files only" >&2
  fi
fi

BODY="$MARKER"$'\n'"### Example screenshots"$'\n\n'
if [[ "$COUNT" -eq 0 ]]; then
  BODY+="No screenshot was produced; see the jobs of [this run]($RUN_URL)."$'\n'
elif [[ -z "$SHA" ]]; then
  BODY+="Screenshots: $(printf '%s' "$NAMES" | tr '\n' ' '). Download the \`example-screenshot-*\` artifact files from [this run]($RUN_URL)."$'\n'
else
  HEADER="|"
  RULE="|"
  CELLS="|"
  while IFS= read -r name; do
    [[ -n "$name" ]] || continue
    HEADER+=" ${name%.png} |"
    RULE+=":---:|"
    CELLS+=" <img src=\"https://raw.githubusercontent.com/$GITHUB_REPOSITORY/$SHA/$FOLDER/$name\" width=\"180\" alt=\"${name%.png}\"> |"
  done <<< "$NAMES"
  BODY+="$HEADER"$'\n'"$RULE"$'\n'"$CELLS"$'\n\n'
  BODY+="From [run $GITHUB_RUN_ID]($RUN_URL), commit ${HEAD:0:7}. Full size: the \`example-screenshot-*\` artifact files."$'\n'
fi
if [[ "$INCOMPLETE" -eq 1 ]]; then
  BODY+="Not all expected screenshots were produced. The previously published screenshots and pull request comment were left unchanged."
  if [[ -n "$MISSING" ]]; then
    BODY+=" Missing: $(printf '%s' "$MISSING" | tr '\n' ' ')."
  fi
  BODY+=$'\n'
fi
printf '%s' "$BODY" >> "$SUMMARY"

# [EN] One comment per pull request, found by the marker, updated in place. Not without a pull request, with an incomplete screenshot set,
#      or when the images were not pushed (the comment would hold broken image links). A failure here is a warning: screenshots are in artifacts.
# [CN] 每个 PR 一条评论，用标记查找，原地更新。没有 PR、截图不完整或图片没有推送成功时不写（评论里会是失效的图片链接）。这里失败只是警告：截图仍在 artifact 中。
if [[ -n "${PR_NUMBER:-}" && -n "$SHA" && "$INCOMPLETE" -eq 0 ]]; then
  if ! existing_list=$(gh api "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" --paginate \
    --jq ".[] | select(.body | startswith(\"$MARKER\")) | .id"); then
    echo "warning: could not list the comments; no comment written" >&2
  else
    existing=$(printf '%s\n' "$existing_list" | sed -n 1p)
    if [[ -n "$existing" ]]; then
      gh api -X PATCH "repos/$GITHUB_REPOSITORY/issues/comments/$existing" -f body="$BODY" >/dev/null \
        || echo "warning: could not update the comment" >&2
    else
      gh api "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" -f body="$BODY" >/dev/null \
        || echo "warning: could not comment" >&2
    fi
  fi
fi
exit 0
