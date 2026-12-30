#!/bin/sh
# Offline test of scripts/ci-publish-screenshots.sh (docs/instructions/ci-cd.md, rule 25). Needs bash only: a fake `gh` on PATH answers the
# artifact list and the comment list from files and records every call. Run: sh scripts/test-ci-publish-screenshots.sh
# Another script can be tested with CI_PUBLISH_SCRIPT=<path>, another bash with BASH_BIN=<path>.
# [CN] 离线测试 scripts/ci-publish-screenshots.sh（docs/instructions/ci-cd.md，规则 25）。只需要 bash：PATH 上的假 `gh` 从文件中回答
#      artifact 列表与评论列表，并记录每次调用。运行：sh scripts/test-ci-publish-screenshots.sh
#      用 CI_PUBLISH_SCRIPT=<路径> 可测试另一个脚本，用 BASH_BIN=<路径> 可换 bash。
cd "$(dirname "$0")/.." || exit 1
script=${CI_PUBLISH_SCRIPT:-$(pwd)/scripts/ci-publish-screenshots.sh}
bash_bin=${BASH_BIN:-bash}
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }
# check <name> <command...>: passes when the command succeeds.
check() { name=$1; shift; if "$@"; then ok; else bad "$name"; fi; }

# [EN] The fake gh. `api <endpoint> [-X METHOD] [-f body=TEXT] [--paginate] [--jq FILTER]` (the filter is ignored):
#      - .../actions/runs/<run>/artifacts: the lines of $GH_STATE/artifact-list ("<id><TAB><name>"), already filtered as the real --jq would;
#      - GET .../issues/<n>/comments: the ids of the comments of that pull request whose body starts with the marker;
#      - POST (a call with -f and no -X, as in gh) adds a comment, PATCH replaces one.
#      GH_FAIL_ARTIFACTS, GH_FAIL_LIST and GH_FAIL_WRITE make that kind of call fail with HTTP 403 (a read-only token). Every call is logged.
# [CN] 假 gh。`api <endpoint> [-X METHOD] [-f body=TEXT] [--paginate] [--jq FILTER]`（过滤器被忽略）：
#      - .../actions/runs/<run>/artifacts：$GH_STATE/artifact-list 的各行（"<id><TAB><name>"），已按真实 --jq 的方式过滤；
#      - GET .../issues/<n>/comments：该 PR 中正文以标记开头的评论 id；
#      - POST（带 -f 而没有 -X，与 gh 相同）新增评论，PATCH 替换评论。
#      GH_FAIL_ARTIFACTS、GH_FAIL_LIST、GH_FAIL_WRITE 使对应的调用以 HTTP 403 失败（只读令牌）。每次调用都会记录。
mkdir -p "$tmp/bin"
cat > "$tmp/bin/gh" <<'FAKE'
#!/bin/sh
method=GET
endpoint=
body=
shift
while [ $# -gt 0 ]; do
  case "$1" in
    -X) method=$2; shift ;;
    -f) body=${2#body=}; [ "$method" = GET ] && method=POST; shift ;;
    --jq) shift ;;
    --paginate) ;;
    *) endpoint=$1 ;;
  esac
  shift
done
mkdir -p "$GH_STATE/comments"
echo "$method $endpoint" >> "$GH_STATE/log"
issue=$(echo "$endpoint" | sed -n 's|.*/issues/\([0-9]*\)/comments$|\1|p')
marker='<!-- cyl-example-screenshots -->'
deny() { echo "gh: HTTP 403 Resource not accessible by integration" >&2; exit 1; }
case "$endpoint" in
  */actions/runs/*/artifacts)
    [ -z "$GH_FAIL_ARTIFACTS" ] || deny
    cat "$GH_STATE/artifact-list" 2> /dev/null; exit 0 ;;
esac
case "$method" in
  GET)
    [ -z "$GH_FAIL_LIST" ] || deny
    for f in "$GH_STATE"/comments/*; do
      [ -f "$f" ] || continue
      if [ "$(head -n 1 "$f")" = "$marker" ] && [ "$(cat "$GH_STATE/pr-of-$(basename "$f")")" = "$issue" ]; then basename "$f"; fi
    done ;;
  POST)
    [ -z "$GH_FAIL_WRITE" ] || deny
    id=$(($(find "$GH_STATE/comments" -type f | wc -l) + 1))
    printf '%s' "$body" > "$GH_STATE/comments/$id"
    echo "$issue" > "$GH_STATE/pr-of-$id"
    echo "{}" ;;
  PATCH)
    [ -z "$GH_FAIL_WRITE" ] || deny
    printf '%s' "$body" > "$GH_STATE/comments/${endpoint##*/}"
    echo "{}" ;;
