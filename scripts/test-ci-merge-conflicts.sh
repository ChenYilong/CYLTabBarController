#!/bin/bash
# Run: bash scripts/test-ci-merge-conflicts.sh        (WORKFLOW=<file> and CI_CHANGES=<file> test copies, for example mutated ones)
#
# [EN] Offline test of the "Merge conflicts" gate of ios.yml. Three parts.
#      1. Structure of the workflow file (parsed, not matched line by line, so a re-indent, a quoted name, a comment, an action version bump or a job
#         inserted between the gate and `changes` stay green): the gate is the first job; its keys are exactly name, if, runs-on, timeout-minutes,
#         permissions and steps; its permissions are `contents: read`; it has the draft guard, an ubuntu runner, a short timeout, and two steps (a
#         checkout of the head sha with full history, and the merge step with `shell: bash` and BASE_REF from github.base_ref) whose keys are within
#         name, uses, if, with, env, shell, run, so no `continue-on-error`; both steps carry the event test; `changes` needs the gate (scalar or list),
#         keeps the draft guard and has no always(), failure() or cancelled() in its `if`. The run block of the merge step is checked with shellcheck
#         (it is not under scripts/, so the shellcheck job does not see it). The job name is the one the jq filter of scripts/ci-changes.sh leaves out:
#         the real filter is run on a job list that holds the gate under the name read from the workflow file.
#      2. Behavior: that run block is run, as GitHub does, with `bash -eo pipefail` and BASE_REF set, in throw-away repositories: a bare `origin` and
#         clones that play the pull request head (detached HEAD, as the checkout of a head sha is). No fixture has a scripts/ folder: the gate must
#         work for a head cut before it existed. Cases: clean merge; conflict (the list under "Conflicting files:" is compared exactly); a base that
#         moved on after a clean run; head already up to date; head strictly behind the base (a fast-forward must not move HEAD); no base given or an
#         empty one; a base on origin that was not fetched; a base nowhere; unrelated histories; a merge in progress (refused, kept); an untracked
#         file (not refused). After a run that is not refused the checkout must be as it was (same HEAD, clean tree, no pending merge).
#      It needs git, python3, jq and shellcheck; without shellcheck or jq it stops with exit 2 and says so.
# [CN] 离线测试 ios.yml 的 "Merge conflicts" 门禁，分三部分。
#      1. 工作流文件的结构（解析而不是逐行匹配，所以重新缩进、带引号的名称、注释、action 版本升级、在门禁与 `changes` 之间插入 job 都保持通过）：
#         门禁是第一个 job；键恰为 name、if、runs-on、timeout-minutes、permissions、steps；权限为 `contents: read`；有草稿判断、ubuntu runner、
#         较短的超时和两个步骤（按 head sha 检出完整历史；带 `shell: bash` 且 BASE_REF 来自 github.base_ref 的合并步骤），步骤的键只在
#         name、uses、if、with、env、shell、run 之内，因此没有 `continue-on-error`；两个步骤都有事件判断；`changes` 需要门禁（标量或列表）、保留
#         草稿判断，且其 `if` 中没有 always()、failure()、cancelled()。合并步骤的 run 块用 shellcheck 检查（它不在 scripts/ 下，shellcheck job 看不到）。
#         job 名称与 scripts/ci-changes.sh 的 jq 过滤所排除的名称一致：用真实的过滤表达式处理一个按工作流文件中的名称命名门禁的 job 列表。
#      2. 行为：像 GitHub 一样用 `bash -eo pipefail` 并设置 BASE_REF，在一次性仓库中运行该 run 块：裸仓库 `origin`，以及扮演 PR head 的克隆
#         （分离 HEAD，与按 sha 检出一致）。所有夹具都没有 scripts/ 目录：门禁必须能用于在它出现之前切出的 head。用例：干净合并；冲突（"Conflicting
#         files:" 下的列表逐字比较）；干净运行后基准分支前进；head 已是最新；head 严格落后于基准分支（快进不得移动 HEAD）；未给或为空的基准分支；
#         基准分支在 origin 上存在但未取到；基准分支哪里都没有；历史不相关；进行中的合并（拒绝并保留）；未跟踪文件（不拒绝）。未被拒绝的运行结束后，
#         检出目录必须保持原样（HEAD 不变、工作区干净、没有进行中的合并）。
#      需要 git、python3、jq 和 shellcheck；没有 shellcheck 或 jq 时以退出码 2 停止并说明。
set -u
SRC="$(cd "$(dirname "$0")/.." && pwd)"
WORKFLOW="${WORKFLOW:-$SRC/.github/workflows/ios.yml}"
CI_CHANGES="${CI_CHANGES:-$SRC/scripts/ci-changes.sh}"
T="$(mktemp -d "${TMPDIR:-/tmp}/cyl-merge-test.XXXXXX")"
trap 'rm -rf "$T"' EXIT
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
# [EN] A small parser for the block YAML of a workflow (mappings, sequences, block scalars, flow lists); it writes the run block of the gate's merge step
#      to $T/gate.sh, the job name to $T/gate-name, and one "ok ..." or "FAIL ..." line per check to $T/structure.out. Exit 3: no such step.
# [CN] 解析工作流块式 YAML 的小解析器（映射、序列、块标量、流式列表）；把门禁合并步骤的 run 块写入 $T/gate.sh，job 名称写入 $T/gate-name，每项检查
#      一行 "ok ..." 或 "FAIL ..." 写入 $T/structure.out。退出码 3：找不到该步骤。
cat > "$T/structure.py" <<'PYEOF'
import re, sys
path, out = sys.argv[1], sys.argv[2]
raw = open(path).read().split('\n')
n = len(raw)
def ind(l): return len(l) - len(l.lstrip(' '))
def skip(l): return l.strip() == '' or l.strip().startswith('#')
def nxt(i):
    while i < n and skip(raw[i]): i += 1
    return i
