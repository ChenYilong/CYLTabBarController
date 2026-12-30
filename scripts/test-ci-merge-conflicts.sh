#!/bin/bash
# Run: bash scripts/test-ci-merge-conflicts.sh        (WORKFLOW=<file> and CI_CHANGES=<file> test copies, for example mutated ones)
#
# [EN] Offline test of the "Merge conflicts" job of ios.yml. Two parts.
#      1. Structure, read by scripts/ci-workflow-structure.py (a tree, not lines; the forms it reads are listed in that file): the job keys and step
#         keys, `permissions: contents: read`, the draft guard, `shell: bash`, `changes` with `needs: conflict-gate` and exactly the draft guard,
#         every other job reaching `changes` through `needs`, no `continue-on-error`, the `shellcheck` job running both gate tests, and
#         `ready_for_review` in the trigger. The run block of the merge step goes through shellcheck, and the real jq filter of scripts/ci-changes.sh
#         is run on a job list that holds the gate under the name read from the workflow.
#      2. Behavior: that run block runs with `bash -eo pipefail` and BASE_REF set in throw-away repositories (a bare `origin`, clones with a detached
#         HEAD as the checkout of a head sha has). No fixture has a scripts/ folder. Cases: clean merge; conflict (the list is compared exactly);
#         base moved on; up to date; strictly behind (HEAD must not move); no base or an empty one; base not fetched; base nowhere; unrelated
#         histories; merge in progress (refused, kept); untracked file (not refused); uncommitted edit of a tracked file (refused in a local run,
#         not under GITHUB_ACTIONS=true). After a run that is not refused the checkout is as it was. Git runs with LC_ALL=C, messages are compared as English.
#      Accepted extras: `persist-credentials: false` on the checkout, `bash ./scripts/...` in the test steps. Rejected on purpose, so a new key is looked at once:
#      any other key on the job, on a step or in the checkout `with`, and any other `permissions`. No job except the stop-* jobs may use always(), cancelled() or failure().
#      It needs git, python3, jq and shellcheck; without any of them it stops with exit 2.
# [CN] 离线测试 ios.yml 的 "Merge conflicts" job，分两部分。
#      1. 结构，由 scripts/ci-workflow-structure.py 读取（读成树而不是逐行；它能读的写法见该文件）：job 与步骤的键、`permissions: contents: read`、
#         草稿判断、`shell: bash`、`changes` 的 `needs: conflict-gate` 与恰为草稿判断的 `if`、其他每个 job 经 `needs` 到达 `changes`、没有
#         `continue-on-error`、`shellcheck` job 运行两个门禁测试、触发类型含 `ready_for_review`。合并步骤的 run 块用 shellcheck 检查，并用
#         scripts/ci-changes.sh 中真实的 jq 过滤处理一个门禁名称取自工作流的 job 列表。
#      2. 行为：用 `bash -eo pipefail` 并设置 BASE_REF，在一次性仓库（裸 `origin`、HEAD 分离的克隆，与按 sha 检出一致）中运行该 run 块。夹具没有 scripts/
#         目录。用例：干净合并；冲突（列表逐字比较）；基准分支前进；已是最新；严格落后（HEAD 不得移动）；无基准分支或为空；基准分支未取到；
#         基准分支不存在；历史不相关；进行中的合并（拒绝并保留）；未跟踪文件（不拒绝）；已跟踪文件有未提交改动（本地运行时拒绝，
#         GITHUB_ACTIONS=true 时不拒绝）。未被拒绝的运行结束后，检出目录保持原样。git 使用 LC_ALL=C，提示信息按英文比较。
#      接受的额外写法：检出步骤的 `persist-credentials: false`、测试步骤中的 `bash ./scripts/...`。有意拒绝（以便立刻留意新增的键）：job、步骤或
#      检出 `with` 中的任何其他键，以及任何其他 `permissions`。除 stop-* job 外，任何 job 的 `if` 都不得使用 always()、cancelled()、failure()。
#      需要 git、python3、jq 和 shellcheck；没有 shellcheck 或 jq 时以退出码 2 停止。
set -u
# [EN] Git messages are compared as English text: run everything with LC_ALL=C. [CN] 按英文文本比较 git 的提示信息：全程使用 LC_ALL=C。
export LC_ALL=C
SRC="$(cd "$(dirname "$0")/.." && pwd)"
WORKFLOW="${WORKFLOW:-$SRC/.github/workflows/ios.yml}"
CI_CHANGES="${CI_CHANGES:-$SRC/scripts/ci-changes.sh}"
T="$(mktemp -d "${TMPDIR:-/tmp}/cyl-merge-test.XXXXXX")"
trap 'rm -rf "$T"' EXIT
# [EN] Hermetic git: no global or system config, an empty HOME, and user.useConfigOnly=true, so git never guesses an identity: a step without its own
#      `-c user.name=...` or `-c user.email=...` fails here whatever identity the machine has.
# [CN] 隔离 git：无全局与系统配置、HOME 为空目录、user.useConfigOnly=true，git 不会猜测身份：步骤里缺少自己的 `-c user.name=...` 或 `-c user.email=...`，
#      无论本机有什么身份，都会在这里失败。
mkdir "$T/home"
export HOME="$T/home" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=user.useConfigOnly GIT_CONFIG_VALUE_0=true
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() {
    local msg="$1"
    fail=$((fail + 1))
    echo "FAIL: $msg"
}
git_t() { git -c user.name=t -c user.email=t@localhost -c init.defaultBranch=master -c commit.gpgsign=false "$@"; }

