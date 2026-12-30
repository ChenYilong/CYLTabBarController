#!/bin/sh
# Offline tests of the example screenshot scripts (docs/instructions/ci-cd.md, "Example screenshots as one pull request comment"):
# scripts/ci-publish-screenshots.sh against a fake `gh` that serves RAW API JSON in pages and applies the script's own `--jq` expression
# with the real jq; scripts/ci-example-screenshot.sh against a fake `xcrun`; and a check that every script ios.yml runs directly is executable.
# Needs bash, jq and python3 (all on the GitHub runners); without jq it says so and exits 2: it never passes without it.
# Run: sh scripts/test-ci-publish-screenshots.sh
# Another script can be tested with CI_PUBLISH_SCRIPT=<path>, another bash with BASH_BIN=<path>.
# [CN] 示例截图脚本的离线测试（docs/instructions/ci-cd.md，“Example screenshots as one pull request comment”）：
# 用一个返回原始分页 API JSON、并用真实 jq 执行脚本自己的 `--jq` 表达式的假 `gh` 测试 scripts/ci-publish-screenshots.sh；
# 用假 `xcrun` 测试 scripts/ci-example-screenshot.sh；并检查 ios.yml 直接运行的每个脚本都有可执行权限。
# 需要 bash、jq 和 python3（GitHub runner 上都有）；没有 jq 时会说明并以 2 退出：绝不会在没有 jq 时通过。
# 运行：sh scripts/test-ci-publish-screenshots.sh
# 用 CI_PUBLISH_SCRIPT=<路径> 可测试另一个脚本，用 BASH_BIN=<路径> 可换 bash。
if ! command -v jq > /dev/null 2>&1; then
  echo "error: jq is needed by this test (it applies the script's --jq expressions); install it and run again" >&2
  exit 2
fi
cd "$(dirname "$0")/.." || exit 1
real=$(pwd)
script=${CI_PUBLISH_SCRIPT:-$real/scripts/ci-publish-screenshots.sh}
bash_bin=${BASH_BIN:-bash}
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { _msg=$1; fail=$((fail + 1)); echo "FAIL: $_msg"; }
# check <name> <command...>: passes when the command succeeds. Every condition is ONE command: use eq, ge, has, no (never `[ a ] && [ b ]`).
check() { _name=$1; shift; if "$@"; then ok; else bad "$_name"; fi; }
eq() { _l=$1; _r=$2; [ "$_l" = "$_r" ]; }
le() { _l=$1; _r=$2; [ "$_l" -le "$_r" ]; }

# [EN] The fake gh. `api <endpoint> [-X METHOD] [-f body=TEXT] [--paginate] [--jq EXPR]`.
#      - GET .../actions/runs/<run>/artifacts: the pages $GH_STATE/artifacts-<run>-<page>.json (404 for a run without a file, so a script that
#        asks for another run, or for the repository's artifacts, gets nothing);
#      - GET .../issues/<n>/comments: the comments of that issue from $GH_STATE/comments.json, two per page;
#      - GET .../pulls/<n>: {"head":{"sha":$GH_PR_HEAD}};
#      - POST (-f without -X, as in gh) adds a comment of github-actions[bot], PATCH replaces a body (404 for an unknown id), a body over 65536
#        characters is HTTP 422.
#      With --paginate every page goes through the expression, without it only the first page does (as gh does). The expression is applied
#      by the real jq (raw output, as gh prints strings). GH_FAIL="<kind>:<status>[:<text>];..." with the kinds artifacts, comments, pulls,
#      post, patch makes that call fail with `gh: <text> (HTTP <status>)` on stderr. Every call is logged.
# [CN] 假 gh。返回原始分页 JSON；用真实 jq 执行 --jq 表达式（有 --paginate 时每一页都执行，没有时只执行第一页，与 gh 相同）；
#      GH_FAIL 让某类调用以 HTTP 错误失败；运行 id 不在文件中时返回 404；正文超过 65536 个字符返回 422。每次调用都会记录。
mkdir -p "$tmp/bin"
cat > "$tmp/bin/gh" <<'FAKE'
#!/bin/sh
method=GET
endpoint=
body=
expr=
paginate=0
shift
while [ $# -gt 0 ]; do
  arg=$1
  next=$2
  case "$arg" in
    -X) method=$next; shift ;;
    -f) body=${next#body=}; if [ "$method" = GET ]; then method=POST; fi; shift ;;
    --jq) expr=$next; shift ;;
    --paginate) paginate=1 ;;
    *) endpoint=$arg ;;
  esac
  shift
