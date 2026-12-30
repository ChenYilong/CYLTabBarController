#!/bin/sh
# Offline tests of the example screenshot scripts and of their wiring (docs/instructions/ci-cd.md, "Example screenshots as one pull request
# comment"): scripts/ci-publish-screenshots.sh against a fake `gh` that serves RAW API JSON in pages and applies the script's own `--jq`
# expression with the real jq; scripts/ci-example-screenshot.sh against a fake `xcrun` (it logs every argument); .github/workflows/ios.yml
# read as text (no YAML module: an indentation-based extractor in python3 -I) for the capture, upload and comment steps; and a check that
# every script a `run:` of ios.yml starts is executable on disk and in the git index.
# Needs bash, jq, python3 and git (expected on the GitHub runners, not verified there); without jq or git it says so and exits 2: it never passes
# without them. Run: sh scripts/test-ci-publish-screenshots.sh
# Other files can be tested with CI_PUBLISH_SCRIPT, CI_CAPTURE_SCRIPT, CI_WORKFLOW (paths) and BASH_BIN (another bash).
# [CN] 示例截图脚本及其接线的离线测试（docs/instructions/ci-cd.md，“Example screenshots as one pull request comment”）：
# 用一个返回原始分页 API JSON、并用真实 jq 执行脚本自己的 `--jq` 表达式的假 `gh` 测试 scripts/ci-publish-screenshots.sh；用会记录每个参数的假
# `xcrun` 测试 scripts/ci-example-screenshot.sh；把 .github/workflows/ios.yml 当文本读取（不用 YAML 模块：python3 -I 写的按缩进提取）以检查截图、
# 上传和评论步骤；并检查 ios.yml 的 `run:` 启动的每个脚本在磁盘和 git 索引中都有可执行权限。
# 需要 bash、jq、python3 和 git（预期 GitHub runner 上都有，未在那里验证）；缺少 jq 或 git 时会说明并以 2 退出：绝不会在缺少它们时通过。
# 运行：sh scripts/test-ci-publish-screenshots.sh
# 用 CI_PUBLISH_SCRIPT、CI_CAPTURE_SCRIPT、CI_WORKFLOW（路径）可测试其他文件，用 BASH_BIN=<路径> 可换 bash。
if ! command -v python3 > /dev/null 2>&1; then
  echo "error: python3 is needed by this test (the workflow reader and the PNG and JSON checks); install it and run again" >&2
  exit 2
fi
if ! command -v jq > /dev/null 2>&1; then
  echo "error: jq is needed by this test (it applies the script's --jq expressions); install it and run again" >&2
  exit 2
fi
cd "$(dirname "$0")/.." || exit 1
real=$(pwd)
if ! command -v git > /dev/null 2>&1 || ! git -C "$real" rev-parse --git-dir > /dev/null 2>&1; then
  echo "error: this test checks the file modes in the git index, so it needs git and a git checkout; it cannot pass without them" >&2
  exit 2
fi
script=${CI_PUBLISH_SCRIPT:-$real/scripts/ci-publish-screenshots.sh}
capture=${CI_CAPTURE_SCRIPT:-$real/scripts/ci-example-screenshot.sh}
workflow=${CI_WORKFLOW:-$real/.github/workflows/ios.yml}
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
[ -z "$IMAGE_REPO_TOKEN" ] || echo leaked >> "$GH_STATE/leak"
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