for tool in shellcheck jq python3 git; do
    if ! command -v "$tool" > /dev/null; then
        echo "error: $tool is required by this test (brew install $tool, apt-get install $tool)" >&2
        exit 2
    fi
done

# ---------- 1. Structure 结构 ----------
# [EN] scripts/ci-workflow-structure.py reads the workflow (standard input) as a tree and prints JSON: one "ok ..." or "FAIL ..." line per check, the job
#      name and the run block of the merge step. It takes the two steps of the job `conflict-gate` by position and needs the second one to be named
#      "Merge the base branch into the pull request head"; otherwise gate_sh is null and the test stops.
# [CN] scripts/ci-workflow-structure.py 从标准输入把工作流读成树并输出 JSON：每项检查一行 "ok ..." 或 "FAIL ..."、job 名称、合并步骤的 run 块。
#      它按位置取 job `conflict-gate` 的两个步骤，并要求第二个步骤名为 "Merge the base branch into the pull request head"；否则 gate_sh 为 null，测试停止。
python3 -I "$SRC/scripts/ci-workflow-structure.py" < "$WORKFLOW" > "$T/structure.json" 2> "$T/structure.err"
if ! jq -e '.checks' "$T/structure.json" > /dev/null 2>&1; then
    echo "FAIL: scripts/ci-workflow-structure.py could not read $WORKFLOW: $(cat "$T/structure.err")"
    exit 1
fi
if ! jq -e '.gate_sh != null' "$T/structure.json" > /dev/null; then
    jq -r '.checks[]' "$T/structure.json"
    echo "FAIL: the second step of the job conflict-gate in $WORKFLOW is not 'Merge the base branch into the pull request head' with a run block"
    exit 1
fi
jq -j '.gate_sh' "$T/structure.json" > "$T/gate.sh"
gate_name="$(jq -r '.gate_name' "$T/structure.json")"
# [EN] The helper prints one check per line; fewer than MIN_CHECKS means it checked less than it should (it prints 33 today). [CN] 辅助脚本每项检查一行；少于 MIN_CHECKS 表示检查得比应有的少（目前输出 33 项）。
MIN_CHECKS=33
if [[ "$(jq '.checks | length' "$T/structure.json")" -ge "$MIN_CHECKS" ]]; then ok; else bad "structure: the helper printed fewer than $MIN_CHECKS checks"; fi
while IFS= read -r line; do
    case "$line" in
        "ok "*) ok ;;
        *) bad "structure: ${line#FAIL }" ;;
    esac
