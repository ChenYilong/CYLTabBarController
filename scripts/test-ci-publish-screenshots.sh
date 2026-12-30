#!/bin/sh
# Offline test of scripts/ci-publish-screenshots.sh (docs/instructions/ci-cd.md, rule 25). Needs git and bash only: a local bare
# repository stands in for GitHub (git's insteadOf maps the script's HTTPS remote to it) and a fake `gh` on PATH records its calls.
# Run: sh scripts/test-ci-publish-screenshots.sh
# Another script can be tested with CI_PUBLISH_SCRIPT=<path>, another bash with BASH_BIN=<path> (the bash 4 the old version needs).
# [CN] 离线测试 scripts/ci-publish-screenshots.sh（docs/instructions/ci-cd.md，规则 25）。只需要 git 和 bash：本地裸仓库代替 GitHub
#      （git 的 insteadOf 把脚本的 HTTPS 远端映射到它），PATH 上的假 `gh` 记录调用。运行：sh scripts/test-ci-publish-screenshots.sh
#      用 CI_PUBLISH_SCRIPT=<路径> 可测试另一个脚本，用 BASH_BIN=<路径> 可换 bash（旧版本需要 bash 4）。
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

# [EN] Git as the script sees it: no global or system configuration of this machine (hooks, signing), and the remote redirected.
# [CN] 脚本看到的 git：不使用本机的全局或系统配置（hooks、签名），并重定向远端。
export GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL="$tmp/gitconfig"
git config --global user.name tester
git config --global user.email tester@example.com
git config --global url."file://$tmp/remotes/".insteadOf "https://x-access-token:fake@github.com/"
git config --global init.defaultBranch main

# [EN] The fake gh: `api <endpoint> [-X METHOD] [-f body=TEXT] [--paginate] [--jq FILTER]`. A GET lists the ids of the comments whose body
#      starts with the marker (the filter is ignored), or fails when GH_FAIL_LIST=1; a call with -f and no -X is a POST, as in gh, and adds a comment;
#      a PATCH replaces one. Every call is logged.
# [CN] 假 gh：`api <endpoint> [-X METHOD] [-f body=TEXT] [--paginate] [--jq FILTER]`。GET 列出正文以标记开头的评论 id（忽略过滤器），或在 GH_FAIL_LIST=1 时失败；
#      POST 新增评论；PATCH 替换评论。每次调用都会记录。
mkdir -p "$tmp/bin" "$tmp/remotes/octo"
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
case "$method" in
  GET)
    if [ "${GH_FAIL_LIST:-}" = 1 ]; then echo "simulated comment listing failure" >&2; exit 1; fi
    for f in "$GH_STATE"/comments/*; do
      [ -f "$f" ] || continue
      if [ "$(head -n 1 "$f")" = "$marker" ] && [ "$(cat "$GH_STATE/pr-of-$(basename "$f")")" = "$issue" ]; then basename "$f"; fi
    done ;;
  POST)
    id=$(($(find "$GH_STATE/comments" -type f | wc -l) + 1))
    printf '%s' "$body" > "$GH_STATE/comments/$id"
    echo "$issue" > "$GH_STATE/pr-of-$id"
    echo "{}" ;;
  PATCH)
    printf '%s' "$body" > "$GH_STATE/comments/${endpoint##*/}"
    echo "{}" ;;
esac
FAKE
chmod +x "$tmp/bin/gh"