# [EN] Builders. art <id> <name> <expired> <size> <expires> [created]: one artifact object (no created_at when it is left out); page <state>
#      <run> <number> <objects...>: one page of a run.
# [CN] 构造器。art：一个 artifact 对象（省略 created 时没有 created_at 字段）；page：某次运行的一页。
art() {
  _id=$1; _nm=$2; _ex=$3; _sz=$4; _at=$5; _cr=${6:-}
  if [ -n "$_cr" ]; then _cf=",\"created_at\":\"$_cr\""; else _cf=""; fi
  printf '{"id":%s,"name":"%s","expired":%s,"size_in_bytes":%s,"expires_at":"%s"%s}' "$_id" "$_nm" "$_ex" "$_sz" "$_at" "$_cf"
}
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
# run <state> <lane> <pr or empty> <run id> [VAR=value...]: runs the script (retention 14, run number = run id, attempt 1 unless a VAR says
# otherwise); stdout in $tmp/out, stderr in $tmp/err, exit code in $rc.
run() {
  _st=$1; _lane=$2; _pr=$3; _rid=$4; shift 4
  env SCREENSHOT_RETENTION_DAYS=14 GITHUB_RUN_NUMBER="$_rid" GITHUB_RUN_ATTEMPT=1 "$@" GH_STATE="$tmp/$_st" PATH="$tmp/bin:$PATH" GH_TOKEN=fake GITHUB_REPOSITORY=octo/repo GITHUB_RUN_ID="$_rid" \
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
BOTLOGIN="github-actions[bot]"
MARK="<!-- cyl-example-screenshots:ios -->"
R=https://github.com/octo/repo/actions/runs
# key <number> <attempt>: the record line of a comment.
key() { _n=$1; _a=$2; echo "<!-- cyl-example-screenshots-run:$_n:$_a -->"; }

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
check "(a) marker of the lane on the first line" eq "$(body s 1000 | sed -n 1p)" "$MARK"
check "(a) the record of the run on the second line" eq "$(body s 1000 | sed -n 2p)" "$(key 1001 1)"
check "(a) heading names the lane" has s 1000 "### Example screenshots (ios)"
check "(a) the newest of two files of one name" has s 1000 "[example-screenshot-ios-Example-A]($R/1001/artifacts/16) (3 KB, expires 2027-01-14)"
check "(a) the older one is not listed" no s 1000 "artifacts/11)"
check "(a) a file of the first page" has s 1000 "[example-screenshot-ios-Example-B]($R/1001/artifacts/12) (4 KB, expires 2027-01-13)"
check "(a) a file of the second page" has s 1000 "[example-screenshot-ios-Example-C]($R/1001/artifacts/17)"
check "(a) the expired file is not listed" no s 1000 "artifacts/13)"
check "(a) a file of another lane is not listed" no s 1000 "artifacts/14)"
check "(a) a file with another prefix is not listed" no s 1000 "artifacts/15)"
check "(a) names the run, its attempt and the commit" has s 1000 "[run 1001]($R/1001), attempt 1, commit 0123456"
check "(a) says the days come from the workflow setting (no dates in the listing)" has s 1000 "kept 14 days after the upload (the setting of the workflow"
check "(a) says the list can appear hours after the push" has s 1000 "hours after the push"
check "(a) no claim about a zip file" no s 1000 "zip"
check "(a) no claim about a sign-in" no s 1000 "sign"
check "(a) the artifact list was read with --paginate" infile "$tmp/s/log" "GET repos/octo/repo/actions/runs/1001/artifacts paginate=1"
check "(a) the summary has the links" infile "$tmp/s/summary" "artifacts/16"
check "(a) the pull request head is not read" notinfile "$tmp/s/log" "/pulls/"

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
check "(c) the record is the new run" eq "$(body s 1000 | sed -n 2p)" "$(key 1002 1)"

# (d) the marker comment is on page 2 of the comment list (two human comments before it)
reset d
page d 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
comment d 1 5 alice "first"
comment d 2 5 bob "second"
comment d 3 5 "$BOTLOGIN" "$MARK
old"
run d ios 5 1001
check "(d) exits 0" eq "$rc" 0
check "(d) the comment of page 2 is updated" has d 3 "artifacts/31"
check "(d) no second comment" eq "$(posts d)$(ncomments d 5)" 03
check "(d) the comment list was read with --paginate" infile "$tmp/d/log" "GET repos/octo/repo/issues/5/comments paginate=1"

# (e) two comments of the Actions token with the marker: the first is updated, the second reported
reset e
page e 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
comment e 3 5 "$BOTLOGIN" "$MARK
one"
comment e 4 5 "$BOTLOGIN" "$MARK
two"
run e ios 5 1001
check "(e) the first is updated" has e 3 "artifacts/31"
check "(e) the second is not touched" eq "$(body e 4 | tail -n 1)" two
check "(e) the second is reported" infile "$tmp/err" "more than one"

# (f) a person's comment that starts with the marker is never touched; the job writes its own. A comment of the Actions token that holds the marker
#     only in the middle is not ours either (the lookup is `startswith`, not `contains`).
reset f
page f 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
comment f 1 5 alice "$MARK
mine"
comment f 2 5 "$BOTLOGIN" "a note from the Actions token that quotes $MARK in the middle"
comment f 3 5 alice "see $MARK in the middle"
run f ios 5 1001
check "(f) the person's comment is unchanged" eq "$(body f 1 | tail -n 1)" mine
check "(f) the Actions token's comment with the marker in the middle is unchanged" eq "$(body f 2)" "a note from the Actions token that quotes $MARK in the middle"
check "(f) the person's comment with the marker in the middle is unchanged" eq "$(body f 3)" "see $MARK in the middle"
check "(f) the job made its own comment" eq "$(posts f)" 1
check "(f) no PATCH" eq "$(patches f)" 0

# (g) two lanes in one pull request: two comments, each updated in place, neither touches the other
reset g
page g 3001 1 "$(art 41 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)" "$(art 42 example-screenshot-android-demo false 1024 2027-01-13T10:00:00Z)" "$(art 43 example-screenshot-iosx-demo false 1024 2027-01-13T10:00:00Z)"
page g 3002 1 "$(art 51 example-screenshot-android-demo false 2048 2027-01-13T10:00:00Z)"
run g ios 3 3001
run g android 3 3002
check "(g) two comments" eq "$(ncomments g 3)" 2
check "(g) the iOS comment has its file only" has g 1000 "artifacts/41"
check "(g) the iOS comment has no Android file" no g 1000 "artifacts/42"
check "(g) the iOS comment has no file of the lane iosx" no g 1000 "artifacts/43"
check "(g) the Android comment has its file" has g 1001 "[example-screenshot-android-demo]($R/3002/artifacts/51)"
check "(g) the Android heading" has g 1001 "### Example screenshots (android)"
run g ios 3 3001
run g android 3 3002
check "(g) two POST in all" eq "$(posts g)" 2
check "(g) two PATCH in all" eq "$(patches g)" 2
check "(g) still two comments" eq "$(ncomments g 3)" 2
check "(g) the Android comment is still the Android one" has g 1001 "(android)"
check "(g) the iOS comment is still the iOS one" has g 1000 "(ios)"

# (h) no artifact file: no comment is created; an existing comment of the lane says so; the summary says so; all files expired is another text
reset h
page h 1001 1
run h ios 4 1001
check "(h) exits 0" eq "$rc" 0
check "(h) no comment is created" eq "$(posts h)" 0
check "(h) the summary says none was found" infile "$tmp/h/summary" "no example screenshot file of the lane \`ios\` was found for this run"
comment h 9 4 "$BOTLOGIN" "$MARK
old links"
run h ios 4 1001
check "(h) an existing comment is updated" has h 9 "was found for this run"
check "(h) it warns that earlier links may have expired" has h 9 "may have expired"
check "(h) the old links are gone" no h 9 "old links"
check "(h) it does not claim the run produced nothing" no h 9 "produced no"
reset h2
page h2 1001 1 "$(art 61 example-screenshot-ios-A true 1024 2026-12-01T10:00:00Z)"
comment h2 9 4 "$BOTLOGIN" "$MARK
old links"
run h2 ios 4 1001
check "(h) only expired files: the comment says they are no longer available" has h2 9 "no longer available (expired)"
check "(h) ... and not that none was found" no h2 9 "was found for this run"
check "(h) ... and no link to an expired file" no h2 9 "artifacts/61"

# (i) the artifact list fails with 403: the reason in the warning and the summary, a distinct line, an annotation, no comment, exit 0
reset i
page i 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
run i ios 4 1001 "GH_FAIL=artifacts:403:Resource not accessible by integration"
check "(i) exits 0" eq "$rc" 0
check "(i) the reason in the warning" infile "$tmp/err" "Resource not accessible by integration (HTTP 403)"
check "(i) the reason in the summary" infile "$tmp/i/summary" "Could not list the artifact files of the run: gh: Resource not accessible by integration (HTTP 403)"
check "(i) not the false claim of no screenshot" notinfile "$tmp/i/summary" "was found for this run"
check "(i) an annotation" infile "$tmp/out" "::warning title=Example screenshots (ios)::Could not list the artifact files"
check "(i) no comment" eq "$(posts i)" 0
# a run id without a file (the script asked for another run, or for all artifacts): 404, same handling
run i ios 4 9999
check "(i) a 404 is a listing failure, not an empty run" infile "$tmp/i/summary" "HTTP 404"

# (j) the comment list fails (500, 404): a warning, nothing is written, never a second comment
reset j
page j 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
comment j 9 4 "$BOTLOGIN" "$MARK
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

# (k) a read-only token (a fork or Dependabot): the write fails with 403; a warning, the links are in the summary, exit 0
reset k
page k 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
run k ios 9 1001 "GH_FAIL=post:403:Resource not accessible by integration"
check "(k) exits 0" eq "$rc" 0
check "(k) a warning with the reason" infile "$tmp/err" "Could not write the comment"
check "(k) no comment exists" eq "$(ncomments k 9)" 0
check "(k) the summary has the link" infile "$tmp/k/summary" "artifacts/31"
check "(k) the summary has the reason" infile "$tmp/k/summary" "HTTP 403"
comment k 9 9 "$BOTLOGIN" "$MARK
old"
run k ios 9 1001 "GH_FAIL=patch:404"
check "(k) a failing update is a warning too" infile "$tmp/err" "Could not update the comment"
check "(k) a failing update exits 0" eq "$rc" 0

# (l) the length cap: 1500 files do not fit in 65536 characters; the comment is written (the fake refuses a longer body) with a note
reset l
jq -n -c '{total_count: 1500, artifacts: [range(1; 1501) | {id: (100000 + .), name: ("example-screenshot-ios-Example-With-A-Rather-Long-Demo-Name-" + tostring), expired: false, size_in_bytes: 2048, expires_at: "2027-01-13T10:00:00Z"}]}' > "$tmp/l/artifacts-1001-1.json"
run l ios 4 1001
check "(l) exits 0" eq "$rc" 0
check "(l) the comment was written" eq "$(posts l)" 1
check "(l) it is within the limit" le "$(body l 1000 | wc -c | tr -d ' ')" 65536
check "(l) it says how many are left out" has l 1000 "more file(s) are not listed"
check "(l) it lists some" has l 1000 "Long-Demo-Name-1]"

# (m) the order of runs: a comment is replaced only by a run that is not older than the one it records
#     m1 a follow-up that skips the demos: the older run (number 10) still writes when NO newer list exists
reset m
page m 1010 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
run m ios 4 1010 GITHUB_RUN_NUMBER=10
check "(m) no comment yet: the older run writes it" eq "$(posts m)$(ncomments m 4)" 11
check "(m) ... with its record" eq "$(body m 1000 | sed -n 2p)" "$(key 10 1)"
#     m2 a newer run (number 12) updates it
page m 1012 1 "$(art 32 example-screenshot-ios-B false 1024 2027-01-13T10:00:00Z)"
run m ios 4 1012 GITHUB_RUN_NUMBER=12
check "(m) a newer run updates the comment" has m 1000 "artifacts/32"
check "(m) ... and records itself" eq "$(body m 1000 | sed -n 2p)" "$(key 12 1)"
#     m3 an older run (number 11) leaves the newer list alone
page m 1011 1 "$(art 33 example-screenshot-ios-C false 1024 2027-01-13T10:00:00Z)"
run m ios 4 1011 GITHUB_RUN_NUMBER=11
check "(m) an older run does not write: no PATCH since the newer one" eq "$(patches m)" 1
check "(m) ... the newer list is still there" has m 1000 "artifacts/32"
check "(m) ... the record is still the newer one" eq "$(body m 1000 | sed -n 2p)" "$(key 12 1)"
check "(m) ... and the summary says it left the comment alone" infile "$tmp/m/summary" "leaves it alone"
check "(m) ... with exit 0" eq "$rc" 0
#     m4 an older run with NO files does not overwrite the newer list either (the other write path)
page m 1009 1
run m ios 4 1009 GITHUB_RUN_NUMBER=9
check "(m) an older run without files does not write either" eq "$(patches m)" 1
check "(m) ... the list is still there" has m 1000 "artifacts/32"
#     m5 the same run again with a higher attempt updates; a lower attempt after it leaves the comment alone
run m ios 4 1012 GITHUB_RUN_NUMBER=12 GITHUB_RUN_ATTEMPT=2
check "(m) the same run, attempt 2, updates" eq "$(body m 1000 | sed -n 2p)" "$(key 12 2)"
check "(m) ... the intro names the attempt" has m 1000 "attempt 2"
run m ios 4 1012 GITHUB_RUN_NUMBER=12 GITHUB_RUN_ATTEMPT=1
check "(m) the same run, attempt 1, after attempt 2 leaves it alone" eq "$(body m 1000 | sed -n 2p)" "$(key 12 2)"
#     m6 a comment without a record (an older version of the script) counts as older
reset m6
page m6 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
comment m6 7 4 "$BOTLOGIN" "$MARK
old links"
run m6 ios 4 1001 GITHUB_RUN_NUMBER=1
check "(m) a comment without a record is updated" has m6 7 "artifacts/31"
check "(m) the pull request head is not read" notinfile "$tmp/m6/log" "/pulls/"

# (n) a second pull request gets its own comment; a run without PR_NUMBER writes the summary and a warning only
run m ios 6 1012 GITHUB_RUN_NUMBER=12
check "(n) the second pull request has its own comment" eq "$(ncomments m 6)" 1
reset n
page n 1001 1 "$(art 31 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
run n ios "" 1001
check "(n) a run without a pull request: exits 0" eq "$rc" 0
check "(n) no comment call" eq "$(posts n)$(patches n)" 00
check "(n) the summary has the link" infile "$tmp/n/summary" "artifacts/31"
check "(n) the summary says PR_NUMBER is missing" infile "$tmp/n/summary" "PR_NUMBER is not set"
check "(n) a warning annotation" infile "$tmp/out" "::warning title=Example screenshots (ios)::PR_NUMBER is not set"

# (o) unsafe names are skipped
reset o
page o 1001 1 "$(art 61 "example-screenshot-ios-ok" false 1024 2027-01-13T10:00:00Z)" "$(art 62 "example-screenshot-ios-a b" false 1024 2027-01-13T10:00:00Z)" \
  "$(art 63 "example-screenshot-ios-<img>" false 1024 2027-01-13T10:00:00Z)" "$(art 64 "example-screenshot-ios-x](evil-link)" false 1024 2027-01-13T10:00:00Z)"
