#!/bin/bash
# Run: bash scripts/test-ci-merge-conflicts.sh        (WORKFLOW=<file> to test a copy of ios.yml, for example a mutated one)
#
# [EN] Offline test of the "Merge conflicts" gate of ios.yml. Two parts.
#      1. Wiring: the job `conflict-gate` and the job `changes` are read from the workflow file and checked line by line (first job, name, draft guard,
#         the two step-level event tests, checkout ref and depth, BASE_REF from github.base_ref, permissions, timeout, `changes` needs the gate); the
#         gate step's run block is checked with shellcheck (it is not under scripts/, so the shellcheck job does not see it); the job name is the one
#         scripts/ci-changes.sh leaves out when it looks for a green reference.
#      2. Behavior: the run block of the step "Merge the base branch into the pull request head" is taken out of the workflow file (awk, by the step
#         name; the block is indented by 10 spaces) and run, as GitHub does, with `bash -eo pipefail` and BASE_REF set, in throw-away repositories: a
#         bare `origin` and clones that play the pull request head (detached HEAD, as the checkout of a head sha is). No fixture has a scripts/ folder:
#         the gate must work for a head cut before it existed. Cases: clean merge; conflict (the list under "Conflicting files:" is compared
#         exactly: each conflicting file once, no file that merged cleanly); a base that moved on after a clean run; head already up to date; head
#         strictly behind the base (a fast-forward must not move HEAD); no base given or an empty one; a base that exists on origin but was not
#         fetched; a base nowhere; unrelated histories; a merge in progress and a modified tracked file (refused, nothing of the user's is lost); an
#         untracked file (not refused). After a run that is not refused the checkout must be as it was (same HEAD, clean tree, no pending merge).
#      It needs git and shellcheck; without shellcheck it stops with exit 2 and says so.
# [CN] 离线测试 ios.yml 的 "Merge conflicts" 门禁，分两部分。
#      1. 接线：从工作流文件读出 job `conflict-gate` 与 `changes`，逐行检查（第一个 job、名称、草稿判断、两处步骤级事件判断、checkout 的 ref 与深度、
#         来自 github.base_ref 的 BASE_REF、权限、超时、`changes` 需要门禁）；用 shellcheck 检查门禁步骤的 run 块（它不在 scripts/ 下，shellcheck job
#         看不到它）；job 名称与 scripts/ci-changes.sh 查找绿色参照时排除的名称一致。
#      2. 行为：用 awk 按步骤名称取出步骤 "Merge the base branch into the pull request head" 的 `run:` 块（缩进 10 个空格），像 GitHub 一样用
#         `bash -eo pipefail` 并设置 BASE_REF，在一次性仓库中运行：裸仓库 `origin`，以及扮演 PR head 的克隆（分离 HEAD，与按 sha 检出一致）。
#         所有夹具都没有 scripts/ 目录：门禁必须能用于在它出现之前切出的 head。用例：干净合并；冲突（"Conflicting files:" 下的列表逐字比较：
#         每个冲突文件一次，没有已干净合并的文件）；干净运行后基准分支前进；head 已是最新；head 严格落后于基准分支（快进不得移动 HEAD）；未给或为空
#         的基准分支；基准分支在 origin 上存在但未取到；基准分支哪里都没有；历史不相关；进行中的合并与已修改的已跟踪文件（拒绝，不丢用户的东西）；
#         未跟踪文件（不拒绝）。未被拒绝的运行结束后，检出目录必须保持原样（HEAD 不变、工作区干净、没有进行中的合并）。
#      需要 git 和 shellcheck；没有 shellcheck 时以退出码 2 停止并说明。
set -u
SRC="$(cd "$(dirname "$0")/.." && pwd)"
WORKFLOW="${WORKFLOW:-$SRC/.github/workflows/ios.yml}"
CI_CHANGES="${CI_CHANGES:-$SRC/scripts/ci-changes.sh}"
STEP="Merge the base branch into the pull request head"
T="$(mktemp -d "${TMPDIR:-/tmp}/cyl-merge-test.XXXXXX")"
trap 'rm -rf "$T"' EXIT
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }
git_t() { git -c user.name=t -c user.email=t@localhost -c init.defaultBranch=master -c commit.gpgsign=false "$@"; }