new_remote() { git init -q --bare "$tmp/remotes/octo/$1.git"; }
# run <repo> <pr number or empty> <run id> <screenshot folder>: runs the script, keeps its output in $tmp/out and $tmp/err, sets $rc.
run() {
  GH_STATE="$tmp/state-$1" PATH="$tmp/bin:$PATH" GITHUB_TOKEN=fake GH_TOKEN=fake GITHUB_REPOSITORY="octo/$1" \
    GITHUB_RUN_ID=$3 GITHUB_SERVER_URL=https://github.com GITHUB_STEP_SUMMARY="$tmp/summary-$1" PR_NUMBER=$2 \
    HEAD_SHA=0123456789abcdef0123456789abcdef01234567 GITHUB_REF_NAME=feature/x CI_SCREENSHOTS_RETRY_SLEEP=0 \
    EXPECTED_SCREENSHOTS=${5:-} GH_FAIL_LIST=${6:-} "$bash_bin" "$script" "$4" > "$tmp/out" 2> "$tmp/err"
  rc=$?
}
head_of() { git --git-dir="$tmp/remotes/octo/$1.git" rev-parse --verify -q refs/heads/ci-screenshots; }
files_of() { git --git-dir="$tmp/remotes/octo/$1.git" ls-tree -r --name-only refs/heads/ci-screenshots | tr '\n' ' '; }
log_count() { n=$(grep -c "^$2 " "$tmp/state-$1/log" 2> /dev/null); echo "${n:-0}"; }
comment_files() { find "$tmp/state-$1/comments" -type f 2> /dev/null | wc -l | tr -d ' '; }
# Every image link of a comment must be https://raw.githubusercontent.com/<repo>/<40 hex>/<folder>/<name>.png, with nothing else in it.
links_ok() {
  body=$(cat "$tmp/state-$1/comments/$2")
  n=$(printf '%s' "$body" | grep -o 'src="[^"]*"' | wc -l | tr -d ' ')
  [ "$n" -gt 0 ] || return 1
  m=$(printf '%s' "$body" | grep -o -E "src=\"https://raw\.githubusercontent\.com/octo/$1/[0-9a-f]{40}/$3/[A-Za-z0-9._/-]+\.png\"" | wc -l | tr -d ' ')
  [ "$m" -eq "$n" ]
}
comment_sha() { sed -n 's|.*raw.githubusercontent.com/octo/'"$1"'/\([0-9a-f]\{40\}\)/.*|\1|p' "$tmp/state-$1/comments/$2" | sort -u; }

mkdir -p "$tmp/shots/nested" "$tmp/shots/other" "$tmp/empty"
printf 'one' > "$tmp/shots/a.png"
printf 'two' > "$tmp/shots/nested/b.png"
printf 'four' > "$tmp/shots/other/b.png"

# (a) first run: the orphan branch with a README, the images in pr-7/, one new comment
new_remote repo
run repo 7 1001 "$tmp/shots"
check "(a) exits 0" [ "$rc" -eq 0 ]
head_a=$(head_of repo)
check "(a) the branch exists" [ -n "$head_a" ]
check "(a) README and same-named files in both nested folders" [ "$(files_of repo)" = "README.md pr-7/a.png pr-7/nested/b.png pr-7/other/b.png " ]
check "(a) the branch is an orphan" [ "$(git --git-dir="$tmp/remotes/octo/repo.git" rev-list --count refs/heads/ci-screenshots)" = 1 ]
check "(a) one comment created" [ "$(log_count repo POST)" = 1 ]
check "(a) the image links are well formed" links_ok repo 1 pr-7
check "(a) the links name the pushed commit" [ "$(comment_sha repo 1)" = "$head_a" ]
check "(a) the comment starts with the marker" [ "$(head -n 1 "$tmp/state-repo/comments/1")" = "<!-- cyl-example-screenshots -->" ]
check "(a) the job summary holds the images" grep -q 'raw.githubusercontent.com' "$tmp/summary-repo"

# (b) rerun with the same screenshots: "nothing to commit" must not reach the links; the comment is updated, not duplicated
run repo 7 1002 "$tmp/shots"
check "(b) exits 0" [ "$rc" -eq 0 ]
check "(b) no new commit" [ "$(head_of repo)" = "$head_a" ]
check "(b) the image links are well formed" links_ok repo 1 pr-7
check "(b) the links name the branch head" [ "$(comment_sha repo 1)" = "$head_a" ]
check "(b) no git message in the comment" sh -c "! grep -q -i 'nothing to commit' '$tmp/state-repo/comments/1'"
check "(b) still one comment, updated in place" [ "$(comment_files repo)" = 1 ]
check "(b) one PATCH" [ "$(log_count repo PATCH)" = 1 ]

# (c) changed screenshots: a changed, nested/b removed, c added; a new commit; the same comment updated
printf 'one changed' > "$tmp/shots/a.png"
rm -rf "$tmp/shots/nested"
printf 'three' > "$tmp/shots/c.png"
run repo 7 1003 "$tmp/shots"
head_c=$(head_of repo)
check "(c) exits 0" [ "$rc" -eq 0 ]
check "(c) a new commit" [ "$head_c" != "$head_a" ]
check "(c) the branch has a head" [ -n "$head_c" ]
check "(c) nested b is gone, other/b and c are there" [ "$(files_of repo)" = "README.md pr-7/a.png pr-7/c.png pr-7/other/b.png " ]
check "(c) the image links are well formed" links_ok repo 1 pr-7
check "(c) the links name the new commit" [ "$(comment_sha repo 1)" = "$head_c" ]
check "(c) still one comment" [ "$(comment_files repo)" = 1 ]
check "(c) two PATCH calls in all" [ "$(log_count repo PATCH)" = 2 ]
check "(c) one POST in all" [ "$(log_count repo POST)" = 1 ]