run o ios 3 1001
check "(o) the safe name is listed" has o 1000 "artifacts/61"
check "(o) a name with a space is skipped" no o 1000 "artifacts/62"
check "(o) a name with markup is skipped" no o 1000 "artifacts/63"
check "(o) a name that closes a link is skipped" no o 1000 "artifacts/64"

# (p) configuration errors: no retention, no run number, a bad lane (a lane has no dash: `ios` would list the files of `ios-x`)
run o ios 3 1001 SCREENSHOT_RETENTION_DAYS=
check "(p) no retention-days: exit 2" eq "$rc" 2
run o ios 3 1001 GITHUB_RUN_NUMBER=
check "(p) no run number: exit 2" eq "$rc" 2
run o "IOS x" 3 1001
check "(p) a bad lane: exit 2" eq "$rc" 2
run o ios-x 3 1001
check "(p) a lane with a dash: exit 2" eq "$rc" 2

# (s) the days: from the dates of the listing when it has them (here 7), else from the setting (here 9); the comment never says 14 then
reset s2
page s2 1001 1 "$(art 71 example-screenshot-ios-A false 1024 2027-01-07T10:00:00Z 2026-12-31T10:00:00Z)"
run s2 ios 3 1001 SCREENSHOT_RETENTION_DAYS=9
check "(s) the days of the listing" has s2 1000 "kept 7 days after the upload (from the dates in the listing)"
check "(s) not the setting" no s2 1000 "9 days"
check "(s) not a hard-coded 14" no s2 1000 "14 days"
reset s3
page s3 1001 1 "$(art 72 example-screenshot-ios-A false 1024 2027-01-07T10:00:00Z)"
run s3 ios 3 1001 SCREENSHOT_RETENTION_DAYS=9
check "(s) no dates: the days of the setting" has s3 1000 "kept 9 days after the upload (the setting of the workflow"
check "(s) not a hard-coded 14" no s3 1000 "14 days"

# (u) the images: a real git against a local bare repository as the image repository, a git shim that logs every call and can race or fail a
#     push, and a token that must appear nowhere but in the masking line.
REAL_GIT=$(command -v git)
export REAL_GIT
cat > "$tmp/bin/git" <<'FAKE'
#!/bin/sh
# shim: logs argv (never the environment), records whether the extra header is set for the calls that talk to the remote, can fail a push or race it with a competing push.
echo "$*" >> "$GIT_SHIM_LOG"
[ -z "$IMAGE_REPO_TOKEN" ] || echo leaked >> "$GIT_SHIM_LOG.leak"
case " $* " in
  *" ls-remote "*|*" clone "*|*" push "*)
    case "$GIT_CONFIG_VALUE_0" in "AUTHORIZATION: basic "*) echo "header-set" >> "$GIT_SHIM_LOG.env" ;; *) echo "no-header" >> "$GIT_SHIM_LOG.env" ;; esac ;;
esac
case " $* " in
  *" push "*)
    n=$(cat "$GIT_SHIM_LOG.pushes" 2> /dev/null || echo 0)
    echo $((n + 1)) > "$GIT_SHIM_LOG.pushes"
    if [ -n "$GIT_SHIM_FAIL" ]; then echo "fatal: unable to access the repository: header [$GIT_CONFIG_VALUE_0] token [$GIT_SHIM_TOKEN]" >&2; exit 1; fi
    if [ -n "$GIT_SHIM_RACE" ] && [ "$n" -lt "$GIT_SHIM_RACE" ]; then
      rm -rf "$GIT_SHIM_LOG.race"
      "$REAL_GIT" clone -q -b ci-screenshots "$GIT_SHIM_REPO" "$GIT_SHIM_LOG.race" 2> /dev/null || "$REAL_GIT" clone -q "$GIT_SHIM_REPO" "$GIT_SHIM_LOG.race" 2> /dev/null
      echo "race $n" > "$GIT_SHIM_LOG.race/race-$n.txt"
      "$REAL_GIT" -C "$GIT_SHIM_LOG.race" add -A
      "$REAL_GIT" -C "$GIT_SHIM_LOG.race" -c user.name=racer -c user.email=racer@example.invalid commit -q -m "competing push $n"
      "$REAL_GIT" -C "$GIT_SHIM_LOG.race" push -q origin HEAD:refs/heads/ci-screenshots 2> /dev/null
    fi ;;
