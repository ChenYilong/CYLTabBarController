#!/usr/bin/env python3
# Run: python3 scripts/ci-workflow-structure.py < .github/workflows/ios.yml
#
# [EN] Reads a workflow on standard input as a tree (block mappings and sequences, `|` and `>` scalars, flow lists, quotes, trailing comments,
#      any indent, CRLF) and checks what keeps the merge gate (rule 25 of docs/instructions/ci-cd.md) in front of the other jobs. The checks:
#      the whole file is read; the job `conflict-gate` has exactly the draft guard as its `if`, no `continue-on-error`, and in its two steps
#      (the checkout and "Merge the base branch into the pull request head") no `continue-on-error`, the `if` `github.event_name == 'pull_request'`
#      on the merge step (and on the checkout step when it has one), `BASE_REF` from `github.base_ref`, and the checkout `ref` (the head sha) and
#      `fetch-depth: 0` (other `with` keys and other steps are not compared); `changes` needs `conflict-gate`, has exactly the draft guard and no
#      `continue-on-error`; for each of the two gate test scripts at least one step runs it, and no such step and no job with such a step has
#      `continue-on-error`; no job except the stop-* jobs uses always(), cancelled(), failure() or success() in its job-level `if`; each stop-*
#      job needs only its own job. Standard library only. It prints one JSON object: "checks" (one "ok ..." or "FAIL ..." line per check),
#      "gate_name" (name of the job conflict-gate) and "gate_sh" (the run block of the merge step, or null). A shape it cannot read (for example
#      a first line `---` or a multi-line `if`) turns the check red or stops it with exit 2 and one line on standard error: edit the helper then.
# [CN] 从标准输入把工作流读成树（块式映射与序列、`|` 与 `>` 标量、流式列表、引号、行尾注释、任意缩进、CRLF），并检查让合并门禁位于其他 job 之前的条件。检查项：
#      整个文件被读完；job `conflict-gate` 的 `if` 恰为草稿判断且没有 `continue-on-error`，其两个步骤（检出与 "Merge the base branch into the pull request head"）
#      没有 `continue-on-error`，合并步骤（以及有 `if` 的检出步骤）的 `if` 为 `github.event_name == 'pull_request'`，`BASE_REF` 取自 `github.base_ref`，
#      检出的 `ref`（head sha）与 `fetch-depth: 0`（`with` 中的其他键与其他步骤不比较）；`changes` 需要 `conflict-gate`、`if` 恰为草稿判断且没有
#      `continue-on-error`；两个门禁测试脚本各至少有一个步骤运行它，这样的步骤及含有这样步骤的 job 没有 `continue-on-error`；除 stop-* job 外，任何 job 的
#      job 级 `if` 都不使用 always()、cancelled()、failure()、success()；每个 stop-* job 只需要它自己的那个 job。仅用标准库。输出一个 JSON 对象："checks"（每项检查一行
#      "ok ..." 或 "FAIL ..."）、"gate_name"（job conflict-gate 的名称）、"gate_sh"（合并步骤的 run 块，找不到时为 null）。读不懂的写法（例如首行 `---` 或多行 `if`）
#      会使检查变红或以退出码 2 停止并在标准错误输出一行：此时应修改本辅助脚本。
import json
import os
import re
import sys


def stop(exc_type, exc, tb):
    sys.stderr.write('ci-workflow-structure.py: the workflow has a shape this reader does not read (%s); nothing was checked\n' % exc_type.__name__)
    sys.stderr.flush()
    os._exit(2)


sys.excepthook = stop
raw = sys.stdin.read().splitlines()
n = len(raw)
BLOCK_STYLES = ('|', '|-', '|+', '>', '>-', '>+')
KEYCHARS = re.compile(r'^[A-Za-z0-9_.$\-{} ]+$')


def ind(line):
    return len(line) - len(line.lstrip(' '))


def nxt(i):
    while i < n and (raw[i].strip() == '' or raw[i].strip().startswith('#')):
        i += 1
    return i


def split_key(text):
    """[EN] (key, value) of a `key: value` or `key:` line, or None when the line is not a mapping entry. [CN] `key: value` 或 `key:` 行的 (键, 值)；不是映射项时为 None。"""
    if text.endswith(':'):
        key, value = text[:-1], None
    else:
        key, sep, value = text.partition(': ')
        if not sep:
            return None
        value = value.strip()
    key = key.rstrip()
    return (key, value) if key and KEYCHARS.match(key) else None


def scalar(v):
    v = v.strip()
    if v[:1] in '"\'' and v.find(v[0], 1) > 0:
        return v[1:v.find(v[0], 1)]
    v = v.split(' #')[0].strip()
    if v.startswith('[') and v.endswith(']'):
        return [x.strip().strip('"\'') for x in v[1:-1].split(',') if x.strip()]
    return v


def block_scalar(i, level, style):
    """[EN] Read the lines of a `|` or `>` scalar that starts after line i; returns (text, next line). [CN] 读取第 i 行之后开始的 `|` 或 `>` 标量的各行；返回 (文本, 下一行)。"""
    j = i + 1
    body = []
    while j < n and (raw[j].strip() == '' or ind(raw[j]) > level):
        body.append(raw[j])
        j += 1
    base = min([ind(x) for x in body if x.strip()] or [0])
    lines = [x[base:] if x.strip() else '' for x in body]
    if style.startswith('>'):
        return ' '.join(x.strip() for x in lines if x.strip()), j
    return '\n'.join(lines).rstrip('\n') + '\n', j


def parse(i, level):
    i = nxt(i)
    return parse_seq(i, level) if raw[i].strip().startswith('-') else parse_map(i, level)


