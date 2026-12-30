#!/bin/bash
# Run: scripts/ci-publish-screenshots.sh
#
# [EN] Publishes the example screenshots of ONE workflow run: the PNG files go to the image repository (branch `ci-screenshots`, folder
#      `<IMAGE_FOLDER>/pr-<number>/<lane>/`), and ONE pull request comment per lane shows them inline and lists the run's artifact files below
#      (docs/instructions/ci-cd.md, "Example screenshots as one pull request comment"). Platform neutral: another lane, for example Android, calls
#      the same script from its own workflow after it uploaded its files as artifacts.
#      CONTRACT (environment). Required: GH_TOKEN (or GITHUB_TOKEN; reads the run's artifacts, writes the comment), GITHUB_REPOSITORY,
#      GITHUB_RUN_ID, GITHUB_RUN_NUMBER, SCREENSHOT_RETENTION_DAYS (the retention-days of the upload step). Lane: SCREENSHOT_LANE (lower case
#      letters and digits, default ios); the artifact files of the run are named `example-screenshot-<lane>-<example>` and each holds
#      `<example>.png`. The pull request: PR_NUMBER and HEAD_SHA (its head; the comment names the short sha). Images: SCREENSHOT_DIR (the
#      directory that holds `<example>.png` for every artifact file, for example the result of `actions/download-artifact` with
#      `merge-multiple: true`) and IMAGE_REPO_TOKEN (a token with write access to the image repository: give it ONLY to the step that runs this
#      script; empty or unset means no image is published and the comment lists links only). Optional: GITHUB_RUN_ATTEMPT (default 1),
#      GITHUB_SERVER_URL, GITHUB_STEP_SUMMARY, IMAGE_REPO (default ChenYilong/ChenYilong), IMAGE_REPO_URL (default https://github.com/<IMAGE_REPO>.git),
#      IMAGE_RAW_BASE (default https://raw.githubusercontent.com/<IMAGE_REPO>), IMAGE_BRANCH (ci-screenshots), IMAGE_FOLDER (CYLTabBarController),
#      IMAGE_MAX_BYTES (512000: a larger PNG stays a link), IMAGE_WIDTH (260, the width of the image in the comment), IMAGE_PUSH_TRIES (3).
#      The exit code is 0 whenever the pull request must not fail because of this script (see 4); 2 means a wrong configuration.
#      1. Lists the artifact files of this run (`gh api repos/<repo>/actions/runs/<run>/artifacts`, all pages) whose name starts with
#         `example-screenshot-<lane>-`; of two files with one name the newest. Expired files are counted, not linked.
#      2. Looks for the comment of the lane: author github-actions[bot], first line `<!-- cyl-example-screenshots:<lane> -->`; a comment of
#         another author, or with the marker anywhere but at the start, is never touched. Its second line is `<!-- cyl-example-screenshots-run:
#         <run number>:<run attempt> -->`: a run goes on only when its (run number, run attempt) is not older than the recorded one (a comment
#         without that line counts as older). A run that is not allowed to update neither pushes images nor writes the comment, so a newer list
#         is never replaced by an older run, and an older run still writes when no newer list exists (for example when the newer run skipped
#         the demos).
#      3. Pushes the images (only the PNGs that are complete and not larger than IMAGE_MAX_BYTES) to the image repository: a fresh clone of the
#         branch (an orphan branch is created on the first push), the folder of this pull request and lane replaced as a whole, one new commit
#         (nothing to commit: the current head is used), a plain push; on a rejection by a concurrent push the whole step is redone, up to
#         IMAGE_PUSH_TRIES times. The comment links each image to the commit that holds it: `<IMAGE_RAW_BASE>/<commit>/<folder>/pr-<n>/<lane>/
#         <example>.png`. The token goes to git only through the environment of the git calls (an extra HTTP header, never in a URL or an
#         argument), is masked in the log, and is removed from every message this script prints.
#      4. Never fails the pull request: a failure of the image push (no token, denied, rejected, no network), of the artifact list, of the comment
#         list or of the write (a read-only token) is a warning annotation plus a line in the job summary, and the comment, if it can be written,
#         lists the artifact files only. A missing PR_NUMBER writes the summary only.
#      The comment names the run, its attempt and the commit; for each file the name, size and expiry date as GitHub lists them; the days the
#      files are kept come from the listing (expiry minus creation) and, when the listing has no dates, from SCREENSHOT_RETENTION_DAYS (the
#      comment says which). It is cut below the 65536 characters GitHub allows.
#      Needs bash 3.2 or newer, gh, git, base64. Nothing here has run on GitHub yet.
# [CN] 发布同一次 workflow 运行的示例截图：PNG 文件推送到图片仓库（分支 `ci-screenshots`，目录 `<IMAGE_FOLDER>/pr-<编号>/<通道>/`），每个通道在
#      PR 中有一条评论，内联显示图片，并在下面列出本次运行的 artifact 文件（docs/instructions/ci-cd.md，“Example screenshots as one pull request
#      comment”）。与平台无关：其他通道（例如 Android）在把文件上传为 artifact 之后，在自己的 workflow 里调用同一个脚本。
#      约定（环境变量）。必需：GH_TOKEN（或 GITHUB_TOKEN；读取本次运行的 artifact、写评论）、GITHUB_REPOSITORY、GITHUB_RUN_ID、
#      GITHUB_RUN_NUMBER、SCREENSHOT_RETENTION_DAYS（上传步骤的 retention-days）。通道：SCREENSHOT_LANE（小写字母和数字，默认 ios）；本次运行的
#      artifact 文件名为 `example-screenshot-<通道>-<示例>`，其中是 `<示例>.png`。PR：PR_NUMBER 与 HEAD_SHA（PR 的 head，评论写短 sha）。
#      图片：SCREENSHOT_DIR（存放每个 artifact 对应 `<示例>.png` 的目录，例如带 `merge-multiple: true` 的 `actions/download-artifact` 的结果）和
#      IMAGE_REPO_TOKEN（对图片仓库有写权限的令牌：只给运行本脚本的那一个步骤；为空或未设置表示不发布图片，评论只列链接）。可选：GITHUB_RUN_ATTEMPT
#      （默认 1）、GITHUB_SERVER_URL、GITHUB_STEP_SUMMARY、IMAGE_REPO（默认 ChenYilong/ChenYilong）、IMAGE_REPO_URL（默认
#      https://github.com/<IMAGE_REPO>.git）、IMAGE_RAW_BASE（默认 https://raw.githubusercontent.com/<IMAGE_REPO>）、IMAGE_BRANCH（ci-screenshots）、
#      IMAGE_FOLDER（CYLTabBarController）、IMAGE_MAX_BYTES（512000：更大的 PNG 只保留链接）、IMAGE_WIDTH（260，评论中图片的宽度）、
#      IMAGE_PUSH_TRIES（3）。凡是不应让 PR 因本脚本失败的情况退出码都是 0（见 4）；2 表示配置错误。
#      1. 列出本次运行中名称以 `example-screenshot-<通道>-` 开头的 artifact 文件（`gh api repos/<repo>/actions/runs/<run>/artifacts`，所有分页）；
#         同名取最新的一个。已过期的只计数、不放链接。
#      2. 查找本通道的评论：作者 github-actions[bot]，第一行 `<!-- cyl-example-screenshots:<通道> -->`；其他作者的评论、或标记不在开头的评论绝不修改。
#         评论第二行是 `<!-- cyl-example-screenshots-run:<运行序号>:<运行次数> -->`：只有（运行序号，运行次数）不比记录的更旧才继续（没有这一行
#         的评论视为更旧）。不允许更新的运行既不推送图片也不写评论，所以较新的列表不会被较旧的运行覆盖，而没有更新的列表时（例如更新的运行
#         跳过了 Demo），较旧的运行仍会写入。
#      3. 把图片（只含完整且不超过 IMAGE_MAX_BYTES 的 PNG）推送到图片仓库：重新克隆该分支（第一次推送时创建孤儿分支），整体替换本 PR 本通道的目录，
#         一个新提交（没有变化时使用当前 head），普通推送；被并发推送拒绝时整个步骤重做，最多 IMAGE_PUSH_TRIES 次。评论中的每张图片链接到包含它的提交：
#         `<IMAGE_RAW_BASE>/<提交>/<目录>/pr-<n>/<通道>/<示例>.png`。令牌只通过 git 调用的环境变量传给 git（额外的 HTTP 头，绝不放进 URL 或参数），
#         在日志中被屏蔽，并从本脚本打印的所有信息中去除。
#      4. 绝不让 PR 失败：图片推送（没有令牌、被拒绝、被并发推送拒绝、没有网络）、artifact 列表、评论列表或写入（只读令牌）失败时，只给出警告注解和
#         job summary 中的一行；评论（如果能写）只列 artifact 文件。缺少 PR_NUMBER 时只写 summary。
#      评论写明运行、运行次数和提交；每个文件的名称、大小、过期日期（GitHub 列表返回的内容）；保留天数取自列表（过期时间减创建时间），列表没有日期时
#      取自 SCREENSHOT_RETENTION_DAYS（评论会说明来源）。长度截断在 GitHub 允许的 65536 字符以内。
#      需要 bash 3.2 及以上、gh、git、base64。这里的内容还没有在 GitHub 上运行过。
set -euo pipefail

