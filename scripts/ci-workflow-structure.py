#!/usr/bin/env python3
# Run: python3 scripts/ci-workflow-structure.py < .github/workflows/ios.yml
#
# [EN] Reads the block YAML of .github/workflows/ios.yml as a tree (mappings, sequences, `|` and `>` scalars, flow lists and flow maps, quotes,
#      trailing comments, any indent, CRLF) and checks the merge gate (rule 25 of docs/instructions/ci-cd.md). Standard library only.
#      Reads the file on standard input and prints one JSON object: "checks" (one "ok ..." or "FAIL ..." line per check), "gate_name" (name of the job
#      conflict-gate) and "gate_sh" (the run block of the merge step, or null when that step is missing). It opens no file.
#      Used by scripts/test-ci-merge-conflicts.sh and scripts/test-ci-changes.sh. It reads the forms ios.yml uses and their cheap equivalents; any
#      other YAML form (anchors, a multi-line flow collection, a tab) is not read and shows as a FAIL, never as a pass.
# [CN] 把 .github/workflows/ios.yml 的块式 YAML 读成树（映射、序列、`|` 与 `>` 标量、流式列表与流式映射、引号、行尾注释、任意缩进、CRLF），
#      并检查合并门禁（docs/instructions/ci-cd.md 规则 25）。仅用标准库。从标准输入读取文件，输出一个 JSON 对象："checks"（每项检查一行
#      "ok ..." 或 "FAIL ..."）、"gate_name"（job conflict-gate 的名称）、"gate_sh"（合并步骤的 run 块；找不到该步骤时为 null）。不打开任何文件。
#      供 scripts/test-ci-merge-conflicts.sh 与 scripts/test-ci-changes.sh 使用。读取 ios.yml 用到的写法及其简单等价写法；其他 YAML 写法
#      （锚点、多行流式集合、制表符）不读取，显示为 FAIL，不会显示为通过。
import json
import re
import sys

raw = sys.stdin.read().splitlines()
n = len(raw)


def ind(line):
    return len(line) - len(line.lstrip(' '))


def skip(line):
    return line.strip() == '' or line.strip().startswith('#')


def nxt(i):
    while i < n and skip(raw[i]):
        i += 1
    return i


BLOCK_STYLES = ('|', '|-', '|+', '>', '>-', '>+')
KEYCHARS = re.compile(r'^[A-Za-z0-9_.$\-{} ]+$')


def split_key(text):
    """(key, value) of a `key: value` or `key:` line, or None when the line is not a mapping entry."""
    if text.endswith(':'):
        key, value = text[:-1], None
    else:
        key, sep, value = text.partition(': ')
        if not sep:
            return None
        value = value.strip()
    return (key, value) if key and KEYCHARS.match(key) else None


def unquote(v):
    """The text of a quoted scalar (a comment after the closing quote is dropped), or None when v is not quoted."""
    if not v or v[0] not in '"\'':
        return None
    end = v.find(v[0], 1)
    while v[0] == '"' and end > 0 and v[end - 1] == '\\':
        end = v.find('"', end + 1)
    if end < 0:
        return None
    rest = v[end + 1:].strip()
    return v[1:end] if rest == '' or rest.startswith('#') else None


def scalar(v):
    v = v.strip()
    q = unquote(v)
    if q is not None:
        return q
    v = v.split(' #')[0].split('\t#')[0].strip()
    if v.startswith('[') and v.endswith(']'):
        return [x.strip().strip('"\'') for x in v[1:-1].split(',') if x.strip()]
    if v.startswith('{') and v.endswith('}'):
        d = {}
        for part in v[1:-1].split(','):
            if ':' in part:
                k, _, val = part.partition(':')
                d[k.strip().strip('"\'')] = val.strip().strip('"\'')
        return d
    return v


def parse(i, level):
    i = nxt(i)
    return parse_seq(i, level) if raw[i].strip().startswith('-') else parse_map(i, level)


def block_scalar(i, level, style):
    """Read the lines of a `|` or `>` scalar that starts after line i; returns (text, next line)."""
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


def nested(i, level):
    """The value of a key with nothing after the colon: a nested block, or None; returns (value, next line)."""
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
    """An expression without its `${{ }}` and with single spaces; `base.ref` read as `base_ref`."""
    if not isinstance(v, str):
        return v
    v = v.strip()
    if v.startswith('${{') and v.endswith('}}'):
        v = v[3:-2]
    v = ' '.join(v.split())
    return v.replace('github.event.pull_request.base.ref', 'github.base_ref')


tree, end = parse(nxt(0), 0)
res = []


def chk(what, cond):
    res.append(('ok ' if cond else 'FAIL ') + what)


chk('the whole file is read (parsing stopped at line %d)' % (end + 1), nxt(end) >= n)

DRAFT = "github.event_name != 'pull_request' || github.event.pull_request.draft == false"
EVENT = "github.event_name == 'pull_request'"
STEP = 'Merge the base branch into the pull request head'
jobs = tree.get('jobs') or {}
names = list(jobs)
chk('the gate is the first job (jobs: %s)' % names[:2], names[:1] == ['conflict-gate'])
g = jobs.get('conflict-gate') or {}
chk('gate keys are exactly name, if, runs-on, timeout-minutes, permissions, steps (found %s)' % sorted(g),
    set(g) == {'name', 'if', 'runs-on', 'timeout-minutes', 'permissions', 'steps'})
