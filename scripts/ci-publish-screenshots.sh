#!/bin/bash
# Run: scripts/ci-publish-screenshots.sh
#
# [EN] Publishes the example screenshots of ONE workflow run: the PNG files go to the image repository (branch `ci-screenshots`, folder
#      `CYLTabBarController/pr-<number>/<lane>/`), and ONE pull request comment per lane shows them inline and lists the run's artifact files
#      below (docs/instructions/ci-cd.md, "Example screenshots as one pull request comment"). Another lane, for example Android, can call the
#      same script from its own workflow after it uploaded its files as run files.
#      CONTRACT (environment). Required: GH_TOKEN (or GITHUB_TOKEN; reads the run's files, writes the comment), GITHUB_REPOSITORY,
#      GITHUB_RUN_ID, GITHUB_RUN_NUMBER. Lane: SCREENSHOT_LANE (lower case letters and digits, default ios); the artifact files of the run are
#      named `example-screenshot-<lane>-<example>` and each holds `<example>.png`. The pull request: PR_NUMBER (digits only) and HEAD_SHA (its
#      head; the comment names the short sha). Images: SCREENSHOT_DIR (the directory that holds `<example>.png` for every artifact file, for
#      example the result of `actions/download-artifact` with `merge-multiple: true`) and IMAGE_REPO_TOKEN (a token with write access to the
#      image repository: give it ONLY to the step that runs this script; empty or unset means no image is published and the comment lists
#      links only). Optional: GITHUB_RUN_ATTEMPT (default 1), GITHUB_SERVER_URL, GITHUB_STEP_SUMMARY, IMAGE_MAX_BYTES (2097152: a larger PNG
#      stays a link), IMAGE_WIDTH (220, the width of the image in the comment), IMAGE_PUSH_TRIES (3), IMAGE_GIT_TIMEOUT (40 seconds per
#      network git call), IMAGE_GIT_BUDGET (240 seconds for all tries). The target is fixed in this script and cannot be set from the
#      environment: repository ChenYilong/ChenYilong over https://github.com/, branch `ci-screenshots`, folder `CYLTabBarController`.
#      The exit code is 0 whenever the pull request must not fail because of this script (see 4); 2 means a wrong configuration.
#      1. Lists the artifact files of this run (`gh api repos/<repo>/actions/runs/<run>/artifacts`, all pages) whose name starts with
#         `example-screenshot-<lane>-`; of two files with one name the newest. Expired files are counted, not linked.
#      2. Looks for the comment of the lane: author github-actions[bot], first line `<!-- cyl-example-screenshots:<lane> -->`; a comment of
#         another author, or with the marker anywhere but at the start, is never touched. Its second line is `<!-- cyl-example-screenshots-run:
#         <run number>:<run attempt> -->`: a run goes on only when its (run number, run attempt) is not older than the recorded one (a comment
#         without that line counts as older). A run that is not allowed to update neither pushes images nor writes the comment.
#      3. Pushes the images (only the PNGs that are complete and not larger than IMAGE_MAX_BYTES; the bytes are not changed) to the image
#         repository: `git fetch --depth 1 --filter=blob:none` of the branch into an empty repository (no checkout; an orphan branch is
#         created on the first push), the folder of this pull request and lane replaced as a whole in a new tree, one new commit on the
#         fetched tip (nothing changed: the tip is used), a plain push; on a rejection by a concurrent push everything is redone, up to
#         IMAGE_PUSH_TRIES times and IMAGE_GIT_BUDGET seconds. Every network git call is cut after IMAGE_GIT_TIMEOUT seconds and has
#         http.lowSpeedLimit/lowSpeedTime. The script never deletes anything in the image repository except the folder of this pull request
#         and lane inside its own new commit. The comment links each image to the commit that holds it:
#         `https://raw.githubusercontent.com/ChenYilong/ChenYilong/<commit>/CYLTabBarController/pr-<n>/<lane>/<example>.png`.
#      TOKEN. The token goes to git only as the extra header `http.https://github.com/.extraheader` (so only https://github.com/ gets it), set
#      with `export` inside a subshell around each git network call. The header is in the environment of that git process and of the processes it
#      starts, including the helper processes of with_timeout (`sleep`, `pkill`, `mktemp`, `rm`, `cat`, `date`); no other process has it, and no
#      process has the token itself in its environment. The token is no argument of any program: `base64` gets it on its standard input and `gh`
#      does not get it (the test writes the whole environment of every process of a run to a log and checks this). The script masks the derived
#      values in the log (`::add-mask::`), removes the token from every message it prints, and never uses `set -x`.
#      4. Never fails the pull request: a failure of the image push (no token, denied, rejected, no network, a git step failing or
#         hanging), of the artifact list, of the comment list or of the write (a read-only token) is a warning annotation plus a line in the
#         job summary, and the comment, if it can be written, lists the artifact files only. A missing PR_NUMBER writes the summary only.
#      The comment names the lane (the platform), the run, its attempt, the commit and the time (UTC); for each file the name, size and expiry date as GitHub lists them. Long lists are
#      cut below the 65536 characters GitHub allows, images first, with a line that says how many are not shown. A PNG is checked by its first
#      and last 8 bytes only (signature and IEND), not decoded.
#      Needs bash 3.2 or newer, gh, git (2.32 or newer for the test), base64.
# [CN] 发布同一次 workflow 运行的示例截图：PNG 文件推送到图片仓库（分支 `ci-screenshots`，目录 `CYLTabBarController/pr-<编号>/<通道>/`），每个通道在
#      PR 中有一条评论，内联显示图片，并在下面列出本次运行的 artifact 文件（docs/instructions/ci-cd.md，“Example screenshots as one pull request
#      comment”）。其他通道（例如 Android）在把文件上传为 artifact 之后，可以在自己的 workflow 里调用同一个脚本。
#      约定（环境变量）。必需：GH_TOKEN（或 GITHUB_TOKEN；读取本次运行的 artifact、写评论）、GITHUB_REPOSITORY、GITHUB_RUN_ID、
#      GITHUB_RUN_NUMBER。通道：SCREENSHOT_LANE（小写字母和数字，默认 ios）；本次运行的 artifact 文件名为 `example-screenshot-<通道>-<示例>`，其中是
#      `<示例>.png`。PR：PR_NUMBER（只能是数字）与 HEAD_SHA（PR 的 head，评论写短 sha）。图片：SCREENSHOT_DIR（存放每个 artifact 对应
#      `<示例>.png` 的目录，例如带 `merge-multiple: true` 的 `actions/download-artifact` 的结果）和 IMAGE_REPO_TOKEN（对图片仓库有写权限的令牌：
#      只给运行本脚本的那一个步骤；为空或未设置表示不发布图片，评论只列链接）。可选：GITHUB_RUN_ATTEMPT（默认 1）、GITHUB_SERVER_URL、
#      GITHUB_STEP_SUMMARY、IMAGE_MAX_BYTES（2097152：更大的 PNG 只保留链接）、IMAGE_WIDTH（220，评论中图片的宽度）、IMAGE_PUSH_TRIES（3）、
#      IMAGE_GIT_TIMEOUT（每次网络 git 调用 40 秒）、IMAGE_GIT_BUDGET（所有尝试共 240 秒）。目标写死在本脚本中，不能由环境变量设置：
#      https://github.com/ 上的仓库 ChenYilong/ChenYilong、分支 `ci-screenshots`、目录 `CYLTabBarController`。
#      凡是不应让 PR 因本脚本失败的情况退出码都是 0（见 4）；2 表示配置错误。
#      1. 列出本次运行中名称以 `example-screenshot-<通道>-` 开头的 artifact 文件（`gh api repos/<repo>/actions/runs/<run>/artifacts`，所有分页）；
#         同名取最新的一个。已过期的只计数、不放链接。
#      2. 查找本通道的评论：作者 github-actions[bot]，第一行 `<!-- cyl-example-screenshots:<通道> -->`；其他作者的评论、或标记不在开头的评论绝不修改。
#         评论第二行是 `<!-- cyl-example-screenshots-run:<运行序号>:<运行次数> -->`：只有（运行序号，运行次数）不比记录的更旧才继续（没有这一行
#         的评论视为更旧）。不允许更新的运行既不推送图片也不写评论。
#      3. 把图片（只含完整且不超过 IMAGE_MAX_BYTES 的 PNG，字节不改动）推送到图片仓库：在空仓库中 `git fetch --depth 1 --filter=blob:none` 该分支
#         （不检出；第一次推送时创建孤儿分支），在新的树中整体替换本 PR 本通道的目录，在取到的分支末端上做一个新提交（没有变化时使用该末端），
#         普通推送；被并发推送拒绝时全部重做，最多 IMAGE_PUSH_TRIES 次且不超过 IMAGE_GIT_BUDGET 秒。每次网络 git 调用在 IMAGE_GIT_TIMEOUT 秒后被
#         截断，并带 http.lowSpeedLimit/lowSpeedTime。除了在自己新提交里替换本 PR 本通道的目录，脚本不会删除图片仓库中的任何内容。评论中的每张图片
#         链接到包含它的提交：`https://raw.githubusercontent.com/ChenYilong/ChenYilong/<提交>/CYLTabBarController/pr-<n>/<通道>/<示例>.png`。
#      令牌。令牌只作为额外头 `http.https://github.com/.extraheader`（只有 https://github.com/ 会收到）交给 git，在每次网络 git 调用外面的子 shell 里
#      用 `export` 设置。该头在这个 git 进程及其启动的进程的环境变量中，包括 with_timeout 的辅助进程（`sleep`、`pkill`、`mktemp`、`rm`、`cat`、
#      `date`）；没有其他进程有它，也没有任何进程的环境变量里有令牌本身。令牌不是任何程序的参数：`base64` 从标准输入得到它，`gh` 得不到它（测试把
#      一次运行中每个进程的完整环境写入日志并检查这一点）。脚本在日志中屏蔽派生的值（`::add-mask::`），从打印的所有信息中去除令牌，且从不使用 `set -x`。
#      4. 绝不让 PR 失败：图片推送（没有令牌、被拒绝、被并发推送拒绝、没有网络、某个 git 步骤失败或挂起）、artifact 列表、评论列表或写入（只读令牌）
#         失败时，只给出警告注解和 job summary 中的一行；评论（如果能写）只列 artifact 文件。缺少 PR_NUMBER 时只写 summary。
#      评论写明运行、运行次数和提交；每个文件的名称、大小、过期日期（GitHub 列表返回的内容）。过长时截断在 GitHub 允许的 65536 字符以内，先截图片，
#      并写明有多少没有显示。PNG 只检查开头和结尾各 8 个字节（签名和 IEND），不解码。
#      需要 bash 3.2 及以上、gh、git（测试需要 2.32 及以上）、base64。
set -euo pipefail