done
echo "$method $endpoint paginate=$paginate" >> "$GH_STATE/log"
fail() { _code=$1; _what=$2; echo "gh: ${_what:-error} (HTTP $_code)" >&2; exit 1; }
injected() {
  _kind=$1
  old_ifs=$IFS
  IFS=';'
  for f in $GH_FAIL; do
    case "$f" in
      "$_kind":*) status=$(echo "$f" | cut -d: -f2); text=$(echo "$f" | cut -d: -f3-); IFS=$old_ifs; fail "$status" "${text:-Server Error}" ;;
    esac
  done
  IFS=$old_ifs
}
emit() { _json=$1; if [ -n "$expr" ]; then printf '%s' "$_json" | jq -r "$expr"; else printf '%s\n' "$_json"; fi; }
case "$endpoint" in
  */actions/runs/*/artifacts)
    injected artifacts
    run=$(echo "$endpoint" | sed -n 's|.*/actions/runs/\([0-9]*\)/artifacts$|\1|p')
    [ -f "$GH_STATE/artifacts-$run-1.json" ] || fail 404 "Not Found"
    page=1
    while [ -f "$GH_STATE/artifacts-$run-$page.json" ]; do
      emit "$(cat "$GH_STATE/artifacts-$run-$page.json")"
      [ "$paginate" = 1 ] || break
      page=$((page + 1))
    done ;;
  */pulls/*)
    injected pulls
    emit "{\"head\":{\"sha\":\"$GH_PR_HEAD\"}}" ;;
  */issues/comments/*)
    injected patch
    id=${endpoint##*/}
    jq -e --argjson id "$id" 'any(.[]; .id == $id)' "$GH_STATE/comments.json" > /dev/null || fail 404 "Not Found"
    [ "${#body}" -le 65536 ] || fail 422 "Validation Failed"
    jq --argjson id "$id" --arg body "$body" 'map(if .id == $id then .body = $body else . end)' "$GH_STATE/comments.json" > "$GH_STATE/c.tmp"
    mv "$GH_STATE/c.tmp" "$GH_STATE/comments.json"
    echo "{}" ;;
  */issues/*/comments)
    issue=$(echo "$endpoint" | sed -n 's|.*/issues/\([0-9]*\)/comments$|\1|p')
    if [ "$method" = POST ]; then
      injected post
      [ "${#body}" -le 65536 ] || fail 422 "Validation Failed"
      next=$(jq '([.[].id] | max // 999) + 1' "$GH_STATE/comments.json")
      jq --argjson id "$next" --argjson issue "$issue" --arg body "$body" '. + [{id: $id, issue: $issue, user: {login: "github-actions[bot]"}, body: $body}]' \
        "$GH_STATE/comments.json" > "$GH_STATE/c.tmp"
      mv "$GH_STATE/c.tmp" "$GH_STATE/comments.json"
      echo "{}"
    else
      injected comments
      total=$(jq --argjson issue "$issue" '[.[] | select(.issue == $issue)] | length' "$GH_STATE/comments.json")
      pages=$(((total + 1) / 2))
      [ "$pages" -ge 1 ] || pages=1
      page=0
      while [ "$page" -lt "$pages" ]; do
        emit "$(jq --argjson issue "$issue" --argjson from $((page * 2)) '[.[] | select(.issue == $issue)] | .[$from:$from + 2]' "$GH_STATE/comments.json")"
        [ "$paginate" = 1 ] || break
        page=$((page + 1))
      done
    fi ;;
  *) fail 404 "Not Found" ;;