esac
exec "$REAL_GIT" "$@"
FAKE
chmod +x "$tmp/bin/git"
TOKEN_TEXT=SECRETTOKEN123
B64_TEXT=$(printf 'x-access-token:%s' "$TOKEN_TEXT" | base64 | tr -d '\n')
shots="$tmp/shots"
mkdir -p "$shots"
png_small() { printf '\211PNG\r\n\032\n\000\000\000\000IEND\256B\140\202' > "$1"; }
png_big() { { printf '\211PNG\r\n\032\n\000\000\000\000'; head -c "$2" /dev/zero; printf 'IEND\256B\140\202'; } > "$1"; }
png_small "$shots/A.png"
png_small "$shots/B.png"
png_big "$shots/Big.png" 3000
img() { echo "$tmp/img-$1.git"; }
newimg() { rm -rf "$(img "$1")"; "$REAL_GIT" init -q --bare "$(img "$1")"; }
branch_sha() { "$REAL_GIT" --git-dir="$(img "$1")" rev-parse refs/heads/ci-screenshots 2> /dev/null; }
commits() { "$REAL_GIT" --git-dir="$(img "$1")" rev-list --count refs/heads/ci-screenshots 2> /dev/null || echo 0; }
files_of() { "$REAL_GIT" --git-dir="$(img "$1")" ls-tree -r --name-only refs/heads/ci-screenshots 2> /dev/null | tr '\n' ' '; }
refs_of() { "$REAL_GIT" --git-dir="$(img "$1")" for-each-ref --format='%(refname)' | tr '\n' ' '; }
# irun <state> <image repo name> <lane> <pr> <run id> [VAR=value...]: run with the image environment
irun() {
  _st=$1; _im=$2; _ln=$3; _pr=$4; _rid=$5; shift 5
  rm -f "$tmp/gitlog" "$tmp/gitlog.env" "$tmp/gitlog.pushes" "$tmp/gitlog.leak"
  run "$_st" "$_ln" "$_pr" "$_rid" IMAGE_REPO_URL="file://$(img "$_im")" IMAGE_RAW_BASE=https://raw.example/img IMAGE_REPO_TOKEN="$TOKEN_TEXT" SCREENSHOT_DIR="$shots" \
    GIT_SHIM_LOG="$tmp/gitlog" GIT_SHIM_REPO="$(img "$_im")" GIT_SHIM_TOKEN="$TOKEN_TEXT" "$@"
}
glog_count() { _p=$1; _n=$(grep -c -e "$_p" "$tmp/gitlog" 2> /dev/null); echo "${_n:-0}"; }
glog_lines() { _n=$({ wc -l < "$tmp/gitlog"; } 2> /dev/null); echo "${_n:-0}" | tr -d ' '; }
art2() { page "$1" "$2" 1 "$(art 81 "example-screenshot-$3-A" false 1024 2027-01-13T10:00:00Z)" "$(art 82 "example-screenshot-$3-B" false 1024 2027-01-13T10:00:00Z)"; }

# u1 the first publish creates the orphan branch; the layout; the pinned URL; one commit; nothing else in the image repository
newimg 1
reset u1
art2 u1 1001 ios
irun u1 1 ios 7 1001
SHA1=$(branch_sha 1)
check "(u) the first publish: exit 0" eq "$rc" 0
check "(u) the branch ci-screenshots exists and is the only ref" eq "$(refs_of 1)" "refs/heads/ci-screenshots "
check "(u) the layout: CYLTabBarController/pr-<n>/<lane>/<example>.png" eq "$(files_of 1)" "CYLTabBarController/pr-7/ios/A.png CYLTabBarController/pr-7/ios/B.png "
check "(u) one commit" eq "$(commits 1)" 1
check "(u) the commit is an orphan (no parent)" eq "$("$REAL_GIT" --git-dir="$(img 1)" rev-list --parents -n 1 "$SHA1" | wc -w | tr -d ' ')" 1
check "(u) the image is inline, pinned to the commit that was pushed" has u1 1000 "<img src=\"https://raw.example/img/$SHA1/CYLTabBarController/pr-7/ios/A.png\" width=\"260\" alt=\"A\">"
check "(u) a row for the second example" has u1 1000 "| B | <img src=\"https://raw.example/img/$SHA1/CYLTabBarController/pr-7/ios/B.png\""
check "(u) the artifact links stay below as the fallback list" has u1 1000 "[example-screenshot-ios-A]($R/1001/artifacts/81)"
check "(u) the marker and the record are the first two lines" eq "$(body u1 1000 | sed -n 1,2p | tr '\n' '|')" "$MARK|$(key 1001 1)|"
check "(u) every call to the remote had the header in its environment" eq "$(sort -u "$tmp/gitlog.env" | tr '\n' ' ')" "header-set "
check "(u) the image file is the screenshot (byte for byte)" eq "$("$REAL_GIT" --git-dir="$(img 1)" show "$SHA1:CYLTabBarController/pr-7/ios/A.png" | cmp - "$shots/A.png" && echo same)" same

# u2 the same files again: nothing to commit, no new commit, the URL uses the current head
irun u1 1 ios 7 1001
check "(u) the same files again: exit 0" eq "$rc" 0
check "(u) ... no new commit" eq "$(commits 1)" 1
check "(u) ... the head is the same" eq "$(branch_sha 1)" "$SHA1"
check "(u) ... the comment still shows the images with that commit" has u1 1000 "$SHA1/CYLTabBarController/pr-7/ios/A.png"
check "(u) ... no push was tried" eq "$(cat "$tmp/gitlog.pushes" 2> /dev/null || echo 0)" 0

# u3 a changed set: the folder is replaced as a whole (B gone, C in), one new commit, a new pinned commit
png_small "$shots/C.png"
page u1 1002 1 "$(art 83 example-screenshot-ios-A false 1024 2027-01-20T10:00:00Z)" "$(art 84 example-screenshot-ios-C false 1024 2027-01-20T10:00:00Z)"
irun u1 1 ios 7 1002
SHA3=$(branch_sha 1)
check "(u) a changed set: the folder is replaced as a whole" eq "$(files_of 1)" "CYLTabBarController/pr-7/ios/A.png CYLTabBarController/pr-7/ios/C.png "
check "(u) ... two commits" eq "$(commits 1)" 2
check "(u) ... the comment is pinned to the new commit" has u1 1000 "$SHA3/CYLTabBarController/pr-7/ios/C.png"
check "(u) ... the old commit still holds B (history keeps old blobs)" eq "$("$REAL_GIT" --git-dir="$(img 1)" ls-tree -r --name-only "$SHA1" | grep -c 'B.png')" 1

# u4 another lane and another pull request: separate folders, nothing is removed
reset u4
art2 u4 2001 android
art2 u4 2002 ios
irun u4 1 android 7 2001
check "(u) another lane of the same pull request: both folders exist" eq "$(files_of 1 | tr ' ' '\n' | grep -c 'pr-7/')" 4
irun u4 1 ios 8 2002
check "(u) another pull request has its own folder" eq "$(files_of 1 | tr ' ' '\n' | grep -c 'pr-8/ios/')" 2
check "(u) ... and pr-7 is untouched" eq "$(files_of 1 | tr ' ' '\n' | grep -c 'pr-7/ios/')" 2

# u5 no token (a fork, Dependabot): links only, the repository is not touched
newimg 5
reset u5
art2 u5 1001 ios
irun u5 5 ios 7 1001 IMAGE_REPO_TOKEN=
check "(u) no token: exit 0" eq "$rc" 0
check "(u) ... the image repository is untouched" eq "$(refs_of 5)" ""
check "(u) ... the comment has no image" no u5 1000 "<img"
check "(u) ... but the artifact links" has u5 1000 "artifacts/81"
check "(u) ... the summary says why" infile "$tmp/u5/summary" "No token for the image repository"
check "(u) ... git was not called for the image repository" eq "$(glog_count 'ls-remote\|clone\|push')" 0

# u6 a push that is denied: a warning, the reason in the summary, links only, exit 0, no token anywhere
newimg 6
printf '#!/bin/sh\necho "denied by the test" >&2\nexit 1\n' > "$(img 6)/hooks/pre-receive"
chmod +x "$(img 6)/hooks/pre-receive"
reset u6
art2 u6 1001 ios
irun u6 6 ios 7 1001
check "(u) a denied push: exit 0" eq "$rc" 0
check "(u) ... the comment has no image" no u6 1000 "<img"
check "(u) ... the comment lists the artifact files" has u6 1000 "artifacts/82"
check "(u) ... an annotation says the screenshots were not published" infile "$tmp/out" "::warning title=Example screenshots (ios)::The screenshots were not published to the image repository"
check "(u) ... the reason is in the summary" infile "$tmp/u6/summary" "the push to the image repository failed"
check "(u) ... the branch was not created" eq "$(refs_of 6)" ""
# the same, with a git that prints the header and the token in its error: they must be removed
irun u6 6 ios 7 1001 GIT_SHIM_FAIL=1
check "(u) a failing push that prints the token: exit 0" eq "$rc" 0
check "(u) ... the reason is kept, with the token replaced" infile "$tmp/u6/summary" "token [***]"
check "(u) ... the comment lists links" has u6 1000 "artifacts/81"