KEY = re.compile(r'^([A-Za-z0-9_.$\-{}]+(?: [A-Za-z0-9_.$\-{}]+)*):(?:\s+(.*))?$')
def scalar(v):
    v = v.strip()
    if len(v) >= 2 and v[0] == v[-1] and v[0] in '"\'': return v[1:-1]
    if v.startswith('[') and v.endswith(']'): return [x.strip().strip('"\'') for x in v[1:-1].split(',') if x.strip()]
    return v
def parse(i, level):
    i = nxt(i)
    return parse_seq(i, level) if raw[i].strip().startswith('-') else parse_map(i, level)
def parse_map(i, level):
    d = {}
    while True:
        i = nxt(i)
        if i >= n or ind(raw[i]) != level or raw[i].strip().startswith('-'): return d, i
        m = KEY.match(raw[i].strip())
        if not m: return d, i
        key, val = m.group(1), m.group(2)
        if val in ('|', '|-', '|+', '>', '>-'):
            j = i + 1; body = []
            while j < n and (raw[j].strip() == '' or ind(raw[j]) > level): body.append(raw[j]); j += 1
            base = min([ind(l) for l in body if l.strip()] or [0])
            d[key] = '\n'.join(l[base:] if l.strip() else '' for l in body).rstrip('\n') + '\n'
            i = j
        elif val is None or val == '' or val.startswith('#'):
            j = nxt(i + 1)
            if j < n and (ind(raw[j]) > level or (ind(raw[j]) == level and raw[j].strip().startswith('-'))):
                d[key], i = parse(j, ind(raw[j]))
            else:
                d[key] = None; i = i + 1
        else:
            d[key] = scalar(val); i += 1
def parse_seq(i, level):
    items = []
    while True:
        i = nxt(i)
        if i >= n or ind(raw[i]) != level or not raw[i].strip().startswith('-'): return items, i
        text = raw[i].strip()
        rest = text[1:].lstrip()
        newlevel = level + (len(text) - len(rest))
        raw[i] = ' ' * newlevel + rest
        if KEY.match(rest):
            item, i = parse_map(i, newlevel)
        else:
            item = scalar(rest); i += 1
        items.append(item)
tree, _ = parse(nxt(0), 0)
res = []
def chk(what, cond): res.append(('ok ' if cond else 'FAIL ') + what)
DRAFT = "github.event_name != 'pull_request' || github.event.pull_request.draft == false"
EVENT = "github.event_name == 'pull_request'"
jobs = tree.get('jobs') or {}
names = list(jobs)
chk('the gate is the first job (jobs: %s)' % names[:2], names[:1] == ['conflict-gate'])
g = jobs.get('conflict-gate') or {}
chk('gate keys are exactly name, if, runs-on, timeout-minutes, permissions, steps (found %s)' % sorted(g), set(g) == {'name', 'if', 'runs-on', 'timeout-minutes', 'permissions', 'steps'})
chk('gate name starts with "Merge conflicts"', str(g.get('name', '')).startswith('Merge conflicts'))
chk('gate has the draft guard', g.get('if') == DRAFT)
chk('gate runs on ubuntu', str(g.get('runs-on', '')).startswith('ubuntu-'))
t = str(g.get('timeout-minutes', ''))
chk('gate has a timeout of 1 to 30 minutes', t.isdigit() and 1 <= int(t) <= 30)
chk('gate permissions are exactly contents: read (found %s)' % g.get('permissions'), g.get('permissions') == {'contents': 'read'})
steps = g.get('steps') or []
chk('gate has two steps', len(steps) == 2)
ALLOWED = {'name', 'uses', 'if', 'with', 'env', 'shell', 'run'}
for k, st in enumerate(steps):
    chk('step %d keys are within name, uses, if, with, env, shell, run (found %s)' % (k, sorted(st)), set(st) <= ALLOWED)
    chk('step %d has the event test' % k, st.get('if') == EVENT)