esac
FAKE
chmod +x "$tmp/bin/gh"

# [EN] Builders. art <id> <name> <expired> <size> <expires>: one artifact object; page <state> <run> <number> <objects...>: one page of a run.
# [CN] 构造器。art：一个 artifact 对象；page：某次运行的一页。
art() { _id=$1; _nm=$2; _ex=$3; _sz=$4; _at=$5; printf '{"id":%s,"name":"%s","expired":%s,"size_in_bytes":%s,"expires_at":"%s"}' "$_id" "$_nm" "$_ex" "$_sz" "$_at"; }
page() {
  _st=$1; _run=$2; _no=$3; shift 3
  mkdir -p "$tmp/$_st"
  _joined=$(printf '%s,' "$@")
  printf '{"total_count":%s,"artifacts":[%s]}' "$#" "${_joined%,}" > "$tmp/$_st/artifacts-$_run-$_no.json"
}
reset() { _st=$1; rm -rf "${tmp:?}/$_st"; mkdir -p "$tmp/$_st"; echo '[]' > "$tmp/$_st/comments.json"; }
# comment <state> <id> <issue> <login> <body>: a comment that exists before the script runs.
comment() {
  _st=$1; _id=$2; _is=$3; _lg=$4; _bd=$5
  jq --argjson id "$_id" --argjson issue "$_is" --arg login "$_lg" --arg body "$_bd" '. + [{id: $id, issue: $issue, user: {login: $login}, body: $body}]' \
    "$tmp/$_st/comments.json" > "$tmp/$_st/c.tmp"
  mv "$tmp/$_st/c.tmp" "$tmp/$_st/comments.json"
}
# run <state> <lane> <pr or empty> <run id> [VAR=value...]: runs the script (the retention is 14 and the head is the current one unless a VAR says otherwise); stdout in $tmp/out, stderr in $tmp/err, exit code in $rc.
run() {
  _st=$1; _lane=$2; _pr=$3; _rid=$4; shift 4
  env GH_PR_HEAD=0123456789abcdef0123456789abcdef01234567 SCREENSHOT_RETENTION_DAYS=14 "$@" GH_STATE="$tmp/$_st" PATH="$tmp/bin:$PATH" GH_TOKEN=fake GITHUB_REPOSITORY=octo/repo GITHUB_RUN_ID="$_rid" \
    GITHUB_SERVER_URL=https://github.com GITHUB_STEP_SUMMARY="$tmp/$_st/summary" PR_NUMBER="$_pr" SCREENSHOT_LANE="$_lane" \
    HEAD_SHA=0123456789abcdef0123456789abcdef01234567 \
    "$bash_bin" "$script" > "$tmp/out" 2> "$tmp/err"
  rc=$?
}
logn() { _st=$1; _pat=$2; _n=$(grep -c "$_pat" "$tmp/$_st/log" 2> /dev/null); echo "${_n:-0}"; }
posts() { _st=$1; logn "$_st" '^POST '; }
patches() { _st=$1; logn "$_st" '^PATCH '; }
ncomments() { _st=$1; _is=$2; jq --argjson issue "$_is" '[.[] | select(.issue == $issue)] | length' "$tmp/$_st/comments.json"; }
body() { _st=$1; _id=$2; jq -r --argjson id "$_id" '.[] | select(.id == $id) | .body' "$tmp/$_st/comments.json"; }
has() { _st=$1; _id=$2; _tx=$3; body "$_st" "$_id" | grep -q -F -- "$_tx"; }
no() { _st=$1; _id=$2; _tx=$3; ! has "$_st" "$_id" "$_tx"; }
infile() { _fl=$1; _tx=$2; grep -q -F -- "$_tx" "$_fl"; }
notinfile() { _fl=$1; _tx=$2; ! infile "$_fl" "$_tx"; }
R=https://github.com/octo/repo/actions/runs