# u7 the size cap: a PNG over the limit stays a link, the others are published
newimg 7
reset u7
page u7 1001 1 "$(art 81 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)" "$(art 85 example-screenshot-ios-Big false 1024 2027-01-13T10:00:00Z)"
irun u7 7 ios 7 1001 IMAGE_MAX_BYTES=1000
check "(u) a PNG over the limit: exit 0" eq "$rc" 0
check "(u) ... only the small one is pushed" eq "$(files_of 7)" "CYLTabBarController/pr-7/ios/A.png "
check "(u) ... the small one is shown" has u7 1000 "pr-7/ios/A.png"
check "(u) ... the big one stays a link" has u7 1000 "[example-screenshot-ios-Big]"
check "(u) ... and has no image" no u7 1000 "pr-7/ios/Big.png"
check "(u) ... the summary says why" infile "$tmp/u7/summary" "over the limit"
irun u7 7 ios 7 1001 IMAGE_MAX_BYTES=10
check "(u) every PNG over the limit: no push at all" eq "$(cat "$tmp/gitlog.pushes" 2> /dev/null || echo 0)" 0
check "(u) a file that is not a complete PNG stays a link" eq "$(printf 'png' > "$shots/Bad.png"; page u7 1002 1 "$(art 86 example-screenshot-ios-Bad false 1024 2027-01-13T10:00:00Z)"; irun u7 7 ios 7 1002 GITHUB_RUN_NUMBER=1002; has u7 1000 "pr-7/ios/Bad.png" && echo shown || echo link)" link
rm -f "$shots/Bad.png"

# u8 a concurrent push: the whole step is redone (a fresh clone), up to 3 tries
newimg 8
reset u8
art2 u8 1001 ios
irun u8 8 ios 7 1001 GIT_SHIM_RACE=1
check "(u) one rejected push: exit 0" eq "$rc" 0
check "(u) ... two pushes were tried" eq "$(cat "$tmp/gitlog.pushes")" 2
check "(u) ... both the competing file and ours are in the branch" eq "$(files_of 8)" "CYLTabBarController/pr-7/ios/A.png CYLTabBarController/pr-7/ios/B.png race-0.txt "
check "(u) ... the comment is pinned to the final head" has u8 1000 "$(branch_sha 8)/CYLTabBarController/pr-7/ios/A.png"
newimg 9
reset u9
art2 u9 1001 ios
irun u9 9 ios 7 1001 GIT_SHIM_RACE=5
check "(u) a push that is rejected every time: exit 0 after 3 tries" eq "$rc$(cat "$tmp/gitlog.pushes")" 03
check "(u) ... links only" no u9 1000 "<img"
check "(u) ... the reason names the rejection" infile "$tmp/u9/summary" "rejected"

# u10 the token appears only in the masking line
check "(u) the token itself is never printed" eq "$(cat "$tmp/out" "$tmp/err" "$tmp/u1/summary" "$tmp/u6/summary" "$tmp/u9/summary" | grep -c "$TOKEN_TEXT")" 0
irun u1 1 ios 7 1002
check "(u) ... no output, summary or comment holds the token" eq "$(cat "$tmp/out" "$tmp/err" "$tmp/u1/summary" "$tmp/u1/comments.json" | grep -c "$TOKEN_TEXT")" 0
check "(u) ... the derived value is only in a masking line" eq "$(cat "$tmp/out" "$tmp/err" | grep -F "$B64_TEXT" | grep -v -c '^::add-mask::')" 0
check "(u) ... the token is not in the environment of gh or of git (only the script has it)" eq "$(test -e "$tmp/u1/leak" -o -e "$tmp/gitlog.leak" && echo leaked || echo clean)" clean
check "(u) ... the masking lines exist" eq "$(grep -c '^::add-mask::' "$tmp/out")" 2
check "(u) ... no git argument holds the token or its encoding" eq "$(glog_count "$TOKEN_TEXT\|$B64_TEXT")" 0
check "(u) ... no URL in a git argument has credentials" eq "$(glog_count '://[^ /]*@')" 0
check "(u) ... the image repository holds no token (files and messages)" eq "$("$REAL_GIT" --git-dir="$(img 1)" log --format=%B refs/heads/ci-screenshots | grep -c "$TOKEN_TEXT")" 0

# u11 an older run must not push or write (the order gate): the branch and the comment stay
newimg 11
reset u11
art2 u11 1001 ios
irun u11 11 ios 7 1001 GITHUB_RUN_NUMBER=20
HEAD11=$(branch_sha 11)
page u11 1002 1 "$(art 91 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
irun u11 11 ios 7 1002 GITHUB_RUN_NUMBER=19
check "(u) an older run: exit 0" eq "$rc" 0
check "(u) ... pushes nothing" eq "$(branch_sha 11)" "$HEAD11"
check "(u) ... no git call at all" eq "$(glog_lines)" 0
check "(u) ... leaves the comment alone" has u11 1000 "$HEAD11/CYLTabBarController/pr-7/ios/A.png"
page u11 1003 1 "$(art 92 example-screenshot-ios-A false 1024 2027-01-13T10:00:00Z)"
irun u11 11 ios 7 1003 GITHUB_RUN_NUMBER=21
check "(u) a newer run pushes and updates" eq "$(commits 11)$(has u11 1000 "artifacts/92" && echo y)" 2y

# u12 the image repository cannot be reached: links only
reset u12
art2 u12 1001 ios
irun u12 12 ios 7 1001 IMAGE_REPO_URL="file://$tmp/does-not-exist.git"
check "(u) an image repository that cannot be read: exit 0" eq "$rc" 0
check "(u) ... links only" no u12 1000 "<img"
check "(u) ... the summary names the failed branch list" infile "$tmp/u12/summary" "the branch list of the image repository failed"

# (q) every script a `run:` of ios.yml starts (at a command position, in a one-line `run:` or in a `run: |` block) is executable on disk and has
#     mode 100755 in the git index. `sh scripts/x` and `bash scripts/x` need no mode and are not listed.
cat > "$tmp/runscripts.py" <<'PY'
import re, sys
lines = open(sys.argv[1]).read().split("\n")
found = []
def commands(text):
    for part in re.split(r"&&|\|\||;|\|", text):
        words = part.strip().split()
        while words and re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", words[0]):
            words = words[1:]
        if words:
            yield words[0].strip("\"'")
i = 0
while i < len(lines):
    m = re.match(r"^(\s*)(?:-\s+)?run:\s*(.*)$", lines[i])
    if not m:
        i += 1
        continue
    col = lines[i].index("run:")
    rest = m.group(2).strip()
    chunk = []
    if rest and not rest.startswith(("|", ">")):
        chunk = [rest]
        i += 1
    else:
        i += 1
        while i < len(lines) and (not lines[i].strip() or len(lines[i]) - len(lines[i].lstrip()) > col):
            chunk.append(lines[i].strip())
            i += 1
    continued = False
    for line in chunk:
        if not line or line.startswith("#"):
            continue
        if not continued:
            for first in commands(line):
                if first.startswith(("scripts/", "./scripts/")):
                    found.append(first[2:] if first.startswith("./") else first)
        continued = line.endswith("\\")
for path in sorted(set(found)):
    print(path)
PY
direct_scripts() { _yml=$1; python3 -I "$tmp/runscripts.py" "$_yml"; }
# check_exec <workflow> <root>: lists the scripts whose file is not executable under <root>.
check_exec() {
  _yml=$1; _root=$2
  direct_scripts "$_yml" | while read -r _f; do
    if [ ! -x "$_root/$_f" ]; then echo "not executable: $_f"; fi
  done | grep -q . && return 1
  return 0
}
# check_index: every script of the workflow is in the git index with mode 100755.
check_index() {
  direct_scripts "$workflow" | while read -r _f; do
    _mode=$(git -C "$real" ls-files -s "$_f" 2> /dev/null | cut -c1-6)
    if [ "$_mode" != 100755 ]; then echo "mode '$_mode' in the git index: $_f"; fi
  done | tee "$tmp/index-report" | grep -q . && { cat "$tmp/index-report"; return 1; }
  return 0
}
check "(q) the scripts started by a run: of ios.yml are executable on disk" check_exec "$workflow" "$real"
check "(q) their mode in the git index is 100755" check_index
check "(q) the list holds the capture script (one-line run:)" eq "$(direct_scripts "$workflow" | grep -c '^scripts/ci-example-screenshot.sh$')" 1
check "(q) the list holds a script of a run: | block (release.sh)" eq "$(direct_scripts "$workflow" | grep -c '^scripts/release.sh$')" 1
check "(q) the list holds the script of the other block (unit-tests.sh)" eq "$(direct_scripts "$workflow" | grep -c '^scripts/unit-tests.sh$')" 1
mkdir -p "$tmp/fx/scripts"
cat > "$tmp/fx/ios.yml" <<'YML'
jobs:
  a:
    steps:
      - run: scripts/one.sh x
      - run: sh scripts/via-sh.sh
      - name: block
        run: |
          echo hi && scripts/two.sh a \
            --flag
          bash scripts/via-bash.sh
          cd x; ./scripts/three.sh