esac
FAKE
chmod +x "$tmp/bin/gh"

# set_artifacts <state> <lines...>: the artifact list of a state ("<id> <name>" per argument)
set_artifacts() { st=$1; shift; mkdir -p "$tmp/$st"; : > "$tmp/$st/artifact-list"; for a in "$@"; do printf '%s\t%s\n' "${a%% *}" "${a#* }" >> "$tmp/$st/artifact-list"; done; }
# run <state> <pr number or empty> <run id> [VAR=value...]: runs the script; output in $tmp/out and $tmp/err, exit code in $rc.
run() {
  st=$1; pr=$2; rid=$3; shift 3
  env "$@" GH_STATE="$tmp/$st" PATH="$tmp/bin:$PATH" GH_TOKEN=fake GITHUB_REPOSITORY=octo/repo GITHUB_RUN_ID="$rid" \
    GITHUB_SERVER_URL=https://github.com GITHUB_STEP_SUMMARY="$tmp/$st/summary" PR_NUMBER="$pr" SCREENSHOT_RETENTION_DAYS=14 \
    HEAD_SHA=0123456789abcdef0123456789abcdef01234567 "$bash_bin" "$script" > "$tmp/out" 2> "$tmp/err"
  rc=$?
}
log_count() { n=$(grep -c "^$2 " "$tmp/$1/log" 2> /dev/null); echo "${n:-0}"; }
comment_files() { find "$tmp/$1/comments" -type f 2> /dev/null | wc -l | tr -d ' '; }
comment() { cat "$tmp/$1/comments/$2"; }
has() { grep -q -F -- "$3" "$tmp/$1/comments/$2"; }
no() { ! has "$@"; }

R=https://github.com/octo/repo/actions/runs

# (a) first run: ONE comment with a link per artifact file and the link to the run
set_artifacts s "11 example-screenshot-Example-A" "12 example-screenshot-Example-B"
run s 7 1001
check "(a) exits 0" [ "$rc" -eq 0 ]
check "(a) one comment created" [ "$(log_count s POST)" = 1 ]
check "(a) one comment file" [ "$(comment_files s)" = 1 ]
check "(a) starts with the marker" [ "$(head -n 1 "$tmp/s/comments/1")" = "<!-- cyl-example-screenshots -->" ]
check "(a) link of the first artifact file" has s 1 "[example-screenshot-Example-A]($R/1001/artifacts/11)"
check "(a) link of the second artifact file" has s 1 "[example-screenshot-Example-B]($R/1001/artifacts/12)"
check "(a) link to the run" has s 1 "[run 1001]($R/1001)"
check "(a) says the files are downloaded from the run page" has s 1 "downloads a zip file"
check "(a) states the retention" has s 1 "expire 14 days"
check "(a) the job summary has the links" grep -q -F "artifacts/11" "$tmp/s/summary"
check "(a) nothing but links and text, no git output" no s 1 "nothing to commit"

# (b) rerun, same artifact files: the same comment is updated (PATCH), no second POST
run s 7 1001
check "(b) exits 0" [ "$rc" -eq 0 ]
check "(b) still one POST" [ "$(log_count s POST)" = 1 ]
check "(b) one PATCH" [ "$(log_count s PATCH)" = 1 ]
check "(b) still one comment file" [ "$(comment_files s)" = 1 ]
check "(b) same links" has s 1 "artifacts/11"