# (a) the first run of the iOS lane: ONE comment; paginated list; expired, other lane, other prefix skipped; of two files with one name the newest
reset s
page s 1001 1 "$(art 11 example-screenshot-ios-Example-A false 2048 2027-01-13T10:00:00Z)" "$(art 12 example-screenshot-ios-Example-B false 4096 2027-01-13T10:00:00Z)" \
  "$(art 13 example-screenshot-ios-Old true 100 2026-12-01T10:00:00Z)" "$(art 14 example-screenshot-android-x false 100 2027-01-13T10:00:00Z)" \
  "$(art 15 coverage-report false 100 2027-01-13T10:00:00Z)" "$(art 16 example-screenshot-ios-Example-A false 3072 2027-01-14T10:00:00Z)"
page s 1001 2 "$(art 17 example-screenshot-ios-Example-C false 1024 2027-01-14T10:00:00Z)"
run s ios 7 1001
check "(a) exits 0" eq "$rc" 0
check "(a) one comment created" eq "$(posts s)" 1
check "(a) one comment exists" eq "$(ncomments s 7)" 1
check "(a) marker of the lane" eq "$(body s 1000 | head -n 1)" "<!-- cyl-example-screenshots:ios -->"
check "(a) heading names the lane" has s 1000 "### Example screenshots (ios)"
check "(a) the newest of two files of one name" has s 1000 "[example-screenshot-ios-Example-A]($R/1001/artifacts/16) (3 KB, expires 2027-01-14)"
check "(a) the older one is not listed" no s 1000 "artifacts/11)"
check "(a) a file of the first page" has s 1000 "[example-screenshot-ios-Example-B]($R/1001/artifacts/12) (4 KB, expires 2027-01-13)"
check "(a) a file of the second page" has s 1000 "[example-screenshot-ios-Example-C]($R/1001/artifacts/17)"
check "(a) the expired file is not listed" no s 1000 "artifacts/13)"
check "(a) a file of another lane is not listed" no s 1000 "artifacts/14)"
check "(a) a file with another prefix is not listed" no s 1000 "artifacts/15)"
check "(a) link to the run" has s 1000 "[run 1001]($R/1001)"
check "(a) states the retention" has s 1000 "kept 14 days"
check "(a) states what takes hours" has s 1000 "can take hours"
check "(a) no claim about a zip file or a sign-in" no s 1000 "zip"
check "(a) the artifact list was read with --paginate" infile "$tmp/s/log" "GET repos/octo/repo/actions/runs/1001/artifacts paginate=1"
check "(a) the summary has the links" infile "$tmp/s/summary" "artifacts/16"

# (b) rerun, same files: the same comment is updated (PATCH), no second POST
run s ios 7 1001
check "(b) exits 0" eq "$rc" 0
check "(b) still one POST" eq "$(posts s)" 1
check "(b) one PATCH" eq "$(patches s)" 1
check "(b) still one comment" eq "$(ncomments s 7)" 1

# (c) a new run, a changed set: B gone, a new one; the same comment
page s 1002 1 "$(art 21 example-screenshot-ios-Example-A false 2048 2027-01-20T10:00:00Z)" "$(art 23 example-screenshot-ios-New false 2048 2027-01-20T10:00:00Z)"
run s ios 7 1002
check "(c) exits 0" eq "$rc" 0
check "(c) two PATCH calls in all" eq "$(patches s)" 2
check "(c) still one POST and one comment" eq "$(posts s)$(ncomments s 7)" 11
check "(c) the new file" has s 1000 "[example-screenshot-ios-New]($R/1002/artifacts/23)"
check "(c) the old files are gone" no s 1000 "Example-B"
check "(c) the new run" has s 1000 "[run 1002]($R/1002)"