YML
for f in one two three via-sh via-bash; do printf '#!/bin/sh\n' > "$tmp/fx/scripts/$f.sh"; chmod 755 "$tmp/fx/scripts/$f.sh"; done
check "(q) the extractor finds the one-line and the block scripts, not sh/bash ones" eq "$(direct_scripts "$tmp/fx/ios.yml" | tr '\n' ' ')" "scripts/one.sh scripts/three.sh scripts/two.sh "
check "(q) the check passes when all are 755" check_exec "$tmp/fx/ios.yml" "$tmp/fx"
chmod 644 "$tmp/fx/scripts/two.sh"
check "(q) the check fails on a block script at mode 644" eq "$(check_exec "$tmp/fx/ios.yml" "$tmp/fx" > /dev/null 2>&1; echo $?)" 1
chmod 755 "$tmp/fx/scripts/two.sh"

# (r) scripts/ci-example-screenshot.sh with a fake xcrun and PlistBuddy, in a copy of the tree (it writes build/screenshots there).
#     The fake logs the WHOLE argument list after `simctl`, so the tests assert what is really passed.
tree="$tmp/tree"
mkdir -p "$tree/scripts" "$tree/build/DerivedData/Demo-A/Build/Products/Debug-iphonesimulator/App.app" "$tree/build/DerivedData/Demo-FlatDesign/Build/Products/Debug-iphonesimulator/App.app" "$tmp/xbin"
cp "$capture" "$tree/scripts/ci-example-screenshot.sh"
printf '#!/bin/sh\necho com.example.app\n' > "$tmp/xbin/PlistBuddy"
REAL_SLEEP=$(command -v sleep)
export REAL_SLEEP
cat > "$tmp/xbin/sleep" <<'FAKE'
#!/bin/sh
echo "$*" >> "$X_SLEEPLOG"
exec "$REAL_SLEEP" "$@"
FAKE
cat > "$tmp/xbin/xcrun" <<'FAKE'
#!/bin/sh
# fake: xcrun simctl <command> ... ; X_HANG=<command> makes that command sleep (X_HANGTIME seconds); X_HANG=<command>child starts a background
# sleep that keeps the stdout pipe open and waits; X_IO=bad writes a file that is not a PNG, X_IO=sigonly a PNG signature without the IEND chunk,
# X_IO=empty an empty file, X_IO=partial writes half a signature and hangs.
shift
cmd=$1
echo "$*" >> "$X_LOG"
case "$X_HANG" in
  "$cmd") sleep "$X_HANGTIME" ;;
  "${cmd}child") sleep "$X_HANGTIME" & wait ;;
esac
case "$cmd" in
  list) printf '{"devices":{"iOS-18":[{"udid":"UDID-1","name":"iPhone","state":"%s"}]}}\n' "$(cat "$X_STATE")" ;;
  boot) echo Booted > "$X_STATE" ;;
  shutdown) echo Shutdown > "$X_STATE" ;;
  bootstatus) ;;
  spawn) if [ -z "$X_NOAPP" ]; then echo "123 0 UIKitApplication:com.example.app[abcd][rb-legacy]"; fi ;;
  io)
    eval "last=\${$#}"
    case "$X_IO" in
      bad) printf 'png' > "$last" ;;
      sigonly) printf '\211PNG\r\n\032\n\000\000\000\000' > "$last" ;;
      empty) : > "$last" ;;
      partial) printf '\211PNG' > "$last"; sleep "$X_HANGTIME" ;;
      *) printf '\211PNG\r\n\032\n\000\000\000\000IEND\256B\140\202' > "$last" ;;
    esac ;;
esac
exit 0
FAKE
cat > "$tmp/xbin/sips" <<'FAKE'
#!/bin/sh
# fake: sips -Z <edge> <in> --out <out>; X_SIPS=fail exits 1, X_SIPS=bad writes a file that is not a PNG
echo "$*" >> "$X_SIPSLOG"
case "$X_SIPS" in
  fail) exit 1 ;;
  bad) printf 'png' > "$5"; exit 0 ;;
esac
cp "$3" "$5"
FAKE
chmod +x "$tmp/xbin/xcrun" "$tmp/xbin/PlistBuddy" "$tmp/xbin/sleep" "$tmp/xbin/sips"
HANGTIME="29.$$"
now() { date +%s; }
shot() {
  # shot <initial state> <demo> [VAR=value...]: runs the capture script; $rc, $tmp/xlog, $elapsed (seconds)
  _init=$1; _demo=$2; shift 2
  echo "$_init" > "$tmp/xstate"
  : > "$tmp/xlog"
  : > "$tmp/xsleeps"
  : > "$tmp/xsips"
  rm -f "$tree/build/screenshots/$_demo.png"
  _t0=$(now)
  (cd "$tree" && env CYL_SCREENSHOT_SETTLE=0 "$@" X_HANGTIME="$HANGTIME" X_SLEEPLOG="$tmp/xsleeps" X_SIPSLOG="$tmp/xsips" CYL_SIPS="$tmp/xbin/sips" X_LOG="$tmp/xlog" X_STATE="$tmp/xstate" PATH="$tmp/xbin:$PATH" CYL_PLISTBUDDY="$tmp/xbin/PlistBuddy" \
    "$bash_bin" scripts/ci-example-screenshot.sh "$_demo" > "$tmp/xout" 2> "$tmp/xerr")
  rc=$?
  elapsed=$(($(now) - _t0))
}
count() { _cmd=$1; _n=$(grep -c "^$_cmd\( \|\$\)" "$tmp/xlog"); echo "${_n:-0}"; }
inlog() { _tx=$1; grep -q -x -F -- "$_tx" "$tmp/xlog"; }
survivors() { pgrep -f "sleep $HANGTIME" > /dev/null 2>&1 && echo yes || echo no; }
APPPATH=build/DerivedData/Demo-A/Build/Products/Debug-iphonesimulator/App.app
shot Shutdown Demo-A CI=
check "(r) no simulator given, outside CI: exit 2" eq "$rc" 2
check "(r) ... and no simulator was touched" eq "$(wc -c < "$tmp/xlog" | tr -d ' ')" 0
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 CYL_SCREENSHOT_SETTLE=3
check "(r) a screenshot of a shut down simulator: exit 0" eq "$rc" 0
check "(r) the PNG exists and is complete" test -s "$tree/build/screenshots/Demo-A.png"
check "(r) it booted this simulator" inlog "boot UDID-1"
check "(r) it waited for the boot" inlog "bootstatus UDID-1 -b"
check "(r) it set the status bar" inlog "status_bar UDID-1 override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3"
check "(r) it installed the app it found" inlog "install UDID-1 $APPPATH"
check "(r) it launched with --terminate-running-process and no other argument" inlog "launch --terminate-running-process UDID-1 com.example.app"
check "(r) the default style passes no FlatDesign argument" eq "$(grep -c 'CYLScrollHideSelfTestFlatDesign' "$tmp/xlog")" 0
check "(r) one launch when the app runs" eq "$(count launch)" 1
check "(r) it took the screenshot into build/screenshots" inlog "io UDID-1 screenshot build/screenshots/Demo-A.png"
check "(r) it waited the settle time (3) and then 2 seconds before the screenshot" eq "$(grep -x -e 3 -e 2 "$tmp/xsleeps" | tr '\n' ' ')" "3 2 "
check "(r) it terminated the app and shut down what it booted" eq "$(count terminate)$(count shutdown)" 11
check "(r) the terminate names the bundle" inlog "terminate UDID-1 com.example.app"
check "(r) the shutdown names the simulator" inlog "shutdown UDID-1"
shot Shutdown Demo-FlatDesign CYL_SCREENSHOT_UDID=UDID-1
check "(r) the FlatDesign demo is launched with the FlatDesign argument" inlog "launch --terminate-running-process UDID-1 com.example.app -CYLScrollHideSelfTestFlatDesign YES"
shot Booted Demo-A CYL_SCREENSHOT_UDID=UDID-1
check "(r) an already booted simulator: exit 0" eq "$rc" 0
check "(r) it did not boot it" eq "$(count boot)" 0
check "(r) it did not terminate or shut it down" eq "$(count terminate)$(count shutdown)" 00
shot Shutdown Missing CYL_SCREENSHOT_UDID=UDID-1
check "(r) a missing build: exit 1" eq "$rc" 1
check "(r) ... with our own message" infile "$tmp/xerr" "no .app under build/DerivedData/Missing"
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_NOAPP=1
check "(r) an app that is not running: exit 1" eq "$rc" 1
check "(r) ... reported as a crash" infile "$tmp/xerr" "crashed?"
check "(r) ... after a second launch attempt" eq "$(count launch)" 2
check "(r) ... and no screenshot was taken" eq "$(count io)" 0
check "(r) ... the simulator it booted is shut down" eq "$(count shutdown)" 1
# the sleep of the settle shim: a shim that does not sleep would pass the checks above, so measure one real sleep
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 CYL_SCREENSHOT_SETTLE=1
check "(r) the settle time is really waited (1 s settle + 2 s before the screenshot)" le 3 "$elapsed"