chk('gate name starts with "Merge conflicts"', str(g.get('name', '')).startswith('Merge conflicts'))
chk('gate has the draft guard', norm(g.get('if')) == DRAFT)
chk('gate runs on ubuntu', str(g.get('runs-on', '')).startswith('ubuntu-'))
t = str(g.get('timeout-minutes', ''))
chk('gate has a timeout of 1 to 30 minutes', t.isdigit() and 1 <= int(t) <= 30)
chk('gate permissions are exactly contents: read (found %s)' % g.get('permissions'), g.get('permissions') == {'contents': 'read'})
steps = g.get('steps') or []
chk('gate has two steps', len(steps) == 2)
ALLOWED = {'id', 'name', 'uses', 'if', 'with', 'env', 'shell', 'run'}
for k, st in enumerate(steps):
    chk('step %d keys are within id, name, uses, if, with, env, shell, run (found %s)' % (k, sorted(st)), set(st) <= ALLOWED)
    chk('step %d has the event test' % k, norm(st.get('if')) == EVENT)
co = steps[0] if steps else {}
chk('step 0 is the checkout action', str(co.get('uses', '')).startswith('actions/checkout@'))
# [EN] `persist-credentials: false` is the one extra key accepted (hardening). [CN] 唯一额外接受的键是 `persist-credentials: false`（加固）。
cw = {k: norm(v) for k, v in co['with'].items()} if isinstance(co.get('with'), dict) else None
if cw is not None and cw.get('persist-credentials') == 'false':
    del cw['persist-credentials']
chk('step 0 checks out the head sha with full history (found %s)' % co.get('with'),
    cw == {'ref': 'github.event.pull_request.head.sha', 'fetch-depth': '0'})
mg = steps[1] if len(steps) > 1 else {}
chk('step 1 is "%s"' % STEP, mg.get('name') == STEP)
chk('step 1 runs with shell: bash', mg.get('shell') == 'bash')
chk('step 1 env is exactly BASE_REF from github.base_ref (found %s)' % mg.get('env'),
    isinstance(mg.get('env'), dict) and {k: norm(v) for k, v in mg['env'].items()} == {'BASE_REF': 'github.base_ref'})
chk('step 1 has a run block', isinstance(mg.get('run'), str) and mg.get('run').strip() != '')
ch = jobs.get('changes') or {}
needs = ch.get('needs')
chk('changes needs conflict-gate (found %s)' % needs, needs == 'conflict-gate' or (isinstance(needs, list) and 'conflict-gate' in needs))
chk('changes has exactly the draft guard as its if (found %s)' % ch.get('if'), norm(ch.get('if')) == DRAFT)
chk('changes has no continue-on-error', 'continue-on-error' not in ch)


def needs_of(job):
    nd = (jobs.get(job) or {}).get('needs')
    return [nd] if isinstance(nd, str) else (nd or [])


def reaches_changes(job, seen=()):
    return any(x == 'changes' or (x not in seen and x in jobs and reaches_changes(x, seen + (job,))) for x in needs_of(job))


others = [j for j in names if j not in ('conflict-gate', 'changes')]
loose = [j for j in others if not reaches_changes(j)]
chk('every other job needs changes, directly or through another job (without: %s)' % loose, not loose)
# [EN] CI runs both tests, with no way to ignore a failure. [CN] CI 运行这两个测试，且失败不能被忽略。
sc = jobs.get('shellcheck') or {}
chk('the shellcheck job has no continue-on-error', 'continue-on-error' not in sc)
chk('the shellcheck job runs on ubuntu, needs changes and has the changes condition (found %s, %s, %s)' % (sc.get('runs-on'), sc.get('needs'), sc.get('if')),
    str(sc.get('runs-on', '')).startswith('ubuntu-') and 'changes' in needs_of('shellcheck') and norm(sc.get('if')) == "needs.changes.outputs.code == 'true'")
# [EN] A job that runs after a failed or cancelled job would run after a failed gate: only the stop-* jobs (and changes, which has the draft guard) may use these functions.
# [CN] 在失败或取消的 job 之后仍运行的 job，也会在门禁失败后运行：只有 stop-* job（以及带草稿判断的 changes）可以使用这些函数。
status = [j for j in names if j not in ('changes',) and not j.startswith('stop-') and re.search(r'always\(\)|cancelled\(\)|failure\(\)', str((jobs[j] or {}).get('if', '')))]
chk('no job except the stop-* jobs uses always(), cancelled() or failure() in its if (found: %s)' % status, not status)
for script in ('test-ci-merge-conflicts.sh', 'test-ci-changes.sh'):
    found = [s for s in (sc.get('steps') or []) if isinstance(s.get('run'), str) and s['run'].strip() in ('bash scripts/' + script, 'bash ./scripts/' + script)]
    chk('the shellcheck job runs `bash scripts/%s` as its own step, no `|| true` (found %d)' % (script, len(found)),
        len(found) == 1 and 'continue-on-error' not in found[0] and 'if' not in found[0])
types = ((tree.get('on') or {}).get('pull_request') or {}).get('types')
chk('the pull_request trigger has ready_for_review (found %s)' % types, isinstance(types, list) and 'ready_for_review' in types)

gate_sh = mg['run'] if mg.get('name') == STEP and isinstance(mg.get('run'), str) else None
print(json.dumps({'checks': res, 'gate_name': str(g.get('name', '')), 'gate_sh': gate_sh}))