# (d) the marker comment is on page 2 of the comment list (two human comments before it)
reset d
page d 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
comment d 1 5 alice "first"
comment d 2 5 bob "second"
comment d 3 5 "github-actions[bot]" "<!-- cyl-example-screenshots:ios -->
old"
run d ios 5 1001
check "(d) exits 0" eq "$rc" 0
check "(d) the comment of page 2 is updated" has d 3 "artifacts/31"
check "(d) no second comment" eq "$(posts d)$(ncomments d 5)" 03
check "(d) the comment list was read with --paginate" infile "$tmp/d/log" "GET repos/octo/repo/issues/5/comments paginate=1"

# (e) two comments of the Actions token with the marker: the first is updated, the second reported
reset e
page e 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
comment e 3 5 "github-actions[bot]" "<!-- cyl-example-screenshots:ios -->
one"
comment e 4 5 "github-actions[bot]" "<!-- cyl-example-screenshots:ios -->
two"
run e ios 5 1001
check "(e) the first is updated" has e 3 "artifacts/31"
check "(e) the second is not touched" eq "$(body e 4 | tail -n 1)" two
check "(e) the second is reported" infile "$tmp/err" "more than one"

# (f) a person's comment that starts with the marker is never touched; the job writes its own
reset f
page f 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
comment f 1 5 alice "<!-- cyl-example-screenshots:ios -->
mine"
run f ios 5 1001
check "(f) the person's comment is unchanged" eq "$(body f 1 | tail -n 1)" mine
check "(f) the job made its own comment" eq "$(posts f)" 1
check "(f) no PATCH" eq "$(patches f)" 0

# (g) two lanes in one pull request: two comments, each updated in place, neither touches the other
reset g
page g 3001 1 "$(art 41 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)" "$(art 42 example-screenshot-android-demo false 1024 2027-01-13T10:00:00Z)"
page g 3002 1 "$(art 51 example-screenshot-android-demo false 2048 2027-01-13T10:00:00Z)"
run g ios 3 3001
run g android 3 3002
check "(g) two comments" eq "$(ncomments g 3)" 2
check "(g) the iOS comment has its file only" has g 1000 "artifacts/41"
check "(g) the iOS comment has no Android file" no g 1000 "artifacts/42"
check "(g) the Android comment has its file" has g 1001 "[example-screenshot-android-demo]($R/3002/artifacts/51)"
check "(g) the Android heading" has g 1001 "### Example screenshots (android)"
run g ios 3 3001
run g android 3 3002
check "(g) two POST in all" eq "$(posts g)" 2
check "(g) two PATCH in all" eq "$(patches g)" 2
check "(g) still two comments" eq "$(ncomments g 3)" 2
check "(g) the Android comment is still the Android one" has g 1001 "(android)"
check "(g) the iOS comment is still the iOS one" has g 1000 "(ios)"

# (h) no artifact file: no comment is created; an existing comment of the lane says so; the summary says so
reset h
page h 1001 1
run h ios 4 1001
check "(h) exits 0" eq "$rc" 0
check "(h) no comment is created" eq "$(posts h)" 0
check "(h) the summary says so" infile "$tmp/h/summary" "No example screenshot was produced"
comment h 9 4 "github-actions[bot]" "<!-- cyl-example-screenshots:ios -->
old links"
run h ios 4 1001
check "(h) an existing comment is updated" has h 9 "produced no example screenshot"
check "(h) it warns that earlier links may have expired" has h 9 "may have expired"
check "(h) the old links are gone" no h 9 "old links"