# (r) the PNG is scaled down with sips -Z before the upload (the images go to the image repository); a failure keeps the original
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 CYL_SCREENSHOT_MAX_EDGE=640
check "(r) sips is called with the edge, the file and a temporary output" eq "$(cat "$tmp/xsips")" "-Z 640 build/screenshots/Demo-A.png --out build/screenshots/Demo-A.png.small"
check "(r) the default edge is 1000" eq "$(shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1; cut -d' ' -f2 "$tmp/xsips")" 1000
check "(r) no temporary file is left" eq "$(find "$tree/build/screenshots" -name '*.small' | wc -l | tr -d ' ')" 0
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_SIPS=fail
check "(r) sips fails: the screenshot is kept, exit 0" eq "$rc" 0
check "(r) ... the file is the complete original" test -s "$tree/build/screenshots/Demo-A.png"
check "(r) ... a warning says so" infile "$tmp/xerr" "could not scale"
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_SIPS=bad
check "(r) sips writes a file that is not a PNG: the original is kept, exit 0" eq "$rc" 0
check "(r) ... no temporary file is left" eq "$(find "$tree/build/screenshots" -name '*.small' | wc -l | tr -d ' ')" 0
check "(r) ... the file is still a complete PNG" eq "$(tail -c 8 "$tree/build/screenshots/Demo-A.png" | od -An -tx1 | tr -d ' \n')" 49454e44ae426082

# (r) hangs: every simctl call is bounded; the script ends in about the limit with exit 124, and nothing is left behind
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_HANG=bootstatus CYL_SIMCTL_TIMEOUT=2
check "(r) a hanging bootstatus: exit 124" eq "$rc" 124
check "(r) ... after about the limit" le "$elapsed" 9
check "(r) ... it shut down what it booted" eq "$(count shutdown)" 1
check "(r) ... and the hanging process is gone" eq "$(survivors)" no
shot Shutdown Demo-A CI=true X_HANG=list CYL_SIMCTL_SHORT_TIMEOUT=2
check "(r) a hanging device list in the pick on the runner: exit 124" eq "$rc" 124
check "(r) ... after about the limit" le "$elapsed" 9
check "(r) ... and the hanging process is gone" eq "$(survivors)" no
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_HANG=list CYL_SIMCTL_SHORT_TIMEOUT=2
check "(r) a hanging device list in the state check: exit 124" eq "$rc" 124
check "(r) ... after about the limit" le "$elapsed" 9
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_HANG=listchild CYL_SIMCTL_SHORT_TIMEOUT=2
check "(r) a call with a child that holds the pipe: exit 124" eq "$rc" 124
check "(r) ... after about the limit, not after the child" le "$elapsed" 9
check "(r) ... the child is gone too" eq "$(survivors)" no
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_HANG=terminate CYL_SIMCTL_TRAP_TIMEOUT=2
check "(r) a hanging terminate in the exit trap: the run still exits 0" eq "$rc" 0
check "(r) ... the screenshot is kept" test -s "$tree/build/screenshots/Demo-A.png"
check "(r) ... it ends in about the trap limit" le "$elapsed" 12
check "(r) ... it still shut the simulator down" eq "$(count shutdown)" 1
check "(r) ... the hanging process is gone" eq "$(survivors)" no
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_HANG=shutdown CYL_SIMCTL_TRAP_TIMEOUT=2
check "(r) a hanging shutdown in the exit trap: the run still exits 0" eq "$rc" 0
check "(r) ... it ends in about the trap limit" le "$elapsed" 12
check "(r) ... the hanging process is gone" eq "$(survivors)" no

# (r) the screenshot file: a killed screenshot or a file that is not a complete PNG is removed, no 0 KB file is left for the upload
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_IO=partial CYL_SIMCTL_SHORT_TIMEOUT=2
check "(r) a screenshot killed after half a PNG: exit 1" eq "$rc" 1
check "(r) ... the partial file is removed" eq "$(test -e "$tree/build/screenshots/Demo-A.png" && echo yes || echo no)" no
shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_IO=bad
check "(r) a file that is not a PNG: exit 1" eq "$rc" 1
check "(r) ... it is removed" eq "$(test -e "$tree/build/screenshots/Demo-A.png" && echo yes || echo no)" no
check "(r) ... and the message says so" infile "$tmp/xerr" "not a complete PNG"
for kind in sigonly empty; do
  shot Shutdown Demo-A CYL_SCREENSHOT_UDID=UDID-1 X_IO=$kind
  check "(r) a file of kind $kind (no IEND chunk or empty): exit 1" eq "$rc" 1
  check "(r) ... it is removed" eq "$(test -e "$tree/build/screenshots/Demo-A.png" && echo yes || echo no)" no
done

# (t) the wiring in ios.yml, read as text. The extractor strips comment lines, so a word in a comment cannot satisfy a check.
cat > "$tmp/ymlq.py" <<'PY'
import re, sys
path, kind = sys.argv[1], sys.argv[2]
lines = [l for l in open(path).read().split("\n") if not l.strip().startswith("#")]
def indent(l):
    return len(l) - len(l.lstrip())
def job(name):
    start = next((i for i, l in enumerate(lines) if l == "  " + name + ":"), None)
    if start is None:
        return []
    end = len(lines)
    for i in range(start + 1, len(lines)):
        if lines[i].strip() and indent(lines[i]) <= 2:
            end = i
            break
    return lines[start:end]
def step(block, name):
    start = next((i for i, l in enumerate(block) if l == "      - name: " + name or l == '      - name: "' + name + '"'), None)
    if start is None:
        return []
    end = len(block)
    for i in range(start + 1, len(block)):
        if block[i].startswith("      - "):
            end = i
            break
    return block[start:end]
if kind == "job":
    out = job(sys.argv[3])
elif kind == "jobhead":
    block = job(sys.argv[3])
    out = []
    for l in block:
        if l == "    steps:":
            break
        out.append(l)
elif kind == "step":
    out = step(job(sys.argv[3]), sys.argv[4])
elif kind == "steps":
    out = [l.strip()[8:] for l in job(sys.argv[3]) if l.startswith("      - name: ")]
elif kind == "all":
    out = lines
elif kind == "perms":
    out = []
    on = False
    for l in job(sys.argv[3]):
        if l == "    permissions:":
            on = True
        elif on and indent(l) == 6:
            out.append(l.strip())
        elif on:
            on = False
else:
    sys.exit(2)
for l in out:
    print(l.strip())
