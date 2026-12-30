#!/bin/bash
# Run: bash scripts/test-ci-merge-conflicts.sh        (WORKFLOW=<file> to test a copy of ios.yml, for example a mutated one)
#
# [EN] Offline test of the "Merge conflicts" gate of ios.yml. The gate's commands are inline in the step "Merge the base branch into the pull
#      request head"; this test takes that step's `run:` block out of the workflow file (awk, by the step name; the block is indented by 10 spaces)
#      and runs it, as GitHub does, with `bash -eo pipefail` and BASE_REF set, in throw-away repositories: a bare `origin` and clones that play the
#      pull request head (detached HEAD, as the checkout of a head sha is). No fixture has a scripts/ folder: the gate must work for a head cut
#      before it existed. Cases: clean merge; conflict (only the conflicting file is listed, a file that merged cleanly is not); a base that moved
#      on after a clean run; head already up to date; head strictly behind the base (a fast-forward must not move HEAD); no base given; a base
#      that exists on origin but was not fetched; a base nowhere; unrelated histories; a merge in progress and a modified tracked file (refused,
#      nothing of the user's is lost). After a run that is not refused the checkout must be as it was (same HEAD, clean tree, no pending merge).
# [CN] 离线测试 ios.yml 的 "Merge conflicts" 门禁。门禁命令内联在步骤 "Merge the base branch into the pull request head" 中；本测试用 awk 按步骤名称
#      取出该步骤的 `run:` 块（缩进 10 个空格），像 GitHub 一样用 `bash -eo pipefail` 并设置 BASE_REF，在一次性仓库中运行：裸仓库 `origin`，以及扮演
#      PR head 的克隆（分离 HEAD，与按 sha 检出一致）。所有夹具都没有 scripts/ 目录：门禁必须能用于在它出现之前切出的 head。
#      用例：干净合并；冲突（只列出冲突文件，不列出已干净合并的文件）；干净运行后基准分支前进；head 已是最新；head 严格落后于基准分支（快进不得移动
#      HEAD）；未给基准分支；基准分支在 origin 上存在但未取到；基准分支哪里都没有；历史不相关；进行中的合并与已修改的已跟踪文件（拒绝，不丢用户的东西）。
#      未被拒绝的运行结束后，检出目录必须保持原样（HEAD 不变、工作区干净、没有进行中的合并）。
set -u
SRC="$(cd "$(dirname "$0")/.." && pwd)"
WORKFLOW="${WORKFLOW:-$SRC/.github/workflows/ios.yml}"
STEP="Merge the base branch into the pull request head"
T="$(mktemp -d "${TMPDIR:-/tmp}/cyl-merge-test.XXXXXX")"
trap 'rm -rf "$T"' EXIT
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }
G() { git -c user.name=t -c user.email=t@localhost -c init.defaultBranch=master -c commit.gpgsign=false "$@"; }

# [EN] The step's run block, without its indentation. [CN] 步骤的 run 块，去掉缩进。
awk -v name="      - name: $STEP" '
  $0 == name { on = 1; next }
  on && $0 == "        run: |" { inrun = 1; next }
  inrun { if ($0 ~ /^          / || $0 == "") { sub(/^          /, ""); print } else exit }
' "$WORKFLOW" > "$T/gate.sh"
if [[ ! -s "$T/gate.sh" ]]; then echo "FAIL: no run block for the step '$STEP' in $WORKFLOW"; exit 1; fi

# [EN] origin: master holds a.txt (three lines) and b.txt. [CN] origin：master 有 a.txt（三行）和 b.txt。
G init -q --bare "$T/origin.git" || exit 1
G clone -q "$T/origin.git" "$T/seed" 2> /dev/null || exit 1
(
    cd "$T/seed" || exit 1
    printf 'one\ntwo\nthree\n' > a.txt
    printf 'b\n' > b.txt
    G add . && G commit -q -m seed && G push -q origin HEAD:master
) || { echo "fixture setup failed"; exit 1; }

