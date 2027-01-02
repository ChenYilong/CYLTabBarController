#!/bin/sh
# Usage: sh scripts/test-ci-screenshot-comment.sh
# [EN] Runs scripts/ci-screenshot-comment.sh with a stand-in `gh` and a local bare repository as the image repository
#      (no network). [CN] 用假 gh 与本地裸仓库（代替图片仓库）运行截图脚本（不联网）。
set -eu
cd "$(dirname "$0")/.."
ROOT=$PWD
SCRIPT="$ROOT/scripts/ci-screenshot-comment.sh"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/cyl-comment.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
REAL_GIT=$(command -v git)
export REAL_GIT WORK
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t \
  GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
export GITHUB_REPOSITORY=o/r GITHUB_RUN_ID=5 GITHUB_RUN_ATTEMPT=1 GITHUB_SERVER_URL=https://github.com PR_NUMBER=7 HEAD_SHA=abc123
export GITHUB_OUTPUT="$WORK/output" FAKE_LOG="$WORK/gh.log"
ASSETS=CYLTabBarController/docs/assets

mkdir "$WORK/bin"
cat > "$WORK/bin/gh" <<'GH'
#!/bin/sh
case "$*" in
  *"/pulls/7/files"*) printf '%s\n' "$FAKE_FILES" ;;
  *"--method PATCH"*) echo "PATCH $*" >> "$FAKE_LOG" ;;
  *"--method POST"*) echo "POST $*" >> "$FAKE_LOG" ;;
  *"/issues/7/comments"*) [ -z "$FAKE_IDS" ] || printf '%s\n' "$FAKE_IDS" ;;
  *) echo "unexpected gh $*" >&2; exit 1 ;;
esac
GH
chmod +x "$WORK/bin/gh"
PATH="$WORK/bin:$PATH"

fail() { echo "FAIL $1"; exit 1; }

# Usage: filter <name> <changed files> <expected needed>
filter() {
  : > "$GITHUB_OUTPUT"
  FAKE_FILES=$2 sh "$SCRIPT" needed > /dev/null
  [ "$(cat "$GITHUB_OUTPUT")" = "needed=$3" ] || fail "$1"
  echo "ok $1"
}
filter "library source" "CYLTabBarController/CYLTabBarController/Foo.m" true
filter "example source" "Example-Swift/Demo/A.swift" true
filter "CrossPlatform source" "CrossPlatform/harmonyos-cyltabbar/cyltabbar/src/A.ets" true
filter "documents, tests, workflows" "Example/README.md
Example/ExampleTests/A.swift
CYLTabBarControllerTests/A.m
Example-Shared/TestSupport/A.swift
.github/workflows/ios.yml" false

# The stand-in image repository, with one unrelated image.
git init -q --bare "$WORK/images.git"
git -C "$WORK/images.git" symbolic-ref HEAD refs/heads/master
git -C "$WORK/images.git" config uploadpack.allowFilter true
git clone -q "$WORK/images.git" "$WORK/seed" 2> /dev/null
mkdir -p "$WORK/seed/$ASSETS"
echo keep > "$WORK/seed/$ASSETS/other.png"
git -C "$WORK/seed" add -A
git -C "$WORK/seed" commit -q -m seed
git -C "$WORK/seed" push -q origin HEAD:master
export IMAGE_REPO_URL="file://$WORK/images.git"

mkdir -p "$WORK/shots/app" "$WORK/shots/gif"
echo one > "$WORK/shots/app/01.png"
echo two > "$WORK/shots/gif/01.png"

count() { git -C "$WORK/images.git" rev-list --count master; }
show() { git -C "$WORK/images.git" show "master:$ASSETS/$1"; }
# Usage: run_push <run id>: a run has its own id, so its files have their own names.
run_push() {
  : > "$GITHUB_OUTPUT"
  GITHUB_RUN_ID=$1 IMAGE_REPO_TOKEN=secret-value sh "$SCRIPT" push "$WORK/shots" > "$WORK/push.log" 2>&1
  RC=$?
  if grep -qF secret-value "$WORK/push.log" "$GITHUB_OUTPUT"; then fail "token in output"; fi
  return $RC
}

run_push 5 || { cat "$WORK/push.log"; fail "first push"; }
[ "$(count)" = 2 ] && [ "$(show ci-pr-7-5-1-app-01.png)" = one ] && [ "$(show ci-pr-7-5-1-gif-01.png)" = two ] \
  && [ "$(show other.png)" = keep ] || fail "first push"