LANE=${SCREENSHOT_LANE:-ios}
if [[ ! "$LANE" =~ ^[a-z0-9]+$ ]]; then
  echo "error: SCREENSHOT_LANE must be lower case letters and digits (got '$LANE')" >&2
  exit 2
fi
DAYS=${SCREENSHOT_RETENTION_DAYS:-}
if [[ ! "$DAYS" =~ ^[0-9]+$ ]]; then
  echo "error: SCREENSHOT_RETENTION_DAYS (the retention-days of the upload step) must be set to a number" >&2
  exit 2
fi
RUN_NUMBER=${GITHUB_RUN_NUMBER:-}
ATTEMPT=${GITHUB_RUN_ATTEMPT:-1}
if [[ ! "$RUN_NUMBER" =~ ^[0-9]+$ || ! "$ATTEMPT" =~ ^[0-9]+$ ]]; then
  echo "error: GITHUB_RUN_NUMBER must be a number (and GITHUB_RUN_ATTEMPT, when set)" >&2
  exit 2
fi
MARKER="<!-- cyl-example-screenshots:$LANE -->"
KEY="<!-- cyl-example-screenshots-run:$RUN_NUMBER:$ATTEMPT -->"
PREFIX="example-screenshot-$LANE-"
POSTER="github-actions[bot]"
SERVER_URL=${GITHUB_SERVER_URL:-https://github.com}
RUN_URL="$SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
SUMMARY=${GITHUB_STEP_SUMMARY:-/dev/null}
HEAD=${HEAD_SHA:-}
MAX_BODY=60000
IMAGE_REPO=${IMAGE_REPO:-ChenYilong/ChenYilong}
IMAGE_REPO_URL=${IMAGE_REPO_URL:-https://github.com/$IMAGE_REPO.git}
IMAGE_RAW_BASE=${IMAGE_RAW_BASE:-https://raw.githubusercontent.com/$IMAGE_REPO}
IMAGE_BRANCH=${IMAGE_BRANCH:-ci-screenshots}
IMAGE_FOLDER=${IMAGE_FOLDER:-CYLTabBarController}
IMAGE_MAX_BYTES=${IMAGE_MAX_BYTES:-512000}
IMAGE_WIDTH=${IMAGE_WIDTH:-260}
IMAGE_PUSH_TRIES=${IMAGE_PUSH_TRIES:-3}
SHOT_DIR=${SCREENSHOT_DIR:-}
TOKEN=${IMAGE_REPO_TOKEN:-}
unset IMAGE_REPO_TOKEN
export GH_TOKEN=${GH_TOKEN:-${GITHUB_TOKEN:-}}
ERRFILE=$(mktemp)
WORKROOT=$(mktemp -d)
trap 'rm -rf "$ERRFILE" "$WORKROOT"' EXIT
B64=""
HEADER=""
if [[ -n "$TOKEN" ]]; then
  B64=$(printf 'x-access-token:%s' "$TOKEN" | base64 | tr -d '\n')
  HEADER="AUTHORIZATION: basic $B64"
  # [EN] Masks the derived values (the runner masks the secret itself); this line is the only place they are printed. [CN] 屏蔽派生的值（runner 自己会屏蔽 secret）；只有这一行会打印它们。
  echo "::add-mask::$B64"
  echo "::add-mask::$HEADER"
fi

# [EN] Removes the token and the values derived from it from a text. [CN] 从文本中去掉令牌和由它派生的值。
scrub() {
  local text=$1
  if [[ -n "$TOKEN" ]]; then
    text=${text//"$HEADER"/***}
    text=${text//"$B64"/***}
    text=${text//"$TOKEN"/***}
  fi
  printf '%s' "$text"
}
# [EN] One line of the stderr kept in $ERRFILE, scrubbed, safe inside a summary line and a workflow command. [CN] $ERRFILE 中的 stderr 压成一行并去除令牌，可安全用于 summary 和 workflow 命令。
oneline() { scrub "$(tr '\r\n' '  ' < "$ERRFILE" | sed -e 's/::/: :/g' -e 's/[[:space:]]*$//')" | cut -c1-300; }
# [EN] A problem that is not a failure: the annotation, the summary line, the exit code stays 0. [CN] 不算失败的问题：注解、summary 行，退出码仍为 0。
problem() {
  echo "::warning title=Example screenshots ($LANE)::$1"
  echo "warning: $1" >&2
  printf '%s\n' "$1" >> "$SUMMARY"
}
# [EN] A note: the summary and stderr, no annotation. [CN] 提示：写入 summary 和 stderr，没有注解。
note() {
  echo "note: $1" >&2
  printf '%s\n' "$1" >> "$SUMMARY"
}
# [EN] git with the token in the environment of the call only (an extra HTTP header; not in a URL, not in an argument). [CN] 令牌只放在这次调用的环境变量里（额外的 HTTP 头；不在 URL 或参数中）。
git_auth() {
  if [[ -n "$TOKEN" ]]; then
    env GIT_TERMINAL_PROMPT=0 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.extraheader GIT_CONFIG_VALUE_0="$HEADER" git "$@"
  else
    env GIT_TERMINAL_PROMPT=0 git "$@"
  fi
}
# [EN] A complete PNG: the 8-byte signature first, the 8 bytes of the IEND chunk last. [CN] 完整的 PNG：开头是 8 字节签名，结尾是 IEND 块的 8 个字节。
png_complete() {
  [[ "$(head -c 8 "$1" | od -An -tx1 | tr -d ' \n')" == 89504e470d0a1a0a ]] || return 1
  [[ "$(tail -c 8 "$1" | od -An -tx1 | tr -d ' \n')" == 49454e44ae426082 ]]
}

# [EN] 1. The artifact files of this run (expired ones too, to tell "none" from "expired"), one "<id> TAB <name> TAB <size> TAB <expired> TAB <days>
#      TAB <expires_at>" per line; days is the expiry minus the creation date in days, or "-". gh applies --jq to each page.
# [CN] 1. 本次运行的 artifact 文件（含已过期的，以区分“没有”和“已过期”），每行 "<id> TAB <name> TAB <size> TAB <expired> TAB <days> TAB <expires_at>"；
#      days 为过期时间减创建时间的天数，没有则为 "-"。gh 对每一页分别应用 --jq。
FILTER='.artifacts[] | select(.name | startswith("'"$PREFIX"'")) | "\(.id)\t\(.name)\t\(.size_in_bytes)\t\(.expired)\t\(try (((.expires_at | fromdateiso8601) - (.created_at | fromdateiso8601)) / 86400 | round) catch "-")\t\(.expires_at // "-")"'
if ! LISTING=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID/artifacts" --paginate --jq "$FILTER" 2> "$ERRFILE"); then
  problem "Could not list the artifact files of the run: $(oneline)"
  exit 0
fi
# [EN] Newest id per name (two uploads of one name), then by name. [CN] 每个名称取最新的 id（同名上传两次），再按名称排序。
LISTING=$(printf '%s\n' "$LISTING" | sort -t $'\t' -k2,2 -k1,1nr | awk -F'\t' 'NF && !seen[$2]++')

LINES=""
EXAMPLES=""
COUNT=0
EXPIRED=0
LISTED_DAYS=""
while IFS=$'\t' read -r id name size expired days expires; do
  [[ -n "$id" ]] || continue
  if [[ ! "$id" =~ ^[0-9]+$ || ! "$name" =~ ^example-screenshot-[A-Za-z0-9._-]+$ ]]; then
    echo "warning: skipping the artifact file '$name' (id '$id'): the name may hold only letters, digits, dot, dash and underscore" >&2
    continue
  fi
  if [[ "$expired" == "true" ]]; then
    EXPIRED=$((EXPIRED + 1))
    continue
  fi
  [[ "$size" =~ ^[0-9]+$ ]] || size=0
  if [[ -z "$LISTED_DAYS" && "$days" =~ ^[0-9]+$ ]]; then
    LISTED_DAYS=$days
  fi
  LINES+="- [$name]($RUN_URL/artifacts/$id) ($((size / 1024)) KB, expires ${expires:0:10})"$'\n'
  EXAMPLES+="${name#"$PREFIX"}"$'\n'
  COUNT=$((COUNT + 1))
done <<< "$LISTING"

# [EN] The text. IMAGE_ROWS ("<example> TAB <url>" per line, empty when no image was published) decides whether the images are shown.
#      Sets HEADING, BODY and SUMMARY_TEXT. [CN] 文本。IMAGE_ROWS（每行 "<示例> TAB <url>"，没有发布图片时为空）决定是否显示图片。设置 HEADING、BODY、SUMMARY_TEXT。
IMAGE_ROWS=""
IMAGE_SHA=""
compose() {
  local detail what none kept_text intro table kept omitted line example url
  detail="attempt $ATTEMPT${HEAD:+, commit ${HEAD:0:7}}"
  what="[run $GITHUB_RUN_ID]($RUN_URL), $detail"
  HEADING="$MARKER"$'\n'"$KEY"$'\n'"### Example screenshots ($LANE)"$'\n\n'
  if [[ "$COUNT" -eq 0 ]]; then
    if [[ "$EXPIRED" -gt 0 ]]; then
      none="the example screenshot files of this run are no longer available (expired)"
    else
      none="no example screenshot file of the lane \`$LANE\` was found for this run"
    fi
    BODY="${HEADING}[Run $GITHUB_RUN_ID]($RUN_URL), $detail: $none. Links of earlier runs may have expired."$'\n'
    SUMMARY_TEXT="[Run $GITHUB_RUN_ID]($RUN_URL), $detail: $none."
    return 0
  fi
  if [[ -n "$LISTED_DAYS" ]]; then
    kept_text="$LISTED_DAYS days after the upload (from the dates in the listing)"
  else
    kept_text="$DAYS days after the upload (the setting of the workflow; the listing had no dates)"
  fi
  intro="Files uploaded by $what."
  table=""
  if [[ -n "$IMAGE_ROWS" ]]; then
    intro+=" The images are stored in the image repository \`$IMAGE_REPO\` (branch \`$IMAGE_BRANCH\`) and linked to the commit that holds them."
    table="| Example | Screenshot |"$'\n'"|:---|:---|"$'\n'
    while IFS=$'\t' read -r example url; do
      [[ -n "$example" ]] || continue
      table+="| $example | <img src=\"$url\" width=\"$IMAGE_WIDTH\" alt=\"$example\"> |"$'\n'
    done <<< "$IMAGE_ROWS"
    table+=$'\n'
  fi
  intro+=" The artifact files of the run: name, size and expiry date are as GitHub lists them; they are kept $kept_text. The job that writes this comment waits for the build jobs of the run, so the comment can appear hours after the push."$'\n\n'
  # [EN] Cut below GitHub's 65536 characters: whole lines, then a note with the number left out. [CN] 在 GitHub 的 65536 字符以内截断：保留完整的行，再注明省略的数量。
  kept=""
  omitted=0
  while IFS= read -r line; do
    [[ -n "$line" ]] || continue
    if [[ $((${#HEADING} + ${#intro} + ${#table} + ${#kept} + ${#line} + 1)) -gt $MAX_BODY ]]; then
      omitted=$((omitted + 1))
    else
      kept+="$line"$'\n'
    fi
  done <<< "$LINES"
  BODY="$HEADING$intro$table$kept"
  if [[ "$omitted" -gt 0 ]]; then
    BODY+=$'\n'"$omitted more file(s) are not listed (the comment length limit); see the artifact list of the [run]($RUN_URL)."$'\n'
  fi
  SUMMARY_TEXT=${BODY#"$HEADING"}
}
emit_summary() { printf '%s\n' "$SUMMARY_TEXT" >> "$SUMMARY"; }

compose
if [[ -z "${PR_NUMBER:-}" ]]; then
  emit_summary
  problem "PR_NUMBER is not set, so no comment was written and no image was published (the list is in this summary)."
  exit 0
fi

# [EN] 2. The comment of this lane: the marker AND the author github-actions[bot] (a person's comment that starts with the marker is not ours).
#      One line per comment: "<id> TAB <the second line of the body>". The first one is updated (the oldest); a second one is only reported.
#      A failing lookup writes nothing: it must never make a duplicate.
# [CN] 2. 本通道的评论：标记且作者是 github-actions[bot]（某人写的以标记开头的评论不是我们的）。每条评论一行："<id> TAB <正文第二行>"。
#      更新第一条（最早的）；第二条只报告。查找失败时什么都不写：绝不能产生重复评论。
LOOKUP='.[] | select(.user.login == "'"$POSTER"'") | select(.body | startswith("'"$MARKER"'")) | "\(.id)\t\(.body | split("\n")[1] // "-")"'
if ! EXISTING=$(gh api "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" --paginate --jq "$LOOKUP" 2> "$ERRFILE"); then
  emit_summary
  problem "Could not list the comments of pull request $PR_NUMBER, so no comment was written and no image was published: $(oneline)"
  exit 0
fi
FOUND=$(printf '%s\n' "$EXISTING" | sed -n 1p)
ID=${FOUND%%$'\t'*}
if [[ "$(printf '%s\n' "$EXISTING" | grep -c '[0-9]' || true)" -gt 1 ]]; then
  echo "warning: more than one $POSTER comment with the marker of the lane $LANE; updating the first" >&2
fi
if [[ -z "$ID" && "$COUNT" -eq 0 ]]; then
  emit_summary
  exit 0
fi

# [EN] The comment keeps the list of the newest run: a run older than the one recorded in the comment leaves it alone (a comment without a
#      record counts as older). The image push and both comment writes below are behind this check.
# [CN] 评论保留最新运行的列表：比评论中记录的更旧的运行不改动评论（没有记录的评论视为更旧）。下面的图片推送和两种评论写入都在这个检查之后。
if [[ -n "$ID" ]]; then
  RECORD=${FOUND#*$'\t'}
  RECORD_PATTERN='^<!-- cyl-example-screenshots-run:([0-9]+):([0-9]+) -->$'
  OLD_NUMBER=0
  OLD_ATTEMPT=0
  if [[ "$RECORD" =~ $RECORD_PATTERN ]]; then
    OLD_NUMBER=${BASH_REMATCH[1]}
    OLD_ATTEMPT=${BASH_REMATCH[2]}
  fi
  if [[ "$OLD_NUMBER" -gt "$RUN_NUMBER" || ( "$OLD_NUMBER" -eq "$RUN_NUMBER" && "$OLD_ATTEMPT" -gt "$ATTEMPT" ) ]]; then
    emit_summary
    printf '%s\n' "The comment already lists a newer run (run number $OLD_NUMBER, attempt $OLD_ATTEMPT); this run (number $RUN_NUMBER, attempt $ATTEMPT) leaves it alone." | tee -a "$SUMMARY" >&2
    exit 0
  fi
fi

# [EN] 3. The images. Every failure is a warning and leaves IMAGE_ROWS empty: the comment then lists the artifact files only.
# [CN] 3. 图片。任何失败都只是警告，IMAGE_ROWS 保持为空：评论就只列 artifact 文件。
publish_images() {
  local example file size rows="" staged=0 folder attempt clone reason url sha out dest
  if [[ -z "$SHOT_DIR" || ! -d "$SHOT_DIR" ]]; then
    note "No directory of screenshots was given (SCREENSHOT_DIR): no image is published; the comment lists the artifact files."
    return 0
  fi
  if [[ -z "$TOKEN" ]]; then
    note "No token for the image repository (a pull request from a fork or Dependabot is expected to run without the secret): no image is published; the comment lists the artifact files."
    return 0
  fi
  folder="$IMAGE_FOLDER/pr-$PR_NUMBER/$LANE"
  dest="$WORKROOT/stage"
  mkdir -p "$dest"
  while IFS= read -r example; do
    [[ -n "$example" ]] || continue
    file="$SHOT_DIR/$example.png"
    if [[ ! -f "$file" ]]; then
      continue
    fi
    size=$(wc -c < "$file" | tr -d ' ')
    if ! png_complete "$file"; then
      note "The screenshot of $example is not a complete PNG: it stays a link."
      continue
    fi
    if [[ "$size" -gt "$IMAGE_MAX_BYTES" ]]; then
      note "The screenshot of $example is $((size / 1024)) KB, over the limit of $((IMAGE_MAX_BYTES / 1024)) KB: it stays a link."
      continue
    fi
    cp "$file" "$dest/$example.png"
    staged=$((staged + 1))
  done <<< "$EXAMPLES"
  if [[ "$staged" -eq 0 ]]; then
    note "No screenshot is small and complete enough to publish: the comment lists the artifact files."
    return 0
  fi
  attempt=0
  reason=""
  while [[ "$attempt" -lt "$IMAGE_PUSH_TRIES" ]]; do
    attempt=$((attempt + 1))
    clone="$WORKROOT/clone-$attempt"
    out=$(git_auth ls-remote --exit-code --heads "$IMAGE_REPO_URL" "$IMAGE_BRANCH" 2> "$ERRFILE" || echo "rc=$?")
    if [[ "$out" == "rc=2" ]]; then
      mkdir -p "$clone"
      git -C "$clone" init -q . > /dev/null 2>&1
      git -C "$clone" checkout -q --orphan "$IMAGE_BRANCH" > /dev/null 2>&1
      git -C "$clone" remote add origin "$IMAGE_REPO_URL"
    elif [[ "$out" == rc=* ]]; then
      reason="the branch list of the image repository failed: $(oneline)"
      break
    elif ! git_auth clone -q --depth 1 --branch "$IMAGE_BRANCH" "$IMAGE_REPO_URL" "$clone" > /dev/null 2> "$ERRFILE"; then
      reason="the clone of the image repository failed: $(oneline)"
      break
    fi
    rm -rf "${clone:?}/$folder"
    mkdir -p "$clone/$folder"
    cp "$dest"/*.png "$clone/$folder/"
    git -C "$clone" add -A -- "$folder" > /dev/null 2>&1
    if git -C "$clone" diff --cached --quiet; then
      # [EN] Nothing changed since the last publish: the image is already in the branch; no commit, the current head is used. [CN] 自上次发布以来没有变化：图片已在分支中；不提交，使用当前的 head。
      sha=$(git -C "$clone" rev-parse HEAD 2> /dev/null || true)
    else
      if ! git -C "$clone" -c user.name="$POSTER" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" commit -q \
        -m "ci: example screenshots of pull request $PR_NUMBER ($LANE), run $GITHUB_RUN_ID attempt $ATTEMPT" > /dev/null 2> "$ERRFILE"; then
        reason="the commit in the image repository failed: $(oneline)"
        break
      fi
      sha=$(git -C "$clone" rev-parse HEAD 2> /dev/null || true)
      if git_auth -C "$clone" push -q origin "HEAD:refs/heads/$IMAGE_BRANCH" > /dev/null 2> "$ERRFILE"; then
        reason=""
      else
        reason="the push to the image repository failed: $(oneline)"
        if grep -q -i -e 'non-fast-forward' -e 'fetch first' -e 'failed to update ref' -e 'cannot lock ref' "$ERRFILE"; then
          continue
        fi
        break
      fi
    fi
    if [[ ! "$sha" =~ ^[0-9a-f]{40}$ ]]; then
      reason="the commit id of the image repository is not readable"
      break
    fi
    IMAGE_SHA=$sha
    reason=""
    break
  done
  if [[ -z "$IMAGE_SHA" ]]; then
    problem "The screenshots were not published to the image repository (${reason:-no attempt was made}); the comment lists the artifact files only."
    return 0
  fi
  while IFS= read -r example; do
    [[ -n "$example" && -f "$dest/$example.png" ]] || continue
    url="$IMAGE_RAW_BASE/$IMAGE_SHA/$folder/$example.png"
    rows+="$example"$'\t'"$url"$'\n'
  done <<< "$EXAMPLES"
  IMAGE_ROWS=$rows
}
if [[ "$COUNT" -gt 0 ]]; then
  publish_images
fi
compose
emit_summary

# [EN] Writing can fail (a read-only token on a fork pull request): a warning, the list is in the job summary. [CN] 写入可能失败（fork PR 的只读令牌）：警告，列表在 job summary 中。
if [[ -n "$ID" ]]; then
  gh api -X PATCH "repos/$GITHUB_REPOSITORY/issues/comments/$ID" -f body="$BODY" > /dev/null 2> "$ERRFILE" \
    || problem "Could not update the comment (the list is in this summary): $(oneline)"
else
  gh api "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" -f body="$BODY" > /dev/null 2> "$ERRFILE" \
    || problem "Could not write the comment (the list is in this summary): $(oneline)"
fi
exit 0