LANE=${SCREENSHOT_LANE:-ios}
if [[ ! "$LANE" =~ ^[a-z0-9]+$ ]]; then
  echo "error: SCREENSHOT_LANE must be lower case letters and digits (got '$LANE')" >&2
  exit 2
fi
RUN_NUMBER=${GITHUB_RUN_NUMBER:-}
ATTEMPT=${GITHUB_RUN_ATTEMPT:-1}
if [[ ! "$RUN_NUMBER" =~ ^[0-9]+$ || ! "$ATTEMPT" =~ ^[0-9]+$ ]]; then
  echo "error: GITHUB_RUN_NUMBER must be a number (and GITHUB_RUN_ATTEMPT, when set)" >&2
  exit 2
fi
PR_NUMBER=${PR_NUMBER:-}
if [[ -n "$PR_NUMBER" && ! "$PR_NUMBER" =~ ^[0-9]+$ ]]; then
  echo "error: PR_NUMBER must be digits only (got '$PR_NUMBER')" >&2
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
# [EN] Where the images go: fixed here, never read from the environment. [CN] 图片的去向：写死在这里，不从环境变量读取。
IMAGE_REPO=ChenYilong/ChenYilong
IMAGE_REPO_URL=https://github.com/ChenYilong/ChenYilong.git
IMAGE_RAW_BASE=https://raw.githubusercontent.com/ChenYilong/ChenYilong
IMAGE_BRANCH=ci-screenshots
IMAGE_FOLDER=CYLTabBarController
IMAGE_MAX_BYTES=${IMAGE_MAX_BYTES:-2097152}
IMAGE_WIDTH=${IMAGE_WIDTH:-220}
IMAGE_PUSH_TRIES=${IMAGE_PUSH_TRIES:-3}
GIT_TIMEOUT=${IMAGE_GIT_TIMEOUT:-40}
GIT_BUDGET=${IMAGE_GIT_BUDGET:-240}
for number in "$IMAGE_MAX_BYTES" "$IMAGE_WIDTH" "$IMAGE_PUSH_TRIES" "$GIT_TIMEOUT" "$GIT_BUDGET"; do
  if [[ ! "$number" =~ ^[0-9]+$ ]]; then
    echo "error: IMAGE_MAX_BYTES, IMAGE_WIDTH, IMAGE_PUSH_TRIES, IMAGE_GIT_TIMEOUT and IMAGE_GIT_BUDGET must be numbers (got '$number')" >&2
    exit 2
  fi
