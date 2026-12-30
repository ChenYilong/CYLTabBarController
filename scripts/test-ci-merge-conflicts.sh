#!/bin/bash
# Run: bash scripts/test-ci-merge-conflicts.sh
#
# [EN] Offline test of scripts/ci-merge-conflicts.sh (the "Merge conflicts" gate of ios.yml) in throw-away repositories: a bare `origin`
#      and a clone that plays the pull request head. Cases: clean merge; conflict (the file is listed); a base that moved on after a clean
#      run (the re-run sees it); head already up to date; no base given; base not fetched; unrelated histories. After every run the
#      checkout must be as it was (same HEAD, clean tree, no pending merge). It needs no network and no GitHub.
# [CN] 在一次性仓库中离线测试 scripts/ci-merge-conflicts.sh（ios.yml 的 "Merge conflicts" 门禁）：一个裸仓库 `origin` 和一个扮演 PR head 的
#      克隆。用例：干净合并；冲突（列出文件）；干净运行之后基准分支前进（重新运行能看到）；head 已是最新；未给基准分支；基准分支未取到；
#      历史不相关。每次运行后检出目录必须保持原样（HEAD 不变、工作区干净、没有进行中的合并）。不需要网络，也不需要 GitHub。
set -u
SRC="$(cd "$(dirname "$0")" && pwd)"
T="$(mktemp -d "${TMPDIR:-/tmp}/cyl-merge-test.XXXXXX")"
trap 'rm -rf "$T"' EXIT
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }
G() { git -c user.name=t -c user.email=t@localhost -c init.defaultBranch=master -c commit.gpgsign=false "$@"; }

# [EN] origin: master holds a.txt (three lines) and b.txt. [CN] origin：master 有 a.txt（三行）和 b.txt。
G init -q --bare "$T/origin.git" || exit 1
G clone -q "$T/origin.git" "$T/seed" 2> /dev/null || exit 1
(
    cd "$T/seed" || exit 1
    printf 'one\ntwo\nthree\n' > a.txt
    printf 'b\n' > b.txt
    G add . && G commit -q -m seed && G push -q origin HEAD:master
) || { echo "fixture setup failed"; exit 1; }

# [EN] A fresh pull request head: a clone of origin with a branch `pr`. [CN] 新的 PR head：origin 的克隆加分支 `pr`。
newhead() { # directory
    rm -rf "$1"
    G clone -q "$T/origin.git" "$1" 2> /dev/null && G -C "$1" checkout -q -b pr
}
# [EN] A commit on the base branch, pushed to origin from the seed clone. [CN] 在基准分支上提交并从 seed 推送到 origin。
base_commit() { # file content message
    (cd "$T/seed" && printf '%s\n' "$2" > "$1" && G add . && G commit -q -m "$3" && G push -q origin HEAD:master)
}
head_commit() { # directory file content
    (cd "$1" && printf '%s\n' "$3" > "$2" && G add . && G commit -q -m "head $2")
}
# [EN] Run the gate in a checkout; sets $rc and $out, and checks that the checkout was left as it was. [CN] 在检出目录中运行门禁；设置 $rc 与 $out，并检查检出目录保持原样。
run() { # name directory [args...]
    local name="$1" dir="$2" before after
    shift 2
    before="$(G -C "$dir" rev-parse HEAD)"
    out="$(cd "$dir" && bash "$SRC/ci-merge-conflicts.sh" "$@" 2>&1)"
    rc=$?
    after="$(G -C "$dir" rev-parse HEAD)"
    [[ "$before" = "$after" ]] || bad "$name: HEAD moved"
    [[ -z "$(G -C "$dir" status --porcelain)" ]] || bad "$name: the tree is not clean afterwards"
    [[ ! -e "$dir/.git/MERGE_HEAD" ]] || bad "$name: a merge is still pending"
}

# 1. Clean: the base changes b.txt, the head changes a.txt. 干净：基准改 b.txt，head 改 a.txt。
newhead "$T/h1" || exit 1
base_commit b.txt "b moved" "base: b.txt"
G -C "$T/h1" fetch -q origin
head_commit "$T/h1" a.txt "head change"
run "clean" "$T/h1" master
if [[ $rc -eq 0 ]]; then ok; else bad "clean merge: exit $rc, want 0: $out"; fi
BASE_REF=master run "clean, BASE_REF" "$T/h1"
if [[ $rc -eq 0 ]]; then ok; else bad "clean merge through BASE_REF: exit $rc, want 0"; fi

# 2. Conflict: both change line 2 of a.txt. 冲突：双方都改 a.txt 的第二行。
newhead "$T/h2" || exit 1
head_commit "$T/h2" a.txt "head line"
base_commit a.txt "base line" "base: a.txt"
G -C "$T/h2" fetch -q origin
run "conflict" "$T/h2" master
if [[ $rc -eq 1 ]]; then ok; else bad "conflict: exit $rc, want 1"; fi
if grep -q '^::error::Cannot merge master into this pull request head' <<< "$out"; then ok; else bad "conflict: no ::error:: line: $out"; fi
if grep -q '^  a.txt$' <<< "$out"; then ok; else bad "conflict: a.txt not listed: $out"; fi
if grep -q 'b.txt' <<< "$out"; then bad "conflict: lists a file without a conflict"; else ok; fi

# 3. The base moves on after a clean run: the re-run sees it. 干净运行之后基准分支前进：重新运行能看到。
newhead "$T/h3" || exit 1
head_commit "$T/h3" b.txt "head b"
run "before the base moves" "$T/h3" master
if [[ $rc -eq 0 ]]; then ok; else bad "base not moved yet: exit $rc, want 0"; fi
base_commit b.txt "base b, later" "base: b.txt again"
G -C "$T/h3" fetch -q origin
run "after the base moves" "$T/h3" master
if [[ $rc -eq 1 ]] && grep -q '^  b.txt$' <<< "$out"; then ok; else bad "base moved: exit $rc, want 1 listing b.txt: $out"; fi

# 4. The head already contains the base. head 已包含基准分支。
newhead "$T/h4" || exit 1
run "up to date" "$T/h4" master
if [[ $rc -eq 0 ]]; then ok; else bad "up to date: exit $rc, want 0: $out"; fi

# 5. No base given, and a base that was not fetched: exit 2, never a pass. 未给基准分支、基准分支未取到：退出码 2，绝不算通过。
run "no base" "$T/h4"
if [[ $rc -eq 2 ]] && grep -q '^::error::' <<< "$out"; then ok; else bad "no base: exit $rc, want 2 with ::error::"; fi
run "missing base" "$T/h4" no-such-branch
if [[ $rc -eq 2 ]] && grep -q 'origin/no-such-branch not found' <<< "$out"; then ok; else bad "missing base: exit $rc, want 2: $out"; fi

# 6. Unrelated histories: no conflicting file, still exit 1. 历史不相关：没有冲突文件，仍然退出码 1。
newhead "$T/h6" || exit 1
(cd "$T/h6" && G checkout -q --orphan lone && G rm -q -rf . && printf 'x\n' > x.txt && G add . && G commit -q -m lone)
run "unrelated" "$T/h6" master
if [[ $rc -eq 1 ]] && grep -q '^::error::' <<< "$out"; then ok; else bad "unrelated histories: exit $rc, want 1 with ::error::: $out"; fi

echo "$pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