if ! command -v shellcheck > /dev/null; then
    echo "error: shellcheck is required: the test checks the run block of the gate step with it (brew install shellcheck, apt-get install shellcheck)" >&2
    exit 2
fi

# [EN] The run block of the step, without its indentation. [CN] 步骤的 run 块，去掉缩进。
awk -v name="      - name: $STEP" '
  $0 == name { on = 1; next }
  on && $0 == "        run: |" { inrun = 1; next }
  inrun { if ($0 ~ /^          / || $0 == "") { sub(/^          /, ""); print } else exit }
' "$WORKFLOW" > "$T/gate.sh"
if [[ ! -s "$T/gate.sh" ]]; then echo "FAIL: no run block for the step '$STEP' in $WORKFLOW"; exit 1; fi
# [EN] One job of the workflow: from its key to the next job key (comment lines at the job indent do not end it). [CN] 工作流中的一个 job：从它的键到下一个 job 的键（job 缩进处的注释行不算结束）。
job_text() { # name
    awk -v key="  $1:" '$0 == key { on = 1; print; next } on && /^  [A-Za-z]/ { exit } on { print }' "$WORKFLOW"
}
job_text conflict-gate > "$T/job.txt"
job_text changes > "$T/changes.txt"

# ---------- 1. Wiring 接线 ----------
# [EN] Number of lines equal to a whole line. [CN] 与整行相等的行数。
count() { # line file
    local line="$1" file="$2"
    grep -c -x -F -- "$line" "$file" || true
}
want() { # description count line file
    local what="$1" n="$2" line="$3" file="$4" got
    got="$(count "$line" "$file")"
    if [[ "$got" = "$n" ]]; then ok; else bad "wiring: $what: want $n line(s) '$line', found $got"; fi
}
first_job="$(awk '/^jobs:$/ { on = 1; next } on && /^  [a-z][a-z0-9-]*:$/ { sub(/^  /, ""); sub(/:$/, ""); print; exit }' "$WORKFLOW")"
if [[ "$first_job" = "conflict-gate" ]]; then ok; else bad "wiring: the first job is '$first_job', want conflict-gate"; fi
want "job name" 1 "    name: Merge conflicts" "$T/job.txt"
want "draft guard on the job (rule 24)" 1 "    if: github.event_name != 'pull_request' || github.event.pull_request.draft == false" "$T/job.txt"
want "event test on the two steps" 2 "        if: github.event_name == 'pull_request'" "$T/job.txt"
want "checkout action" 1 "      - uses: actions/checkout@v4" "$T/job.txt"
want "checkout of the head sha" 1 "          ref: \${{ github.event.pull_request.head.sha }}" "$T/job.txt"
want "full history" 1 "          fetch-depth: 0" "$T/job.txt"
want "BASE_REF is the base branch" 1 "          BASE_REF: \${{ github.base_ref }}" "$T/job.txt"
want "read-only token" 1 "      contents: read" "$T/job.txt"
want "timeout" 1 "    timeout-minutes: 5" "$T/job.txt"
want "runner" 1 "    runs-on: ubuntu-latest" "$T/job.txt"
want "changes needs the gate" 1 "    needs: conflict-gate" "$T/changes.txt"
# [EN] The gate step's commands under shellcheck, as bash. [CN] 用 shellcheck 按 bash 检查门禁步骤的命令。
{ echo "# shellcheck shell=bash"; cat "$T/gate.sh"; } > "$T/gate-lint.sh"
if shellcheck "$T/gate-lint.sh" > "$T/shellcheck.out" 2>&1; then ok; else bad "the run block of the gate step fails shellcheck: $(cat "$T/shellcheck.out")"; fi
# [EN] The job name and the prefix scripts/ci-changes.sh leaves out are the same string. [CN] job 名称与 scripts/ci-changes.sh 排除的前缀是同一个字符串。
gate_name="$(sed -n 's/^    name: //p' "$T/job.txt")"
if [[ -n "$gate_name" ]] && grep -q -F "startswith(\"$gate_name\")" "$CI_CHANGES"; then ok; else bad "ci-changes.sh does not leave out the job name '$gate_name' (startswith)"; fi