# (c) new run with a changed set: B gone, C added, new ids; the same comment is updated
set_artifacts s "21 example-screenshot-Example-A" "23 example-screenshot-android-demo"
run s 7 1002
check "(c) exits 0" [ "$rc" -eq 0 ]
check "(c) two PATCH calls in all" [ "$(log_count s PATCH)" = 2 ]
check "(c) still one POST and one comment" [ "$(log_count s POST)" = 1 ] && [ "$(comment_files s)" = 1 ]
check "(c) the new link" has s 1 "[example-screenshot-android-demo]($R/1002/artifacts/23)"
check "(c) the old link is gone" no s 1 "artifacts/12"
check "(c) the new run" has s 1 "[run 1002]($R/1002)"

# (d) no artifact file at all (every capture failed): no comment is created and none is changed; a note in the summary
posts=$(log_count s POST)
patches=$(log_count s PATCH)
set_artifacts s
run s 7 1003
check "(d) exits 0" [ "$rc" -eq 0 ]
check "(d) no POST" [ "$(log_count s POST)" = "$posts" ]
check "(d) no PATCH" [ "$(log_count s PATCH)" = "$patches" ]
check "(d) the earlier comment is unchanged" has s 1 "[run 1002]"
check "(d) the summary says so" grep -q "No example screenshot was produced" "$tmp/s/summary"
# the artifact list itself fails: same
run s 7 1004 GH_FAIL_ARTIFACTS=1
check "(d) a failing artifact list exits 0" [ "$rc" -eq 0 ]
check "(d) a failing artifact list writes no comment" [ "$(log_count s POST)" = "$posts" ] && [ "$(log_count s PATCH)" = "$patches" ]

# (e) a read-only token (a fork): the write fails with 403; a warning, the summary has the links, exit 0
set_artifacts ro "31 example-screenshot-Example-A"
run ro 9 2001 GH_FAIL_WRITE=1
check "(e) exits 0" [ "$rc" -eq 0 ]
check "(e) a warning" grep -q "warning: could not comment" "$tmp/err"
check "(e) no comment exists" [ "$(comment_files ro)" = 0 ]
check "(e) the summary has the link" grep -q -F "$R/2001/artifacts/31" "$tmp/ro/summary"

# (f) a second pull request gets its own comment; the first keeps its own
set_artifacts s "41 example-screenshot-Example-A"
run s 8 1005
check "(f) a second comment" [ "$(comment_files s)" = 2 ]
check "(f) two POST in all" [ "$(log_count s POST)" = 2 ]
check "(f) the first comment is unchanged" has s 1 "[run 1002]"
run s 8 1006
check "(f) its rerun updates it" [ "$(comment_files s)" = 2 ] && [ "$(log_count s POST)" = 2 ]

# (g) unsafe artifact names and ids are skipped; the safe one is linked; the other lane's name is kept
set_artifacts u "51 example-screenshot-ok" "52 example-screenshot-a b" "53 example-screenshot-<img>" "x54 example-screenshot-id" "55 other-name" "56 example-screenshot-android-x.y_z"
run u 3 3001
check "(g) exits 0" [ "$rc" -eq 0 ]
check "(g) the safe name is linked" has u 1 "artifacts/51"
check "(g) the Android lane name is linked" has u 1 "artifacts/56"
check "(g) a name with a space is skipped" no u 1 "a b"
check "(g) a name with markup is skipped" no u 1 "<img>"
check "(g) a non-numeric id is skipped" no u 1 "x54"
check "(g) another prefix is skipped" no u 1 "other-name"

# (h) a failing comment listing never leads to a second comment
set_artifacts s "61 example-screenshot-Example-A"
posts=$(log_count s POST)
patches=$(log_count s PATCH)
run s 7 1007 GH_FAIL_LIST=1
check "(h) exits 0" [ "$rc" -eq 0 ]
check "(h) no POST" [ "$(log_count s POST)" = "$posts" ]
check "(h) no PATCH" [ "$(log_count s PATCH)" = "$patches" ]
check "(h) a warning" grep -q "could not list the comments" "$tmp/err"

# (i) without a pull request (a push or a manual run): the summary only
set_artifacts n "71 example-screenshot-Example-A"
run n "" 4001
check "(i) exits 0" [ "$rc" -eq 0 ]
check "(i) no comment call" [ "$(log_count n POST)" = 0 ] && [ "$(log_count n PATCH)" = 0 ]
check "(i) the summary has the link" grep -q -F "artifacts/71" "$tmp/n/summary"

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