co = steps[0] if steps else {}
chk('step 0 is the checkout action', str(co.get('uses', '')).startswith('actions/checkout@'))
chk('step 0 checks out the head sha with full history (found %s)' % co.get('with'), co.get('with') == {'ref': '${{ github.event.pull_request.head.sha }}', 'fetch-depth': '0'})
mg = steps[1] if len(steps) > 1 else {}
STEP = 'Merge the base branch into the pull request head'
chk('step 1 is "%s"' % STEP, mg.get('name') == STEP)
chk('step 1 runs with shell: bash', mg.get('shell') == 'bash')
chk('step 1 env is exactly BASE_REF from github.base_ref (found %s)' % mg.get('env'), mg.get('env') == {'BASE_REF': '${{ github.base_ref }}'})
chk('step 1 has a run block', isinstance(mg.get('run'), str) and mg.get('run').strip() != '')
ch = jobs.get('changes') or {}
needs = ch.get('needs')
chk('changes needs conflict-gate (found %s)' % needs, needs == 'conflict-gate' or (isinstance(needs, list) and 'conflict-gate' in needs))
chk('changes keeps the draft guard and has no always(), failure() or cancelled() (found %s)' % ch.get('if'),
    isinstance(ch.get('if'), str) and DRAFT in ch['if'] and not re.search(r'always\(\)|failure\(\)|cancelled\(\)', ch['if']))
chk('changes has no continue-on-error', 'continue-on-error' not in ch)
open(out, 'w').write('\n'.join(res) + '\n')
if isinstance(mg.get('run'), str) and mg.get('name') == STEP:
    open(out + '.gate.sh', 'w').write(mg['run'])
open(out + '.gate-name', 'w').write(str(g.get('name', '')))
if mg.get('name') != STEP: sys.exit(3)
PYEOF
if ! python3 -I "$T/structure.py" "$WORKFLOW" "$T/structure.out"; then
    cat "$T/structure.out" 2> /dev/null
    echo "FAIL: no step 'Merge the base branch into the pull request head' with a run block in the second job of $WORKFLOW"
    exit 1
fi
mv "$T/structure.out.gate.sh" "$T/gate.sh"
gate_name="$(cat "$T/structure.out.gate-name")"
while IFS= read -r line; do
    case "$line" in
        "ok "*) ok ;;
        *) bad "structure: ${line#FAIL }" ;;
    esac
done < "$T/structure.out"
# [EN] The gate step's commands under shellcheck, as bash. [CN] 用 shellcheck 按 bash 检查门禁步骤的命令。
{ echo "# shellcheck shell=bash"; cat "$T/gate.sh"; } > "$T/gate-lint.sh"
if shellcheck "$T/gate-lint.sh" > "$T/shellcheck.out" 2>&1; then ok; else bad "the run block of the gate step fails shellcheck: $(cat "$T/shellcheck.out")"; fi
# [EN] The real jq filter of ci-changes.sh on a job list whose gate has the name read from the workflow: the gate must not count as a succeeded job.
# [CN] 用 ci-changes.sh 中真实的 jq 过滤处理一个门禁名称取自工作流文件的 job 列表：门禁不得算作成功的 job。
filter="$(sed -n "s/.*--jq '\(\[\.jobs.*length\)'.*/\1/p" "$CI_CHANGES")"
if [[ -z "$filter" ]]; then
    bad "no jq filter found in $CI_CHANGES"
else
    counted="$(printf '{"jobs":[{"name":"changes (documents only?)","conclusion":"success"},{"name":"%s","conclusion":"success"}]}' "$gate_name" | jq "$filter" 2>&1)"
    if [[ "$counted" = "0" ]]; then ok; else bad "ci-changes.sh counts the gate '$gate_name' as a succeeded job (jq gave '$counted', want 0)"; fi
    counted="$(printf '{"jobs":[{"name":"changes (documents only?)","conclusion":"success"},{"name":"SwiftPM lint","conclusion":"success"}]}' | jq "$filter" 2>&1)"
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

# 11. An untracked file is not a reason to refuse. 未跟踪文件不是拒绝的理由。
newhead "$T/h12" || exit 1
base_commit "base: b.txt for the untracked case" b.txt "base b, once more"
git_t -C "$T/h12" fetch -q origin
printf 'scratch\n' > "$T/h12/untracked.txt"
run "untracked file" "$T/h12" master
if [[ $rc -eq 0 && "$(cat "$T/h12/untracked.txt")" = "scratch" ]]; then ok; else bad "untracked file: exit $rc, want 0 and the file kept: $out"; fi

echo "$pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