done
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
  local message=$1
  echo "::warning title=Example screenshots ($LANE)::$message"
  echo "warning: $message" >&2
  printf '%s\n' "$message" >> "$SUMMARY"
}
# [EN] A note: the summary and stderr, no annotation. [CN] 提示：写入 summary 和 stderr，没有注解。
note() {
  local message=$1
  echo "note: $message" >&2
  printf '%s\n' "$message" >> "$SUMMARY"
}

# [EN] Runs a command and ends it, and every process it started, after N seconds (macOS has no `timeout`, the ubuntu runner has one: this
#      helper is the same on both). The command runs in its own process group (`set -m`); the watcher kills the whole group. Returns 124 when
#      the command was cut. [CN] 运行命令，N 秒后结束它及它启动的所有进程（macOS 没有 `timeout`，ubuntu runner 有：这个函数在两者上相同）。
#      命令在自己的进程组中运行（`set -m`），监视进程杀掉整个进程组。命令被截断时返回 124。
with_timeout() {
  local seconds=$1 pid watcher dir status=0
  shift
  dir=$(mktemp -d)
  set -m
  "$@" &
  pid=$!
  set +m
  ( sleep "$seconds"; [ -e "$dir/done" ] && exit 0; : > "$dir/cut"; kill -TERM -- "-$pid"; sleep 1; kill -KILL -- "-$pid" ) > /dev/null 2>&1 &
  watcher=$!
  wait "$pid" 2> /dev/null || status=$?
  : > "$dir/done"
  pkill -TERM -P "$watcher" 2> /dev/null || true
  kill -TERM "$watcher" 2> /dev/null || true
  wait "$watcher" 2> /dev/null || true
  if [[ "$status" -ne 0 && -e "$dir/cut" ]]; then
    status=124
  fi
  rm -rf "$dir"
  return "$status"
}
# [EN] A git call that talks to the image repository: cut after $GIT_TIMEOUT seconds, slow connections ended. The token is exported inside this
#      subshell only, as the header of https://github.com/ (the form actions/checkout uses); there is no `env` and no `timeout` program, so it
#      is in no argument of any process. [CN] 访问图片仓库的 git 调用：超过 $GIT_TIMEOUT 秒就被截断，过慢的连接被结束。令牌只在这个子 shell 里
#      export，作为 https://github.com/ 的头（与 actions/checkout 相同的形式）；没有 `env` 和 `timeout` 程序，所以任何进程的参数里都没有它。
git_net() {
  (
    export GIT_TERMINAL_PROMPT=0
    if [[ -n "$TOKEN" ]]; then
      export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="http.https://github.com/.extraheader" GIT_CONFIG_VALUE_0="$HEADER"
    fi
    with_timeout "$GIT_TIMEOUT" git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=20 "$@"
  )
}
# [EN] A complete PNG: the 8-byte signature first, the 8 bytes of the IEND chunk last. [CN] 完整的 PNG：开头是 8 字节签名，结尾是 IEND 块的 8 个字节。
png_complete() {
  local file=$1
  [[ "$(head -c 8 "$file" | od -An -tx1 | tr -d ' \n')" == 89504e470d0a1a0a ]] || return 1
  [[ "$(tail -c 8 "$file" | od -An -tx1 | tr -d ' \n')" == 49454e44ae426082 ]]
}