# ---------- 2. Behavior 行为 ----------
# [EN] origin: master holds a.txt (three lines), b.txt and d.txt. [CN] origin：master 有 a.txt（三行）、b.txt 和 d.txt。
git_t init -q --bare "$T/origin.git" || exit 1
git_t clone -q "$T/origin.git" "$T/seed" 2> /dev/null || exit 1
(
    cd "$T/seed" || exit 1
    printf 'one\ntwo\nthree\n' > a.txt
    printf 'b\n' > b.txt
    printf 'd\n' > d.txt
    git_t add . && git_t commit -q -m seed && git_t push -q origin HEAD:master
) || { echo "fixture setup failed"; exit 1; }

# [EN] A fresh pull request head: a clone of origin, detached at master, as the CI checkout is. [CN] 新的 PR head：origin 的克隆，分离在 master，与 CI 检出一致。
newhead() { # directory
    local dir="$1"
    rm -rf "$dir"
    git_t clone -q "$T/origin.git" "$dir" 2> /dev/null && git_t -C "$dir" checkout -q --detach
}
# [EN] One commit on the base branch (message, then file content pairs), pushed to origin from the seed clone. [CN] 在基准分支上提交（提示信息，然后是 文件 内容 成对），从 seed 推送到 origin。
base_commit() { # message file content [file content ...]
    local msg="$1"
    shift
    (
        cd "$T/seed" || exit 1
        while [[ $# -ge 2 ]]; do printf '%s\n' "$2" > "$1"; shift 2; done
        git_t add . && git_t commit -q -m "$msg" && git_t push -q origin HEAD:master
    )
}
head_commit() { # directory file content [file content ...]
    local dir="$1"
    shift
    (
        cd "$dir" || exit 1
        while [[ $# -ge 2 ]]; do printf '%s\n' "$2" > "$1"; shift 2; done
        git_t add . && git_t commit -q -m "head change"
    )
}
# [EN] Run the gate block in a checkout; sets $rc and $out. $3 is BASE_REF; "-" = unset. Unless the run is refused the checkout must be as it was. [CN] 在检出目录中运行门禁块；设置 $rc 与 $out；$3 为 BASE_REF，"-" 表示不设置；除非被拒绝，检出目录必须保持原样。
run() { # name directory base_ref
    local name="$1" dir="$2" base="$3" before after
    before="$(git_t -C "$dir" rev-parse HEAD)"
    if [[ "$base" = "-" ]]; then
        out="$(cd "$dir" && env -u BASE_REF bash -eo pipefail "$T/gate.sh" 2>&1)"
    else
        out="$(cd "$dir" && env BASE_REF="$base" bash -eo pipefail "$T/gate.sh" 2>&1)"
    fi
    rc=$?
    after="$(git_t -C "$dir" rev-parse HEAD)"
    [[ "$before" = "$after" ]] || bad "$name: HEAD moved"
    [[ -z "$(git_t -C "$dir" status --porcelain --untracked-files=no)" ]] || bad "$name: the tree is not clean afterwards"
    [[ ! -e "$dir/.git/MERGE_HEAD" ]] || bad "$name: a merge is still pending"
    [[ ! -e "$dir/scripts" ]] || bad "$name: the fixture has a scripts folder, the test would not prove the gate works without one"
}

# 1. Clean: the base changes b.txt, the head changes a.txt. 干净：基准改 b.txt，head 改 a.txt。
newhead "$T/h1" || exit 1
base_commit "base: b.txt" b.txt "b moved"
git_t -C "$T/h1" fetch -q origin
head_commit "$T/h1" a.txt "head change"
run "clean" "$T/h1" master
if [[ $rc -eq 0 ]] && grep -q '^Merge conflicts: none' <<< "$out"; then ok; else bad "clean merge: exit $rc, want 0 and the 'none' line: $out"; fi

# 2. Conflict: head and base both replace a.txt and d.txt; the base also adds c.txt and changes b.txt, which merge cleanly and must not be listed.
#    冲突：head 与基准都整体替换 a.txt 和 d.txt；基准还新增 c.txt、修改 b.txt，它们能干净合并，不得列出。
newhead "$T/h2" || exit 1
head_commit "$T/h2" a.txt "head line" d.txt "head d"
base_commit "base: a.txt, b.txt, c.txt, d.txt" a.txt "base line" b.txt "b again" c.txt "new file" d.txt "base d"
git_t -C "$T/h2" fetch -q origin
run "conflict" "$T/h2" master
if [[ $rc -eq 1 ]]; then ok; else bad "conflict: exit $rc, want 1"; fi
if grep -q '^::error::Cannot merge master into this pull request head' <<< "$out"; then ok; else bad "conflict: no ::error:: line: $out"; fi
listed="$(sed -n '/^Conflicting files:$/,$p' <<< "$out" | tail -n +2)"
if [[ "$listed" = "$(printf '  a.txt\n  d.txt')" ]]; then ok; else bad "conflict: the list must be exactly '  a.txt' and '  d.txt', once each: $(printf '%s' "$listed" | cat -e)"; fi

# 3. The base moves on after a clean run: the second run sees it. 干净运行之后基准分支前进：第二次运行能看到。
newhead "$T/h3" || exit 1
head_commit "$T/h3" b.txt "head b"
run "before the base moves" "$T/h3" master
if [[ $rc -eq 0 ]]; then ok; else bad "base not moved yet: exit $rc, want 0"; fi
base_commit "base: b.txt again" b.txt "base b, later"
git_t -C "$T/h3" fetch -q origin
run "after the base moves" "$T/h3" master
listed="$(sed -n '/^Conflicting files:$/,$p' <<< "$out" | tail -n +2)"
if [[ $rc -eq 1 && "$listed" = "  b.txt" ]]; then ok; else bad "base moved: exit $rc, want 1 listing exactly b.txt: $out"; fi

# 4. The head already contains the base. head 已包含基准分支。
newhead "$T/h4" || exit 1
run "up to date" "$T/h4" master
if [[ $rc -eq 0 ]]; then ok; else bad "up to date: exit $rc, want 0: $out"; fi

# 5. The head is strictly behind the base: a fast-forward would move HEAD (run() checks that HEAD stayed). head 严格落后于基准：快进会移动 HEAD（run() 检查 HEAD 未动）。
newhead "$T/h5" || exit 1
base_commit "base: b.txt ahead" b.txt "base ahead"
git_t -C "$T/h5" fetch -q origin
run "behind the base" "$T/h5" master
if [[ $rc -eq 0 ]]; then ok; else bad "behind the base: exit $rc, want 0: $out"; fi

# 6. No base given (BASE_REF unset, and set but empty): exit 2, never a pass. 未给基准分支（BASE_REF 未设置，以及设置为空）：退出码 2，绝不算通过。
run "no base" "$T/h4" "-"
if [[ $rc -eq 2 ]] && grep -q '^::error::Merge conflicts: could not test, no conflict was found: no base branch given' <<< "$out"; then ok; else bad "no base: exit $rc, want 2 with the message: $out"; fi
out="$(cd "$T/h4" && env BASE_REF= bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 2 ]] && grep -q 'no base branch given' <<< "$out"; then ok; else bad "empty base: exit $rc, want 2 with the message: $out"; fi

# 7. A base that exists on origin but was not fetched into this checkout. 基准分支在 origin 上存在，但本检出没有取到。
newhead "$T/h7" || exit 1
(cd "$T/seed" && git_t push -q origin HEAD:refs/heads/late)
run "base on origin, not fetched" "$T/h7" late
if [[ $rc -eq 2 ]] && grep -q 'origin/late not found; fetch the base branch first' <<< "$out"; then ok; else bad "unfetched base: exit $rc, want 2: $out"; fi
git_t -C "$T/h7" fetch -q origin
run "base on origin, fetched" "$T/h7" late
if [[ $rc -eq 0 ]]; then ok; else bad "the same base after the fetch: exit $rc, want 0: $out"; fi

# 8. A base that exists nowhere. 基准分支哪里都没有。
run "base nowhere" "$T/h4" no-such-branch
if [[ $rc -eq 2 ]] && grep -q 'origin/no-such-branch not found' <<< "$out"; then ok; else bad "missing base: exit $rc, want 2: $out"; fi

# 9. Unrelated histories: git refuses, no file is conflicting; exit 1 with the exact message. 历史不相关：git 拒绝、没有冲突文件；退出码 1，信息精确。
newhead "$T/h9" || exit 1
(cd "$T/h9" && git_t checkout -q --orphan lone && git_t rm -q -rf . && printf 'x\n' > x.txt && git_t add . && git_t commit -q -m lone && git_t checkout -q --detach)
run "unrelated" "$T/h9" master
if [[ $rc -eq 1 ]] && grep -q 'refusing to merge unrelated histories' <<< "$out" && grep -q '^::error::Cannot merge master into this pull request head, and git lists no conflicting file' <<< "$out"; then ok; else bad "unrelated histories: exit $rc, want 1 with both messages: $out"; fi

# 10. A merge already in progress is the user's: refused with exit 2, and left alone. 进行中的合并属于用户：退出码 2 拒绝，并且不动它。
newhead "$T/h10" || exit 1
head_commit "$T/h10" a.txt "mine"
base_commit "base: a.txt for the merge in progress" a.txt "theirs"
git_t -C "$T/h10" fetch -q origin
git_t -C "$T/h10" merge -q --no-commit --no-ff origin/master > /dev/null 2>&1
[[ -e "$T/h10/.git/MERGE_HEAD" ]] || bad "fixture: no merge in progress"
printf 'resolved by hand\n' > "$T/h10/a.txt"
git_t -C "$T/h10" add a.txt
before="$(git_t -C "$T/h10" status --porcelain)"
out="$(cd "$T/h10" && env BASE_REF=master bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 2 ]] && grep -q 'a merge is in progress in this checkout; nothing was changed' <<< "$out"; then ok; else bad "merge in progress: exit $rc, want 2 with the message: $out"; fi
if [[ -e "$T/h10/.git/MERGE_HEAD" && "$(cat "$T/h10/a.txt")" = "resolved by hand" && "$(git_t -C "$T/h10" status --porcelain)" = "$before" ]]; then ok; else bad "merge in progress: the user's merge or resolution was lost"; fi

# 10b. A merge in progress with a clean tree (`-s ours`): only the MERGE_HEAD check can refuse it. 进行中的合并但工作区干净（`-s ours`）：只有 MERGE_HEAD 检查能拒绝它。
newhead "$T/h10b" || exit 1
base_commit "base: b.txt for the clean pending merge" b.txt "theirs again"
git_t -C "$T/h10b" fetch -q origin
git_t -C "$T/h10b" merge -q -s ours --no-commit origin/master > /dev/null 2>&1
if [[ -e "$T/h10b/.git/MERGE_HEAD" && -z "$(git_t -C "$T/h10b" status --porcelain)" ]]; then ok; else bad "fixture: want a pending merge with a clean tree"; fi
out="$(cd "$T/h10b" && env BASE_REF=master bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 2 && -e "$T/h10b/.git/MERGE_HEAD" ]]; then ok; else bad "merge in progress, clean tree: exit $rc, want 2 and the merge kept: $out"; fi

# 11. A modified tracked file is refused and kept; the message shows git status --short. 已修改的已跟踪文件：拒绝并保留；信息中带有 git status --short。
newhead "$T/h11" || exit 1
printf 'unsaved work\n' > "$T/h11/b.txt"
out="$(cd "$T/h11" && env BASE_REF=master bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 2 && "$(cat "$T/h11/b.txt")" = "unsaved work" ]] && grep -q 'tracked files are modified in this checkout (git status --short below)' <<< "$out" && grep -q '^ M b.txt$' <<< "$out"; then ok; else bad "modified tracked file: exit $rc, want 2, the file kept and 'M b.txt' shown: $out"; fi

# 12. An untracked file is not a reason to refuse. 未跟踪文件不是拒绝的理由。
newhead "$T/h12" || exit 1
base_commit "base: b.txt for the untracked case" b.txt "base b, once more"
git_t -C "$T/h12" fetch -q origin
printf 'scratch\n' > "$T/h12/untracked.txt"
run "untracked file" "$T/h12" master
if [[ $rc -eq 0 && "$(cat "$T/h12/untracked.txt")" = "scratch" ]]; then ok; else bad "untracked file: exit $rc, want 0 and the file kept: $out"; fi

echo "$pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