done < <(jq -r '.checks[]' "$T/structure.json")
# [EN] The gate step's commands under shellcheck, as bash. [CN] 用 shellcheck 按 bash 检查门禁步骤的命令。
{ echo "# shellcheck shell=bash"; cat "$T/gate.sh"; } > "$T/gate-lint.sh"
if shellcheck "$T/gate-lint.sh" > "$T/shellcheck.out" 2>&1; then ok; else bad "the run block of the gate step fails shellcheck: $(cat "$T/shellcheck.out")"; fi
# [EN] The real jq filter of ci-changes.sh on a job list whose gate has the name read from the workflow: the gate must not count as a succeeded job.
# [CN] 用 ci-changes.sh 中真实的 jq 过滤处理一个门禁名称取自工作流文件的 job 列表：门禁不得算作成功的 job。
filter="$(sed -n "s/.*--jq '\(\[\.jobs.*length\)'.*/\1/p" "$CI_CHANGES")"
if [[ -z "$filter" ]]; then
    bad "no jq filter found in $CI_CHANGES"
else
    counted="$(jq -n --arg n "$gate_name" '{jobs: [{name: "changes (documents only?)", conclusion: "success"}, {name: $n, conclusion: "success"}]}' | jq "$filter" 2>&1)"
    if [[ "$counted" = "0" ]]; then ok; else bad "ci-changes.sh counts the gate '$gate_name' as a succeeded job (jq gave '$counted', want 0)"; fi
    counted="$(jq -n '{jobs: [{name: "changes (documents only?)", conclusion: "success"}, {name: "SwiftPM lint", conclusion: "success"}]}' | jq "$filter" 2>&1)"
    if [[ "$counted" = "1" ]]; then ok; else bad "ci-changes.sh no longer counts an ordinary job (jq gave '$counted', want 1)"; fi