# [EN] 1. The artifact files of this run (expired ones too, to tell "none" from "expired"), one "<id> TAB <name> TAB <size> TAB <expired> TAB
#      <expires_at>" per line. gh applies --jq to each page; the filter uses no `try` and no date function, so it reads the same in jq and gojq.
# [CN] 1. 本次运行的 artifact 文件（含已过期的，以区分“没有”和“已过期”），每行 "<id> TAB <name> TAB <size> TAB <expired> TAB <expires_at>"。
#      gh 对每一页分别应用 --jq；过滤器不用 `try` 和日期函数，在 jq 与 gojq 中写法相同。
FILTER='.artifacts[] | select(.name | startswith("'"$PREFIX"'")) | "\(.id)\t\(.name)\t\(.size_in_bytes)\t\(.expired)\t\(.expires_at // "-")"'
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
while IFS=$'\t' read -r id name size expired expires; do
  [[ -n "$id" ]] || continue
  if [[ ! "$id" =~ ^[0-9]+$ || ! "$name" =~ ^example-screenshot-[A-Za-z0-9._-]+$ || ! "${name#"$PREFIX"}" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
    echo "warning: skipping the artifact file '$name' (id '$id'): the example name must start with a letter or digit and may hold only letters, digits, dot, dash and underscore" >&2
    continue
  fi
  if [[ "$expired" == "true" ]]; then
    EXPIRED=$((EXPIRED + 1))
    continue
  fi
  [[ "$size" =~ ^[0-9]+$ ]] || size=0
  LINES+="- [$name]($RUN_URL/artifacts/$id) ($((size / 1024)) KB, expires ${expires:0:10})"$'\n'
  EXAMPLES+="${name#"$PREFIX"}"$'\n'
  COUNT=$((COUNT + 1))
done <<< "$LISTING"
# [EN] The text. IMAGE_ROWS ("<example> TAB <url>" per line, empty when no image was published) decides whether the images are shown.
#      Sets HEADING, BODY and SUMMARY_TEXT. [CN] 文本。IMAGE_ROWS（每行 "<示例> TAB <url>"，没有发布图片时为空）决定是否显示图片。设置 HEADING、BODY、SUMMARY_TEXT。
IMAGE_ROWS=""
IMAGE_SHA=""
compose() {
  local detail what none intro table kept omitted omitted_images row line example url
  detail="attempt $ATTEMPT${HEAD:+, commit ${HEAD:0:7}}, $(date -u '+%Y-%m-%d %H:%M UTC')"
  what="[run $GITHUB_RUN_ID]($RUN_URL), $detail"
  HEADING="$MARKER"$'\n'"$KEY"$'\n'"### Example screenshots ($LANE)"$'\n\n'
  if [[ "$COUNT" -eq 0 ]]; then
    if [[ "$EXPIRED" -gt 0 ]]; then
      none="the example screenshot files of this run are no longer available (expired)"
    else
      none="no example screenshot file of the lane \`$LANE\` was found for this run"
    fi
    BODY="${HEADING}[Run $GITHUB_RUN_ID]($RUN_URL), $detail: $none. Images that an earlier run pushed stay in the image repository \`$IMAGE_REPO\` (folder \`$IMAGE_FOLDER/pr-${PR_NUMBER:-<number>}/$LANE\`); links of earlier runs may have expired."$'\n'
    SUMMARY_TEXT="[Run $GITHUB_RUN_ID]($RUN_URL), $detail: $none."
    return 0
  fi
  intro="Files uploaded by $what."
  table=""
  omitted_images=0
  if [[ -n "$IMAGE_ROWS" ]]; then
    intro+=" The images are stored in the image repository \`$IMAGE_REPO\` (branch \`$IMAGE_BRANCH\`) and linked to the commit that holds them."
    table="| Example | Screenshot |"$'\n'"|:---|:---|"$'\n'
    while IFS=$'\t' read -r example url; do
      [[ -n "$example" ]] || continue
      row="| $example | <img src=\"$url\" width=\"$IMAGE_WIDTH\" alt=\"$example\"> |"$'\n'
      # [EN] Room is kept for the notes and the first links. [CN] 为说明和前几个链接留出空间。
      if [[ $((${#HEADING} + ${#intro} + ${#table} + ${#row} + 1500)) -gt $MAX_BODY ]]; then
        omitted_images=$((omitted_images + 1))
      else
        table+="$row"
      fi
    done <<< "$IMAGE_ROWS"
    if [[ "$omitted_images" -gt 0 ]]; then
      table+=$'\n'"$omitted_images more image(s) are not shown (the comment length limit); they are in the image repository and in the artifact files below."$'\n'
    fi
    table+=$'\n'
  fi
  intro+=" The artifact files of the run: name, size and expiry date are as GitHub lists them. This comment is written after the build jobs of the run have finished."$'\n\n'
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
if [[ -z "$PR_NUMBER" ]]; then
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

# [EN] 3. The images. Sets IMAGE_SHA and returns 0 when the images are in the image repository; otherwise returns 1 with REASON set. Every
#      command is checked by hand (this function runs inside `if`, where `set -e` does not apply). The folder of this pull request and lane is
#      replaced in a new tree built from the fetched tip (blobless, depth 1, no checkout), so the work does not grow with the branch.
# [CN] 3. 图片。图片已在图片仓库时设置 IMAGE_SHA 并返回 0；否则设置 REASON 并返回 1。每个命令都手动检查（本函数在 `if` 中运行，`set -e` 不起作用）。
#      本 PR 本通道的目录在由取到的分支末端（无 blob、深度 1、不检出）构建的新树中被替换，所以工作量不随分支增长。
REASON=""
FOLDER="$IMAGE_FOLDER/pr-$PR_NUMBER/$LANE"
STAGE="$WORKROOT/stage"
push_images() {
  local attempt=0 clone rc tip tree tip_tree sha started=$SECONDS
  while [[ "$attempt" -lt "$IMAGE_PUSH_TRIES" ]]; do
    if [[ "$attempt" -gt 0 && $((SECONDS - started)) -ge "$GIT_BUDGET" ]]; then
      REASON="the time budget of $GIT_BUDGET seconds is used up (last problem: $REASON)"
      return 1
    fi
    attempt=$((attempt + 1))
    clone="$WORKROOT/clone-$attempt"
    rc=0
    git_net ls-remote --exit-code --heads "$IMAGE_REPO_URL" "refs/heads/$IMAGE_BRANCH" > /dev/null 2> "$ERRFILE" || rc=$?
    if [[ "$rc" -eq 124 ]]; then
      REASON="the branch list of the image repository timed out after $GIT_TIMEOUT seconds"
      return 1
    elif [[ "$rc" -ne 0 && "$rc" -ne 2 ]]; then
      REASON="the branch list of the image repository failed: $(oneline)"
      return 1
    fi
    if ! git init -q "$clone" > /dev/null 2> "$ERRFILE" || ! git -C "$clone" remote add origin "$IMAGE_REPO_URL" > /dev/null 2>> "$ERRFILE"; then
      REASON="the local repository could not be created: $(oneline)"
      return 1
    fi
    tip=""
    if [[ "$rc" -eq 0 ]]; then
      # [EN] An existing branch: fetch its tip only (one commit, the trees, no file contents). [CN] 分支已存在：只取末端（一个提交、树，没有文件内容）。
      git -C "$clone" config remote.origin.promisor true
      git -C "$clone" config remote.origin.partialclonefilter blob:none
      git -C "$clone" config extensions.partialClone origin
      rc=0
      git_net -C "$clone" fetch -q --depth 1 --filter=blob:none origin "refs/heads/$IMAGE_BRANCH" > /dev/null 2> "$ERRFILE" || rc=$?
      if [[ "$rc" -eq 124 ]]; then
        REASON="the fetch from the image repository timed out after $GIT_TIMEOUT seconds"
        return 1
      elif [[ "$rc" -ne 0 ]]; then
        REASON="the fetch from the image repository failed: $(oneline)"
        return 1
      fi
      tip=$(git -C "$clone" rev-parse FETCH_HEAD 2> /dev/null || true)
      if [[ ! "$tip" =~ ^[0-9a-f]{40}$ ]]; then
        REASON="the fetched tip of the image repository is not readable"
        return 1
      fi
      if ! git -C "$clone" read-tree "$tip" > /dev/null 2> "$ERRFILE" \
        || ! git -C "$clone" rm -r -q --cached --ignore-unmatch -- "$FOLDER" > /dev/null 2>> "$ERRFILE"; then
        REASON="the tree of the image repository could not be read: $(oneline)"
        return 1
      fi
    fi
    if ! mkdir -p "$clone/$FOLDER" || ! cp "$STAGE"/*.png "$clone/$FOLDER/" \
      || ! git -C "$clone" add -- "$FOLDER" > /dev/null 2> "$ERRFILE"; then
      REASON="the images could not be staged: $(oneline)"
      return 1
    fi
    if ! tree=$(git -C "$clone" write-tree --missing-ok 2> "$ERRFILE") || [[ ! "$tree" =~ ^[0-9a-f]{40}$ ]]; then
      REASON="the new tree could not be written: $(oneline)"
      return 1
    fi
    tip_tree=""
    if [[ -n "$tip" ]]; then
      tip_tree=$(git -C "$clone" rev-parse "$tip^{tree}" 2> /dev/null || true)
    fi
    if [[ -n "$tip" && "$tree" == "$tip_tree" ]]; then
      # [EN] Nothing changed since the last publish: the images are already in the branch; no commit, the fetched tip is used. [CN] 自上次发布以来没有变化：图片已在分支中；不提交，使用取到的末端。
      sha=$tip
    else
      if [[ -n "$tip" ]]; then
        sha=$(GIT_AUTHOR_NAME="$POSTER" GIT_AUTHOR_EMAIL="41898282+github-actions[bot]@users.noreply.github.com" GIT_COMMITTER_NAME="$POSTER" GIT_COMMITTER_EMAIL="41898282+github-actions[bot]@users.noreply.github.com" \
          git -C "$clone" commit-tree "$tree" -p "$tip" -m "ci: example screenshots of pull request $PR_NUMBER ($LANE), run $GITHUB_RUN_ID attempt $ATTEMPT" 2> "$ERRFILE") || sha=""
      else
        sha=$(GIT_AUTHOR_NAME="$POSTER" GIT_AUTHOR_EMAIL="41898282+github-actions[bot]@users.noreply.github.com" GIT_COMMITTER_NAME="$POSTER" GIT_COMMITTER_EMAIL="41898282+github-actions[bot]@users.noreply.github.com" \
          git -C "$clone" commit-tree "$tree" -m "ci: example screenshots of pull request $PR_NUMBER ($LANE), run $GITHUB_RUN_ID attempt $ATTEMPT" 2> "$ERRFILE") || sha=""
      fi
      if [[ ! "$sha" =~ ^[0-9a-f]{40}$ ]]; then
        REASON="the commit for the image repository could not be made: $(oneline)"
        return 1
      fi
      rc=0
      git_net -C "$clone" push -q origin "$sha:refs/heads/$IMAGE_BRANCH" > /dev/null 2> "$ERRFILE" || rc=$?
      if [[ "$rc" -eq 124 ]]; then
        REASON="the push to the image repository timed out after $GIT_TIMEOUT seconds"
        return 1
      elif [[ "$rc" -ne 0 ]]; then
        REASON="the push to the image repository failed: $(oneline)"
        if grep -q -i -e 'non-fast-forward' -e 'fetch first' -e 'failed to update ref' -e 'cannot lock ref' "$ERRFILE"; then
          continue
        fi
        return 1
      fi
    fi
    IMAGE_SHA=$sha
    return 0
  done
  return 1
}
publish_images() {
  local example file size rows="" staged=0 url
  if [[ -z "$SHOT_DIR" || ! -d "$SHOT_DIR" ]]; then
    note "No directory of screenshots was given (SCREENSHOT_DIR): no image is published; the comment lists the artifact files."
    return 0
  fi
  if [[ -z "$TOKEN" ]]; then
    note "No token for the image repository (a pull request from a fork or Dependabot is expected to run without the secret): no image is published; the comment lists the artifact files."
    return 0
  fi
  mkdir -p "$STAGE"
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
    cp "$file" "$STAGE/$example.png"
    staged=$((staged + 1))
  done <<< "$EXAMPLES"
  if [[ "$staged" -eq 0 ]]; then
    note "No screenshot is small and complete enough to publish: the comment lists the artifact files."
    return 0
  fi
  if ! push_images; then
    problem "The screenshots were not published to the image repository (${REASON:-no reason}); the comment lists the artifact files only."
    return 0
  fi
  while IFS= read -r example; do
    [[ -n "$example" && -f "$STAGE/$example.png" ]] || continue
    url="$IMAGE_RAW_BASE/$IMAGE_SHA/$FOLDER/$example.png"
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