[ "$(cat "$GITHUB_OUTPUT")" = "sha=$(git -C "$WORK/images.git" rev-parse master)" ] || fail "sha output"
echo "ok first run adds one commit with its own names, keeps other files"

# The same run and attempt again: the names exist, so nothing is overwritten and nothing is pushed.
if run_push 5; then fail "same attempt"; fi
grep -qF 'already exists' "$WORK/push.log" && [ "$(count)" = 2 ] || fail "same attempt"
echo "ok a name is never overwritten"

echo three > "$WORK/shots/gif/01.png"
run_push 6 || fail "next run"
[ "$(count)" = 3 ] && [ "$(show ci-pr-7-6-1-gif-01.png)" = three ] && [ "$(show ci-pr-7-5-1-gif-01.png)" = two ] || fail "next run"
echo "ok a later run adds its own names and keeps the earlier ones"

# Another run pushes first: a fake git commits to the remote just before the first push.
mkdir "$WORK/race"
cat > "$WORK/race/git" <<'GIT'
#!/bin/sh
case " $* " in
  *" push -q origin HEAD:master "*)
    if [ ! -e "$WORK/raced" ]; then
      : > "$WORK/raced"
      "$REAL_GIT" -C "$WORK/seed" pull -q origin master
      "$REAL_GIT" -C "$WORK/seed" commit -q --allow-empty -m other
      "$REAL_GIT" -C "$WORK/seed" push -q origin HEAD:master
    fi ;;
esac
exec "$REAL_GIT" "$@"
GIT
chmod +x "$WORK/race/git"
echo four > "$WORK/shots/gif/01.png"
(PATH="$WORK/race:$PATH"; run_push 7) || { cat "$WORK/push.log"; fail "race"; }
[ -e "$WORK/raced" ] && [ "$(count)" = 5 ] && [ "$(show ci-pr-7-7-1-gif-01.png)" = four ] || fail "race"
echo "ok a lost race is retried without force"

printf '#!/bin/sh\necho try >> "%s/tries"\nexit 1\n' "$WORK" > "$WORK/images.git/hooks/pre-receive"
chmod +x "$WORK/images.git/hooks/pre-receive"
echo five > "$WORK/shots/gif/01.png"
if run_push 8; then fail "refusal"; fi
grep -qF 'refused the push' "$WORK/push.log" && [ "$(wc -l < "$WORK/tries" | tr -d ' ')" = 1 ] && [ "$(count)" = 5 ] \
  || fail "refusal"
echo "ok a refused push stops after one try"

if grep -qF secret-value "$WORK/push.log" "$GITHUB_OUTPUT"; then fail "token in output"; fi
if IMAGE_REPO_TOKEN='' sh "$SCRIPT" push "$WORK/shots" > /dev/null 2>&1; then fail "empty token"; fi
echo "ok the token is not printed; an empty one stops"

: > "$FAKE_LOG"
FAKE_IDS="" sh "$SCRIPT" comment "$WORK/shots" f00d > /dev/null
grep -q '^POST ' "$FAKE_LOG" || fail "create"
grep -qF '<!-- cyl-example-screenshots -->' "$FAKE_LOG" || fail "marker"
grep -qF "https://raw.githubusercontent.com/ChenYilong/ChenYilong/f00d/$ASSETS/ci-pr-7-5-1-app-01.png" "$FAKE_LOG" || fail "url"
grep -qF 'pinned to commit f00d' "$FAKE_LOG" || fail "footer"
: > "$FAKE_LOG"
FAKE_IDS="11
12" sh "$SCRIPT" comment "$WORK/shots" f00d > /dev/null
[ "$(grep -c '^PATCH ' "$FAKE_LOG")" = 1 ] || fail "update"
grep -qF 'issues/comments/11 ' "$FAKE_LOG" || fail "update id"
echo "ok one marked comment is created, then updated"

mkdir "$WORK/unsafe"
printf image > "$WORK/unsafe/<img>.png"
: > "$FAKE_LOG"
FAKE_IDS="" sh "$SCRIPT" comment "$WORK/unsafe" f00d > /dev/null
if ! grep -qF '<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/f00d/CYLTabBarController/docs/assets/ci-pr-7-5-1-%3Cimg%3E.png" width="180" alt="_img_"><br>_img_</td>' "$FAKE_LOG"; then
  fail "encoded artifact URL with sanitized label"
fi
echo "ok image URLs are encoded and labels stay sanitized"