def nested(i, level):
    """[EN] The value of a key with nothing after the colon: a nested block, or None; returns (value, next line). [CN] 冒号后没有内容的键的值：嵌套块或 None；返回 (值, 下一行)。"""
    j = nxt(i + 1)
    if j < n and (ind(raw[j]) > level or (ind(raw[j]) == level and raw[j].strip().startswith('-'))):
        return parse(j, ind(raw[j]))
    return None, i + 1


def parse_map(i, level):
    d = {}
    while True:
        i = nxt(i)
        if i >= n or ind(raw[i]) != level or raw[i].strip().startswith('-'):
            return d, i
        entry = split_key(raw[i].strip())
        if not entry:
            return d, i
        key, val = entry
        if val is not None and val.split('#')[0].strip() in BLOCK_STYLES:
            d[key], i = block_scalar(i, level, val.strip())
        elif val is None or val == '' or val.startswith('#'):
            d[key], i = nested(i, level)
        else:
            d[key] = scalar(val)
            i += 1


def parse_seq(i, level):
    items = []
    while True:
        i = nxt(i)
        if i >= n or ind(raw[i]) != level or not raw[i].strip().startswith('-'):
            return items, i
        text = raw[i].strip()
        rest = text[1:].lstrip()
        newlevel = level + (len(text) - len(rest))
        raw[i] = ' ' * newlevel + rest
        if split_key(rest):
            item, i = parse_map(i, newlevel)
        else:
            item = scalar(rest)
            i += 1
        items.append(item)


def norm(v):
    """[EN] An expression without its `${{ }}` and with single spaces. [CN] 去掉 `${{ }}` 并把空白合并为单个空格的表达式。"""
    if not isinstance(v, str):
        return v
    v = v.strip()
    if v.startswith('${{') and v.endswith('}}'):
        v = v[3:-2]
    return ' '.join(v.split())


DRAFT = "github.event_name != 'pull_request' || github.event.pull_request.draft == false"
STEP = 'Merge the base branch into the pull request head'
EVENT = "github.event_name == 'pull_request'"
tree, end = parse(nxt(0), 0)
jobs = tree['jobs']
res = []


def chk(what, cond):
    res.append(('ok ' if cond else 'FAIL ') + what)


def needs_of(job):
    nd = jobs[job].get('needs')
    return [nd] if isinstance(nd, str) else (nd or [])


chk('the whole file is read (parsing stopped at line %d)' % (end + 1), nxt(end) >= n)
g = jobs.get('conflict-gate') or {}
chk('the job conflict-gate has exactly the draft guard as its if and no continue-on-error (if: %s)' % g.get('if'),
    norm(g.get('if')) == DRAFT and 'continue-on-error' not in g)
ch = jobs.get('changes') or {}
chk('changes needs conflict-gate (found %s)' % ch.get('needs'), 'conflict-gate' in ([ch['needs']] if isinstance(ch.get('needs'), str) else ch.get('needs') or []))
chk('changes has exactly the draft guard as its if and no continue-on-error (if: %s)' % ch.get('if'),
    norm(ch.get('if')) == DRAFT and 'continue-on-error' not in ch)
for script in ('test-ci-merge-conflicts.sh', 'test-ci-changes.sh'):
    found = [(j, st) for j, job in jobs.items() for st in job.get('steps') or [] if script in str(st.get('run', ''))]
    bad = [j for j, st in found if 'continue-on-error' in st or 'continue-on-error' in jobs[j]]
    chk('a step runs %s and neither the step nor its job has continue-on-error (steps found: %d, bad: %s)' % (script, len(found), bad), found and not bad)
# [EN] A job that runs after a failed or cancelled job would run after a failed gate: only the stop-* jobs may use these functions in their job-level if.
# [CN] 在失败或取消的 job 之后仍运行的 job，也会在门禁失败后运行：只有 stop-* job 可以在 job 级 `if` 中使用这些函数。
status = [j for j, job in jobs.items() if not j.startswith('stop-') and re.search(r'always\(\)|cancelled\(\)|failure\(\)|success\(\)', str(job.get('if', '')), re.I)]
chk('no job except the stop-* jobs uses always(), cancelled(), failure() or success() in its if (found: %s)' % status, not status)
badstop = [j for j in jobs if j.startswith('stop-') and needs_of(j) != [j[5:]]]
chk('every stop-* job needs only its own job (found: %s)' % badstop, not badstop)
steps = g.get('steps') or []
mg = [s for s in steps if s.get('name') == STEP]
co = [s for s in steps if str(s.get('uses', '')).startswith('actions/checkout@')]
chk('the gate has a checkout step and one merge step, neither with continue-on-error (found %d, %d)' % (len(co), len(mg)),
    len(co) == 1 and len(mg) == 1 and not any('continue-on-error' in s for s in co + mg))
chk('the merge step has if: %s, the checkout step that or none' % EVENT,
    len(mg) == 1 and norm(mg[0].get('if')) == EVENT and len(co) == 1 and norm(co[0].get('if')) in (None, EVENT))
chk('the merge step has BASE_REF from github.base_ref', len(mg) == 1 and isinstance(mg[0].get('env'), dict)
    and norm(mg[0]['env'].get('BASE_REF', '')).replace('github.event.pull_request.base.ref', 'github.base_ref') == 'github.base_ref')
w = co[0].get('with') if len(co) == 1 else None
chk('the checkout has ref github.event.pull_request.head.sha and fetch-depth 0 (found %s)' % w, isinstance(w, dict)
    and norm(w.get('ref', '')) == 'github.event.pull_request.head.sha' and str(w.get('fetch-depth')) == '0')
gate_sh = mg[0].get('run') if mg and isinstance(mg[0].get('run'), str) else None
print(json.dumps({'checks': res, 'gate_name': str(g.get('name', '')), 'gate_sh': gate_sh}))