# (i) the artifact list fails with 403: the reason in the warning and the summary, a distinct line, an annotation, no comment, exit 0
reset i
page i 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
run i ios 4 1001 "GH_FAIL=artifacts:403:Resource not accessible by integration"
check "(i) exits 0" eq "$rc" 0
check "(i) the reason in the warning" infile "$tmp/err" "Resource not accessible by integration (HTTP 403)"
check "(i) the reason in the summary" infile "$tmp/i/summary" "Could not list the artifact files of the run: gh: Resource not accessible by integration (HTTP 403)"
check "(i) not the false claim of no screenshot" notinfile "$tmp/i/summary" "No example screenshot was produced"
check "(i) an annotation" infile "$tmp/out" "::warning title=Example screenshots (ios)::Could not list the artifact files"
check "(i) no comment" eq "$(posts i)" 0
# a run id without a file (the script asked for another run, or for all artifacts): 404, same handling
run i ios 4 9999
check "(i) a 404 is a listing failure, not an empty run" infile "$tmp/i/summary" "HTTP 404"

# (j) the comment list fails (500, 404): a warning, nothing is written, never a second comment
reset j
page j 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
comment j 9 4 "github-actions[bot]" "<!-- cyl-example-screenshots:ios -->
old"
run j ios 4 1001 "GH_FAIL=comments:500"
check "(j) 500: exits 0" eq "$rc" 0
check "(j) 500: no POST" eq "$(posts j)" 0
check "(j) 500: no PATCH" eq "$(patches j)" 0
check "(j) 500: the reason is kept" infile "$tmp/j/summary" "HTTP 500"
run j ios 4 1001 "GH_FAIL=comments:404:Not Found"
check "(j) 404: no POST" eq "$(posts j)" 0
check "(j) 404: no PATCH" eq "$(patches j)" 0
check "(j) 404: the reason is kept" infile "$tmp/err" "HTTP 404"

# (k) a read-only token (a fork): the write fails with 403; a warning, the links are in the summary, exit 0
reset k
page k 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
run k ios 9 1001 "GH_FAIL=post:403:Resource not accessible by integration"
check "(k) exits 0" eq "$rc" 0
check "(k) a warning with the reason" infile "$tmp/err" "Could not write the comment"
check "(k) no comment exists" eq "$(ncomments k 9)" 0
check "(k) the summary has the link" infile "$tmp/k/summary" "artifacts/31"
check "(k) the summary has the reason" infile "$tmp/k/summary" "HTTP 403"
comment k 9 9 "github-actions[bot]" "<!-- cyl-example-screenshots:ios -->
old"
run k ios 9 1001 "GH_FAIL=patch:404"
check "(k) a failing update is a warning too" infile "$tmp/err" "Could not update the comment"
check "(k) a failing update exits 0" eq "$rc" 0

# (l) the length cap: 1500 files do not fit in 65536 characters; the comment is written (the fake refuses a longer body) with a note
reset l
objs=""
n=0
while [ "$n" -lt 1500 ]; do
  n=$((n + 1))
  objs="$objs$(art $((100000 + n)) "example-screenshot-ios-Example-With-A-Rather-Long-Demo-Name-$n" false 2048 2027-01-13T10:00:00Z)
"
done
printf '{"total_count":1500,"artifacts":[%s]}' "$(printf '%s' "$objs" | paste -sd, -)" > "$tmp/l/artifacts-1001-1.json"
run l ios 4 1001
check "(l) exits 0" eq "$rc" 0
check "(l) the comment was written" eq "$(posts l)" 1
check "(l) it is within the limit" le "$(body l 1000 | wc -c | tr -d ' ')" 65536
check "(l) it says how many are left out" has l 1000 "more file(s) are not listed"
check "(l) it lists some" has l 1000 "Long-Demo-Name-1]"

# (m) the pull request head moved on: this run does not write; a head that cannot be read: no write either
reset m
page m 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
run m ios 4 1001 SCREENSHOT_RETENTION_DAYS=14 GH_PR_HEAD=ffffffffffffffffffffffffffffffffffffffff
check "(m) exits 0" eq "$rc" 0
check "(m) nothing is written" eq "$(posts m)" 0
check "(m) the summary says why" infile "$tmp/m/summary" "this run does not write the comment"
run m ios 4 1001 "GH_FAIL=pulls:500"
check "(m) an unreadable head: nothing is written" eq "$(posts m)" 0