fi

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
        while [[ $# -ge 2 ]]; do
            local file="$1" content="$2"
            printf '%s\n' "$content" > "$file"
            shift 2
        done
        git_t add . && git_t commit -q -m "$msg" && git_t push -q origin HEAD:master
    )
}
head_commit() { # directory file content [file content ...]
    local dir="$1"
    shift
    (
        cd "$dir" || exit 1
        while [[ $# -ge 2 ]]; do
            local file="$1" content="$2"
            printf '%s\n' "$content" > "$file"
            shift 2
        done
        git_t add . && git_t commit -q -m "head change"
    )
}
# [EN] Run the gate block in a checkout; sets $rc and $out. $3 is BASE_REF; "-" = unset. Unless the run is refused the checkout must be as it was. [CN] 在检出目录中运行门禁块；设置 $rc 与 $out；$3 为 BASE_REF，"-" 表示不设置；除非被拒绝，检出目录必须保持原样。
run() { # name directory base_ref
    local name="$1" dir="$2" base="$3" before after
    before="$(git_t -C "$dir" rev-parse HEAD)"
    if [[ "$base" = "-" ]]; then
        out="$(cd "$dir" && env -u BASE_REF -u GITHUB_ACTIONS bash -eo pipefail "$T/gate.sh" 2>&1)"
    else
        out="$(cd "$dir" && env -u GITHUB_ACTIONS BASE_REF="$base" bash -eo pipefail "$T/gate.sh" 2>&1)"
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
out="$(cd "$T/h10" && env -u GITHUB_ACTIONS BASE_REF=master bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 2 ]] && grep -q 'a merge is in progress in this checkout; nothing was changed' <<< "$out"; then ok; else bad "merge in progress: exit $rc, want 2 with the message: $out"; fi
if [[ -e "$T/h10/.git/MERGE_HEAD" && "$(cat "$T/h10/a.txt")" = "resolved by hand" && "$(git_t -C "$T/h10" status --porcelain)" = "$before" ]]; then ok; else bad "merge in progress: the user's merge or resolution was lost"; fi

# 10b. A merge in progress with a clean tree (`-s ours`): only the MERGE_HEAD check can refuse it. 进行中的合并但工作区干净（`-s ours`）：只有 MERGE_HEAD 检查能拒绝它。
newhead "$T/h10b" || exit 1
base_commit "base: b.txt for the clean pending merge" b.txt "theirs again"
git_t -C "$T/h10b" fetch -q origin
git_t -C "$T/h10b" merge -q -s ours --no-commit origin/master > /dev/null 2>&1
if [[ -e "$T/h10b/.git/MERGE_HEAD" && -z "$(git_t -C "$T/h10b" status --porcelain)" ]]; then ok; else bad "fixture: want a pending merge with a clean tree"; fi
out="$(cd "$T/h10b" && env -u GITHUB_ACTIONS BASE_REF=master bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 2 && -e "$T/h10b/.git/MERGE_HEAD" ]]; then ok; else bad "merge in progress, clean tree: exit $rc, want 2 and the merge kept: $out"; fi

# 11. An untracked file is not a reason to refuse. 未跟踪文件不是拒绝的理由。
newhead "$T/h12" || exit 1
base_commit "base: b.txt for the untracked case" b.txt "base b, once more"
git_t -C "$T/h12" fetch -q origin
printf 'scratch\n' > "$T/h12/untracked.txt"
run "untracked file" "$T/h12" master
if [[ $rc -eq 0 && "$(cat "$T/h12/untracked.txt")" = "scratch" ]]; then ok; else bad "untracked file: exit $rc, want 0 and the file kept: $out"; fi

# 12. A local run on a tree with an uncommitted edit of a tracked file is refused (exit 2, the edit kept); under GITHUB_ACTIONS=true the refusal does not run.
#     本地运行时，已跟踪文件有未提交改动：拒绝（退出码 2，改动保留）；GITHUB_ACTIONS=true 时不运行这项拒绝。
newhead "$T/h13" || exit 1
git_t -C "$T/h13" fetch -q origin
printf 'edited\n' >> "$T/h13/d.txt"
before="$(git_t -C "$T/h13" status --porcelain)"
out="$(cd "$T/h13" && env -u GITHUB_ACTIONS BASE_REF=master bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 2 ]] && grep -q 'tracked files have uncommitted changes' <<< "$out" && [[ "$(git_t -C "$T/h13" status --porcelain)" = "$before" ]]; then ok; else bad "uncommitted edit: exit $rc, want 2, the edit kept: $out"; fi
out="$(cd "$T/h13" && env GITHUB_ACTIONS=true BASE_REF=master bash -eo pipefail "$T/gate.sh" 2>&1)"
rc=$?
if [[ $rc -eq 0 ]]; then ok; else bad "GITHUB_ACTIONS=true: exit $rc, want 0 (the refusal must not run in Actions): $out"; fi

# 13. A base branch that is not master: `release` conflicts with the head, master does not. A merge of origin/master instead of origin/$BASE_REF would pass.
#     基准分支不是 master：`release` 与 head 冲突，master 不冲突。若合并的是 origin/master 而不是 origin/$BASE_REF，用例会通过。
newhead "$T/h14" || exit 1
head_commit "$T/h14" c.txt "head c"
(
    cd "$T/seed" || exit 1
    git_t checkout -q -b release && printf 'release c\n' > c.txt && git_t add . && git_t commit -q -m "release: c.txt" && git_t push -q origin release && git_t checkout -q master
) || { echo "fixture setup failed (release)"; exit 1; }
git_t -C "$T/h14" fetch -q origin
run "other base" "$T/h14" release
if [[ $rc -eq 1 ]] && grep -q '^::error::Cannot merge release into this pull request head' <<< "$out" && grep -q '^  c.txt$' <<< "$out"; then ok; else bad "base release: exit $rc, want 1 with the error naming release and c.txt: $out"; fi

echo "$pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