PY
D='$'
yq() { python3 -I "$tmp/ymlq.py" "$workflow" "$@"; }
chas() { _blk=$1; _line=$2; printf '%s\n' "$_blk" | grep -q -x -F -- "$_line"; }
csub() { _blk=$1; _tx=$2; printf '%s\n' "$_blk" | grep -q -F -- "$_tx"; }
shot_step=$(yq step examples "Screenshot")
up_step=$(yq step examples "Upload screenshot")
com_head=$(yq jobhead comment-screenshots)
com_step=$(yq step comment-screenshots "Comment the screenshot list")
FORK="github.event.pull_request.head.repo.full_name == github.repository"
DRAFT="github.event.pull_request.draft == false"
BOT_PR="github.event.pull_request.user.login != 'dependabot[bot]'"
check "(t) the job examples has the step Screenshot" test -n "$shot_step"
check "(t) the step Screenshot runs the capture script for the matrix demo" chas "$shot_step" "run: scripts/ci-example-screenshot.sh \"${D}{{ matrix.demo }}\""
check "(t) ... continue-on-error: true" chas "$shot_step" "continue-on-error: true"
check "(t) ... timeout-minutes: 8" chas "$shot_step" "timeout-minutes: 8"
check "(t) ... only for pull requests" csub "$shot_step" "github.event_name == 'pull_request'"
check "(t) ... the fork guard" csub "$shot_step" "$FORK"
check "(t) ... the draft guard" csub "$shot_step" "$DRAFT"
check "(t) ... the guard for a Dependabot pull request" csub "$shot_step" "$BOT_PR"
check "(t) ... only when changes says code" csub "$shot_step" "needs.changes.outputs.code == 'true'"
check "(t) the job examples has the step Upload screenshot" test -n "$up_step"
check "(t) the upload uses upload-artifact@v4" chas "$up_step" "uses: actions/upload-artifact@v4"
check "(t) ... overwrite: true" chas "$up_step" "overwrite: true"
check "(t) ... if-no-files-found: ignore" chas "$up_step" "if-no-files-found: ignore"
check "(t) ... continue-on-error: true" chas "$up_step" "continue-on-error: true"
check "(t) ... retention-days from the one env" chas "$up_step" "retention-days: ${D}{{ env.SCREENSHOT_RETENTION_DAYS }}"
check "(t) ... the fork guard" csub "$up_step" "$FORK"
check "(t) ... the draft guard" csub "$up_step" "$DRAFT"
check "(t) ... the guard for a Dependabot pull request" csub "$up_step" "$BOT_PR"
check "(t) ... only for pull requests" csub "$up_step" "github.event_name == 'pull_request'"
# the name and the path are derived from the scripts: the publish script lists PREFIX, the capture script writes OUT
lane=$(yq step comment-screenshots "Comment the screenshot list" | sed -n 's/^SCREENSHOT_LANE: //p')
template=$(sed -n 's/^PREFIX="\(.*\)"$/\1/p' "$script")
prefix=$(printf '%s' "$template" | sed "s/\$LANE/$lane/")
out_dir=$(sed -n 's/^OUT=\(.*\)$/\1/p' "$capture")
check "(t) the comment step names its lane" test -n "$lane"
check "(t) the publish script lists a prefix" test -n "$template"
check "(t) the upload name is the prefix the publish script lists plus the demo" chas "$up_step" "name: $prefix${D}{{ matrix.demo }}"
check "(t) the upload path is the folder the capture script writes" chas "$up_step" "path: $out_dir/*.png"
check "(t) the retention is written once in the workflow env (a number)" eq "$(grep -c '^  SCREENSHOT_RETENTION_DAYS: [0-9][0-9]*$' "$workflow")" 1
check "(t) the demos of the two steps are the same" eq "$(printf '%s\n' "$shot_step" | grep -o "matrix.demo == '[^']*'" | sort | tr '\n' ' ')" "$(printf '%s\n' "$up_step" | grep -o "matrix.demo == '[^']*'" | sort | tr '\n' ' ')"
check "(t) the capture comes after the SwiftPM products step and before the Summary" eq "$(yq steps examples | grep -n -x -e 'Each SwiftPM product alone' -e 'Screenshot' -e 'Upload screenshot' -e 'Summary' | cut -d: -f2 | tr '\n' ',')" "Each SwiftPM product alone,Screenshot,Upload screenshot,Summary,"
check "(t) every captured demo is in the matrix of the job" eq "$(printf '%s\n' "$shot_step" | grep -o "matrix.demo == '[^']*'" | sed "s/.*'\(.*\)'/\1/" | while read -r d; do yq job examples | grep -c -x -- "- $d"; done | tr '\n' ' ')" "1 1 "
# the comment job
check "(t) the comment job exists" test -n "$com_head"
check "(t) needs exactly changes and examples" chas "$com_head" "needs: [changes, examples]"
check "(t) continue-on-error: true" chas "$com_head" "continue-on-error: true"
check "(t) not on a cancelled run" csub "$com_head" "!cancelled()"
check "(t) the fork guard" csub "$com_head" "$FORK"
check "(t) the draft guard" csub "$com_head" "$DRAFT"
check "(t) the guard for a Dependabot pull request" csub "$com_head" "$BOT_PR"
check "(t) only when changes says code" csub "$com_head" "needs.changes.outputs.code == 'true'"
check "(t) permissions: exactly actions read, contents read, pull-requests write" eq "$(yq perms comment-screenshots | sort | tr '\n' ',')" "actions: read,contents: read,pull-requests: write,"
check "(t) no contents: write anywhere in the job" eq "$(yq job comment-screenshots | grep -c 'contents: write')" 0
check "(t) the step runs the publish script" chas "$com_step" "run: bash scripts/ci-publish-screenshots.sh"
check "(t) env PR_NUMBER" chas "$com_step" "PR_NUMBER: ${D}{{ github.event.pull_request.number }}"
check "(t) env HEAD_SHA" chas "$com_step" "HEAD_SHA: ${D}{{ github.event.pull_request.head.sha }}"
check "(t) env SCREENSHOT_LANE" chas "$com_step" "SCREENSHOT_LANE: ios"
check "(t) env GH_TOKEN" chas "$com_step" "GH_TOKEN: ${D}{{ github.token }}"
check "(t) the checkout does not keep the token" csub "$(yq step comment-screenshots "uses: actions/checkout@v4")$(yq job comment-screenshots)" "persist-credentials: false"
check "(t) the secret SWIFT_MIRROR_TOKEN is used exactly once in ios.yml (comments excluded)" eq "$(yq all | grep -c 'secrets.SWIFT_MIRROR_TOKEN')" 1
check "(t) ... in the env of the step that runs the script" chas "$com_step" "IMAGE_REPO_TOKEN: ${D}{{ secrets.SWIFT_MIRROR_TOKEN }}"
check "(t) ... not in the job examples" eq "$(yq job examples | grep -c 'secrets\.')" 0
check "(t) the secret is not read in a run: line or an argument" eq "$(yq all | grep 'SWIFT_MIRROR_TOKEN' | grep -c 'run:')" 0
check "(t) the step passes the directory of the downloaded screenshots" chas "$com_step" "SCREENSHOT_DIR: screenshots"
dl_step=$(yq step comment-screenshots "Download the screenshots")
check "(t) the download step uses download-artifact@v4" chas "$dl_step" "uses: actions/download-artifact@v4"
check "(t) ... for the pattern of the files the publish script lists" chas "$dl_step" "pattern: ${prefix}*"
check "(t) ... into the directory the publish step reads" chas "$dl_step" "path: screenshots"
check "(t) ... merged into one directory" chas "$dl_step" "merge-multiple: true"
check "(t) ... and a failed download does not fail the job" chas "$dl_step" "continue-on-error: true"
check "(t) the download comes before the publish step" eq "$(yq steps comment-screenshots | grep -n -x -e 'Download the screenshots' -e 'Comment the screenshot list' | cut -d: -f2 | tr '\n' ',')" "Download the screenshots,Comment the screenshot list,"
check "(t) the script the job runs exists and is the one tested" eq "$(test -f "$real/scripts/ci-publish-screenshots.sh" && echo yes)" yes
check "(t) the offline test runs in a job of ios.yml" eq "$(grep -c 'run: sh scripts/test-ci-publish-screenshots.sh' "$workflow")" 1

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