# (n) a second pull request gets its own comment; a run without a pull request writes the summary only
run m ios 6 1001
check "(n) the second pull request has its own comment" eq "$(ncomments m 6)" 1
reset n
page n 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
run n ios "" 1001
check "(n) a run without a pull request: exits 0" eq "$rc" 0
check "(n) no comment call" eq "$(posts n)$(patches n)" 00
check "(n) the summary has the link" infile "$tmp/n/summary" "artifacts/31"

# (o) unsafe names are skipped
reset o
page o 1001 1 "$(art 61 "example-screenshot-ios-ok" false 1024 2027-01-13T10:00:00Z)" "$(art 62 "example-screenshot-ios-a b" false 1024 2027-01-13T10:00:00Z)" \
  "$(art 63 "example-screenshot-ios-<img>" false 1024 2027-01-13T10:00:00Z)" "$(art 64 "example-screenshot-ios-x](http://evil)" false 1024 2027-01-13T10:00:00Z)"
run o ios 3 1001
check "(o) the safe name is listed" has o 1000 "artifacts/61"
check "(o) a name with a space is skipped" no o 1000 "artifacts/62"
check "(o) a name with markup is skipped" no o 1000 "artifacts/63"
check "(o) a name that closes a link is skipped" no o 1000 "artifacts/64"

# (p) configuration errors: no retention, a bad lane
run o ios 3 1001 SCREENSHOT_RETENTION_DAYS=
check "(p) no retention-days: exit 2" eq "$rc" 2
run o "IOS x" 3 1001
check "(p) a bad lane: exit 2" eq "$rc" 2

# (q) every script that ios.yml runs directly is executable (the mode in the git index, and for a fixture the file mode)
# direct_scripts <workflow>: the scripts of its `run: scripts/...` lines. check_exec <workflow> <root>: lists the `run: scripts/...` lines whose script is not executable under <root>.
direct_scripts() { _yml=$1; sed -n 's/^[[:space:]]*run:[[:space:]]*\(scripts\/[^[:space:]]*\).*/\1/p' "$_yml"; }
check_exec() {
  _yml=$1; _root=$2
  direct_scripts "$_yml" | while read -r _f; do
    if [ ! -x "$_root/$_f" ]; then echo "not executable: $_f"; fi
  done | grep -q . && return 1
  return 0
}
check_index() {
  direct_scripts "$real/.github/workflows/ios.yml" | while read -r _f; do
    _mode=$(git -C "$real" ls-files -s "$_f" 2> /dev/null | cut -c1-6)
    if [ -n "$_mode" ] && [ "$_mode" != 100755 ]; then echo "mode $_mode in the git index: $_f"; fi
  done | tee "$tmp/index-report" | grep -q . && { cat "$tmp/index-report"; return 1; }
  return 0
}
check "(q) the scripts run directly by ios.yml are executable on disk" check_exec "$real/.github/workflows/ios.yml" "$real"
check "(q) their mode in the git index is 100755" check_index
check "(q) the capture script is one of them" grep -q 'run: scripts/ci-example-screenshot.sh' "$real/.github/workflows/ios.yml"
mkdir -p "$tmp/fx/scripts"
printf 'run: scripts/fx.sh x\n' > "$tmp/fx/ios.yml"
printf '#!/bin/sh\n' > "$tmp/fx/scripts/fx.sh"
chmod 644 "$tmp/fx/scripts/fx.sh"
check "(q) the check fails on mode 644" eq "$(check_exec "$tmp/fx/ios.yml" "$tmp/fx" > /dev/null 2>&1; echo $?)" 1
chmod 755 "$tmp/fx/scripts/fx.sh"
check "(q) the check passes on mode 755" eq "$(check_exec "$tmp/fx/ios.yml" "$tmp/fx" > /dev/null 2>&1; echo $?)" 0

# (r) scripts/ci-example-screenshot.sh with a fake xcrun and PlistBuddy, in a copy of the tree (it writes build/screenshots there)
tree="$tmp/tree"
mkdir -p "$tree/scripts" "$tree/build/DerivedData/Demo-A/Build/Products/Debug-iphonesimulator/App.app" "$tmp/xbin"
cp "$real/scripts/ci-example-screenshot.sh" "$tree/scripts/"
printf '#!/bin/sh\necho com.example.app\n' > "$tmp/xbin/PlistBuddy"
cat > "$tmp/xbin/xcrun" <<'FAKE'
#!/bin/sh
# fake: xcrun simctl <command> ...
shift
cmd=$1
echo "$cmd" >> "$X_LOG"
case "$cmd" in
  list) printf '{"devices":{"iOS-18":[{"udid":"UDID-1","name":"iPhone","state":"%s"}]}}\n' "$(cat "$X_STATE")" ;;
  boot) echo Booted > "$X_STATE" ;;
  shutdown) echo Shutdown > "$X_STATE" ;;
  bootstatus) if [ "$X_HANG" = bootstatus ]; then sleep 30; fi ;;
  spawn) if [ -z "$X_NOAPP" ]; then echo "123 0 UIKitApplication:com.example.app[abcd][rb-legacy]"; fi ;;
  io) eval "last=\${$#}"; printf 'png' > "$last" ;;