# (g) another pull request: its own folder and its own comment, pr-7 untouched
run repo 8 1004 "$tmp/shots"
check "(g) exits 0" [ "$rc" -eq 0 ]
check "(g) both folders on the branch" [ "$(files_of repo)" = "README.md pr-7/a.png pr-7/c.png pr-7/other/b.png pr-8/a.png pr-8/c.png pr-8/other/b.png " ]
check "(g) a second comment" [ "$(comment_files repo)" = 2 ]

# (d) no screenshot at all: nothing pushed, no comment call, a note in the summary
head_g=$(head_of repo)
posts=$(log_count repo POST)
patches=$(log_count repo PATCH)
run repo 7 1005 "$tmp/empty"
check "(d) exits 0" [ "$rc" -eq 0 ]
check "(d) the branch is unchanged" [ "$(head_of repo)" = "$head_g" ]
check "(d) no new POST" [ "$(log_count repo POST)" = "$posts" ]
check "(d) no new PATCH" [ "$(log_count repo PATCH)" = "$patches" ]
check "(d) the summary says so" grep -q 'No screenshot was produced' "$tmp/summary-repo"

# (e) a token that cannot push (a pull request from a fork): exit 0, only links the artifact files, no comment
new_remote ro
mkdir -p "$tmp/remotes/octo/ro.git/hooks"
printf '#!/bin/sh\necho "remote: read-only token" >&2\nexit 1\n' > "$tmp/remotes/octo/ro.git/hooks/pre-receive"
chmod +x "$tmp/remotes/octo/ro.git/hooks/pre-receive"
run ro 9 2001 "$tmp/shots"
check "(e) exits 0" [ "$rc" -eq 0 ]
check "(e) nothing on the branch" [ -z "$(head_of ro)" ]
check "(e) no POST" [ "$(log_count ro POST)" = 0 ]
check "(e) no PATCH" [ "$(log_count ro PATCH)" = 0 ]
check "(e) the summary links the artifact files" grep -q 'example-screenshot-' "$tmp/summary-ro"
check "(e) a warning, not a failure" grep -q 'warning' "$tmp/err"

# (h) unsafe names and paths containing a .git component are skipped
printf 'x' > "$tmp/shots/bad name.png"
mkdir -p "$tmp/shots/.git"
printf 'x' > "$tmp/shots/.git/hidden.png"
run repo 10 1006 "$tmp/shots"
check "(h) unsafe names and .git paths are skipped" [ "$(files_of repo)" = "README.md pr-10/a.png pr-10/c.png pr-10/other/b.png pr-7/a.png pr-7/c.png pr-7/other/b.png pr-8/a.png pr-8/c.png pr-8/other/b.png " ]

# (i) a failed comment listing must not create a duplicate
posts=$(log_count repo POST)
patches=$(log_count repo PATCH)
run repo 7 1007 "$tmp/shots" "" 1
check "(i) exits 0" [ "$rc" -eq 0 ]
check "(i) no duplicate comment on a listing failure" [ "$(log_count repo POST)" = "$posts" ]
check "(i) no update when the listing fails" [ "$(log_count repo PATCH)" = "$patches" ]
check "(i) listing failure is a warning" grep -q 'could not list the comments' "$tmp/err"

# (j) an incomplete capture preserves the last complete published set and comment
mkdir -p "$tmp/expected"
printf 'first' > "$tmp/expected/first.png"
printf 'second' > "$tmp/expected/second.png"
new_remote partial
expected_screenshots='first.png
second.png'
run partial 11 3001 "$tmp/expected" "$expected_screenshots"
check "(j) complete expected set is published" [ "$(files_of partial)" = "README.md pr-11/first.png pr-11/second.png " ]
partial_head=$(head_of partial)
cp "$tmp/state-partial/comments/1" "$tmp/complete-comment"
rm "$tmp/expected/second.png"
run partial 11 3002 "$tmp/expected" "$expected_screenshots"
check "(j) exits 0 for an incomplete set" [ "$rc" -eq 0 ]
check "(j) incomplete set leaves branch unchanged" [ "$(head_of partial)" = "$partial_head" ]
check "(j) incomplete set preserves all screenshots" [ "$(files_of partial)" = "README.md pr-11/first.png pr-11/second.png " ]
check "(j) incomplete set leaves the comment unchanged" cmp -s "$tmp/complete-comment" "$tmp/state-partial/comments/1"
check "(j) incomplete set does not comment" [ "$(log_count partial POST)" = 1 ]
check "(j) incomplete set warns" grep -q 'left unchanged' "$tmp/err"
check "(j) summary names the missing screenshot" grep -q 'second.png' "$tmp/summary-partial"

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