# [EN] A fresh pull request head: a clone of origin, detached at master, as the CI checkout is. [CN] 新的 PR head：origin 的克隆，分离在 master，与 CI 检出一致。
newhead() { # directory
    rm -rf "$1"
    G clone -q "$T/origin.git" "$1" 2> /dev/null && G -C "$1" checkout -q --detach
}
# [EN] One commit on the base branch (several files: file content pairs), pushed to origin from the seed clone. [CN] 在基准分支上提交（可含多个文件：文件 内容 成对），从 seed 推送到 origin。
base_commit() { # message file content [file content ...]
    local msg="$1"
    shift
    (
        cd "$T/seed" || exit 1
        while [[ $# -ge 2 ]]; do printf '%s\n' "$2" > "$1"; shift 2; done
        G add . && G commit -q -m "$msg" && G push -q origin HEAD:master
    )
}
head_commit() { # directory file content
    (cd "$1" && printf '%s\n' "$3" > "$2" && G add . && G commit -q -m "head $2")
}
# [EN] Run the gate block in a checkout; sets $rc and $out. $3 is BASE_REF, empty = unset. The checkout must be left as it was. [CN] 在检出目录中运行门禁块；设置 $rc 与 $out；$3 为 BASE_REF，空表示不设置；检出目录必须保持原样。
run() { # name directory base_ref
    local name="$1" dir="$2" base="${3:-}" before after
    before="$(G -C "$dir" rev-parse HEAD)"
    if [[ -n "$base" ]]; then
        out="$(cd "$dir" && env BASE_REF="$base" bash -eo pipefail "$T/gate.sh" 2>&1)"
    else
        out="$(cd "$dir" && env -u BASE_REF bash -eo pipefail "$T/gate.sh" 2>&1)"
    fi
    rc=$?
    after="$(G -C "$dir" rev-parse HEAD)"
    [[ "$before" = "$after" ]] || bad "$name: HEAD moved"
    [[ -z "$(G -C "$dir" status --porcelain)" ]] || bad "$name: the tree is not clean afterwards"
    [[ ! -e "$dir/.git/MERGE_HEAD" ]] || bad "$name: a merge is still pending"
    [[ ! -e "$dir/scripts" ]] || bad "$name: the fixture has a scripts folder, the test would not prove the gate works without one"
}

# 1. Clean: the base changes b.txt, the head changes a.txt. 干净：基准改 b.txt，head 改 a.txt。
newhead "$T/h1" || exit 1
base_commit "base: b.txt" b.txt "b moved"
G -C "$T/h1" fetch -q origin
head_commit "$T/h1" a.txt "head change"
run "clean" "$T/h1" master
if [[ $rc -eq 0 ]] && grep -q '^Merge conflicts: none' <<< "$out"; then ok; else bad "clean merge: exit $rc, want 0 and the 'none' line: $out"; fi

# 2. Conflict: head and base both replace a.txt; the base also adds c.txt and changes b.txt, which merge cleanly and must not be listed.
#    冲突：head 与基准都整体替换 a.txt；基准还新增 c.txt、修改 b.txt，它们能干净合并，不得列出。
newhead "$T/h2" || exit 1
head_commit "$T/h2" a.txt "head line"
base_commit "base: a.txt, b.txt, c.txt" a.txt "base line" b.txt "b again" c.txt "new file"
G -C "$T/h2" fetch -q origin
run "conflict" "$T/h2" master
if [[ $rc -eq 1 ]]; then ok; else bad "conflict: exit $rc, want 1"; fi
if grep -q '^::error::Cannot merge master into this pull request head' <<< "$out"; then ok; else bad "conflict: no ::error:: line: $out"; fi
if grep -q '^Conflicting files:$' <<< "$out" && grep -q '^  a.txt$' <<< "$out"; then ok; else bad "conflict: a.txt not listed: $out"; fi
if grep -q -e 'b.txt' -e 'c.txt' <<< "$(sed -n '/^Conflicting files:$/,$p' <<< "$out")"; then bad "conflict: lists a file that merged cleanly: $out"; else ok; fi

# 3. The base moves on after a clean run: the second run sees it. 干净运行之后基准分支前进：第二次运行能看到。
newhead "$T/h3" || exit 1
head_commit "$T/h3" b.txt "head b"
run "before the base moves" "$T/h3" master
if [[ $rc -eq 0 ]]; then ok; else bad "base not moved yet: exit $rc, want 0"; fi
base_commit "base: b.txt again" b.txt "base b, later"
G -C "$T/h3" fetch -q origin
run "after the base moves" "$T/h3" master
if [[ $rc -eq 1 ]] && grep -q '^  b.txt$' <<< "$out"; then ok; else bad "base moved: exit $rc, want 1 listing b.txt: $out"; fi

# 4. The head already contains the base. head 已包含基准分支。
newhead "$T/h4" || exit 1
run "up to date" "$T/h4" master
if [[ $rc -eq 0 ]]; then ok; else bad "up to date: exit $rc, want 0: $out"; fi

# 5. The head is strictly behind the base: a fast-forward would move HEAD (run() checks that HEAD stayed). head 严格落后于基准：快进会移动 HEAD（run() 检查 HEAD 未动）。
newhead "$T/h5" || exit 1
base_commit "base: b.txt ahead" b.txt "base ahead"
G -C "$T/h5" fetch -q origin
run "behind the base" "$T/h5" master
if [[ $rc -eq 0 ]]; then ok; else bad "behind the base: exit $rc, want 0: $out"; fi

# 6. No base given (BASE_REF unset): exit 2, never a pass. 未给基准分支（BASE_REF 未设置）：退出码 2，绝不算通过。
run "no base" "$T/h4" ""
if [[ $rc -eq 2 ]] && grep -q '^::error::Merge conflicts: no base branch given' <<< "$out"; then ok; else bad "no base: exit $rc, want 2 with the message: $out"; fi

# 7. A base that exists on origin but was not fetched into this checkout. 基准分支在 origin 上存在，但本检出没有取到。
newhead "$T/h7" || exit 1
(cd "$T/seed" && G push -q origin HEAD:refs/heads/late)
run "base on origin, not fetched" "$T/h7" late
if [[ $rc -eq 2 ]] && grep -q 'origin/late not found; fetch the base branch first' <<< "$out"; then ok; else bad "unfetched base: exit $rc, want 2: $out"; fi
G -C "$T/h7" fetch -q origin
run "base on origin, fetched" "$T/h7" late
if [[ $rc -eq 0 ]]; then ok; else bad "the same base after the fetch: exit $rc, want 0: $out"; fi

# 8. A base that exists nowhere. 基准分支哪里都没有。
run "base nowhere" "$T/h4" no-such-branch
if [[ $rc -eq 2 ]] && grep -q 'origin/no-such-branch not found' <<< "$out"; then ok; else bad "missing base: exit $rc, want 2: $out"; fi

# 9. Unrelated histories: git refuses, no file is conflicting; exit 1 with the exact message. 历史不相关：git 拒绝、没有冲突文件；退出码 1，信息精确。
newhead "$T/h9" || exit 1
(cd "$T/h9" && G checkout -q --orphan lone && G rm -q -rf . && printf 'x\n' > x.txt && G add . && G commit -q -m lone)
run "unrelated" "$T/h9" master
if [[ $rc -eq 1 ]] && grep -q 'refusing to merge unrelated histories' <<< "$out" && grep -q '^::error::Cannot merge master into this pull request head, and git lists no conflicting file' <<< "$out"; then ok; else bad "unrelated histories: exit $rc, want 1 with both messages: $out"; fi

# 10. A merge already in progress is the user's: refused with exit 2, and left alone. 进行中的合并属于用户：退出码 2 拒绝，并且不动它。
newhead "$T/h10" || exit 1
head_commit "$T/h10" a.txt "mine"
base_commit "base: a.txt for the merge in progress" a.txt "theirs"
G -C "$T/h10" fetch -q origin
G -C "$T/h10" merge -q --no-commit --no-ff origin/master > /dev/null 2>&1
[[ -e "$T/h10/.git/MERGE_HEAD" ]] || bad "fixture: no merge in progress"
printf 'resolved by hand\n' > "$T/h10/a.txt"
G -C "$T/h10" add a.txt
before="$(G -C "$T/h10" status --porcelain)"
out="$(cd "$T/h10" && env BASE_REF=master bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 2 ]] && grep -q 'a merge is in progress or the tracked files are modified' <<< "$out"; then ok; else bad "merge in progress: exit $rc, want 2 with the message: $out"; fi
if [[ -e "$T/h10/.git/MERGE_HEAD" && "$(cat "$T/h10/a.txt")" = "resolved by hand" && "$(G -C "$T/h10" status --porcelain)" = "$before" ]]; then ok; else bad "merge in progress: the user's merge or resolution was lost"; fi

# 10b. A merge in progress with a clean tree (`-s ours`): only the MERGE_HEAD check can refuse it. 进行中的合并但工作区干净（`-s ours`）：只有 MERGE_HEAD 检查能拒绝它。
newhead "$T/h10b" || exit 1
base_commit "base: b.txt for the clean pending merge" b.txt "theirs again"
G -C "$T/h10b" fetch -q origin
G -C "$T/h10b" merge -q -s ours --no-commit origin/master > /dev/null 2>&1
if [[ -e "$T/h10b/.git/MERGE_HEAD" && -z "$(G -C "$T/h10b" status --porcelain)" ]]; then ok; else bad "fixture: want a pending merge with a clean tree"; fi
out="$(cd "$T/h10b" && env BASE_REF=master bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 2 && -e "$T/h10b/.git/MERGE_HEAD" ]]; then ok; else bad "merge in progress, clean tree: exit $rc, want 2 and the merge kept: $out"; fi

# 11. A modified tracked file is refused and kept. 已修改的已跟踪文件：拒绝并保留。
newhead "$T/h11" || exit 1
printf 'unsaved work\n' > "$T/h11/b.txt"
out="$(cd "$T/h11" && env BASE_REF=master bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 2 && "$(cat "$T/h11/b.txt")" = "unsaved work" ]]; then ok; else bad "modified tracked file: exit $rc, want 2 and the file kept: $out"; fi

echo "$pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