esac
exit 0
FAKE
chmod +x "$tmp/xbin/xcrun" "$tmp/xbin/PlistBuddy"
shot() {
  # shot <initial state> <demo> [VAR=value...]: runs the capture script; $rc, $tmp/xlog
  _init=$1; _demo=$2; shift 2
  echo "$_init" > "$tmp/xstate"
  : > "$tmp/xlog"
  rm -f "$tree/build/screenshots/$_demo.png"
  (cd "$tree" && env "$@" X_LOG="$tmp/xlog" X_STATE="$tmp/xstate" PATH="$tmp/xbin:$PATH" CYL_PLISTBUDDY="$tmp/xbin/PlistBuddy" CYL_SCREENSHOT_SETTLE=0 \
    "$bash_bin" scripts/ci-example-screenshot.sh "$_demo" > "$tmp/xout" 2> "$tmp/xerr")
  rc=$?
}
count() { _cmd=$1; _n=$(grep -c "^$_cmd\$" "$tmp/xlog"); echo "${_n:-0}"; }
shot Shutdown Demo-A CI=
check "(r) no simulator given, outside CI: exit 2" eq "$rc" 2
check "(r) ... and no simulator was touched" eq "$(wc -c < "$tmp/xlog" | tr -d ' ')" 0
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1
check "(r) a screenshot of a shut down simulator: exit 0" eq "$rc" 0
check "(r) the PNG exists" test -s "$tree/build/screenshots/Demo-A.png"
check "(r) it booted the simulator" eq "$(count boot)" 1
check "(r) it shut down what it booted" eq "$(count shutdown)" 1
shot Booted Demo-A CYL_SCREENSHOT_UDID=UDID-1
check "(r) an already booted simulator: exit 0" eq "$rc" 0
check "(r) it did not boot it" eq "$(count boot)" 0
check "(r) it did not shut it down" eq "$(count shutdown)" 0
shot Shutdown Demo-A CI=true X_HANG=bootstatus CYL_SIMCTL_TIMEOUT=2
check "(r) a hanging simctl call ends with a failure" eq "$([ "$rc" -ne 0 ] && echo yes)" yes
check "(r) it shut down what it booted after the hang" eq "$(count shutdown)" 1
shot Shutdown Missing CYL_SCREENSHOT_UDID=UDID-1
check "(r) a missing build: exit 1" eq "$rc" 1
check "(r) ... with our own message" infile "$tmp/xerr" "no .app under build/DerivedData/Missing"
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_NOAPP=1
check "(r) an app that is not running: exit 1" eq "$rc" 1
check "(r) ... reported as a crash" infile "$tmp/xerr" "crashed?"

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
