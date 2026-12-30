#!/usr/bin/env python3
# Run: python3 scripts/ci-workflow-structure.py <workflow.yml> <output-directory>
#
# [EN] Reads the block YAML of .github/workflows/ios.yml as a tree (mappings, sequences, `|` and `>` scalars, flow lists and flow maps, quotes,
#      trailing comments, any indent, CRLF) and checks the merge gate (rule 25 of docs/instructions/ci-cd.md). Standard library only.
#      Writes to the output directory: structure.out (one "ok ..." or "FAIL ..." line per check), gate-name (name of the job conflict-gate) and
#      gate.sh (the run block of the merge step). Exit 0: the file was read, check structure.out; exit 3: the merge step was not found.
#      Used by scripts/test-ci-merge-conflicts.sh and scripts/test-ci-changes.sh. It reads the forms ios.yml uses and their cheap equivalents; any
#      other YAML form (anchors, a multi-line flow collection, a tab) is not read and shows as a FAIL, never as a pass.
# [CN] 把 .github/workflows/ios.yml 的块式 YAML 读成树（映射、序列、`|` 与 `>` 标量、流式列表与流式映射、引号、行尾注释、任意缩进、CRLF），
#      并检查合并门禁（docs/instructions/ci-cd.md 规则 25）。仅用标准库。向输出目录写入：structure.out（每项检查一行 "ok ..." 或 "FAIL ..."）、
#      gate-name（job conflict-gate 的名称）、gate.sh（合并步骤的 run 块）。退出码 0：文件已读取，看 structure.out；3：找不到合并步骤。
#      供 scripts/test-ci-merge-conflicts.sh 与 scripts/test-ci-changes.sh 使用。读取 ios.yml 用到的写法及其简单等价写法；其他 YAML 写法
#      （锚点、多行流式集合、制表符）不读取，显示为 FAIL，不会显示为通过。
import os
import re
import sys

path, outdir = sys.argv[1], sys.argv[2]
raw = open(path, newline='').read().splitlines()
n = len(raw)


def ind(line):
    return len(line) - len(line.lstrip(' '))


def skip(line):
    return line.strip() == '' or line.strip().startswith('#')


def nxt(i):
    while i < n and skip(raw[i]):
        i += 1
    return i


KEY = re.compile(r'^([A-Za-z0-9_.$\-{}]+(?: [A-Za-z0-9_.$\-{}]+)*):(?:\s+(.*))?$')
QUOTED = re.compile(r'''^("(?:[^"\\]|\\.)*"|'[^']*')\s*(?:#.*)?$''')


def scalar(v):
    v = v.strip()
    m = QUOTED.match(v)
    if m:
        return m.group(1)[1:-1]
    v = re.split(r'\s+#', v)[0].strip()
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


def parse_map(i, level):
    d = {}
    while True:
        i = nxt(i)
        if i >= n or ind(raw[i]) != level or raw[i].strip().startswith('-'):
            return d, i
        m = KEY.match(raw[i].strip())
        if not m:
            return d, i
        key, val = m.group(1), m.group(2)
        if val is not None and re.match(r'^[|>][-+]?\s*(#.*)?$', val):
            j = i + 1
            body = []
            while j < n and (raw[j].strip() == '' or ind(raw[j]) > level):
                body.append(raw[j])
                j += 1
            base = min([ind(x) for x in body if x.strip()] or [0])
            lines = [x[base:] if x.strip() else '' for x in body]
            if val.startswith('>'):
                d[key] = ' '.join(x.strip() for x in lines if x.strip())
            else:
                d[key] = '\n'.join(lines).rstrip('\n') + '\n'
            i = j
        elif val is None or val == '' or val.startswith('#'):
            j = nxt(i + 1)
            if j < n and (ind(raw[j]) > level or (ind(raw[j]) == level and raw[j].strip().startswith('-'))):
                d[key], i = parse(j, ind(raw[j]))
            else:
                d[key] = None
                i += 1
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
        if KEY.match(rest):
            item, i = parse_map(i, newlevel)
        else:
            item = scalar(rest)
            i += 1
        items.append(item)


def norm(v):
    """An expression without its `${{ }}` and with single spaces; `base.ref` read as `base_ref`."""
    if not isinstance(v, str):
        return v
    v = re.sub(r'^\$\{\{\s*(.*?)\s*\}\}$', r'\1', v.strip())
    v = re.sub(r'\s+', ' ', v)
    return v.replace('github.event.pull_request.base.ref', 'github.base_ref')


tree, _ = parse(nxt(0), 0)
res = []


def chk(what, cond):
    res.append(('ok ' if cond else 'FAIL ') + what)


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
chk('step 0 checks out the head sha with full history (found %s)' % co.get('with'),
    isinstance(co.get('with'), dict) and {k: norm(v) for k, v in co['with'].items()} == {'ref': 'github.event.pull_request.head.sha', 'fetch-depth': '0'})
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
for script in ('test-ci-merge-conflicts.sh', 'test-ci-changes.sh'):
    found = [s for s in (sc.get('steps') or []) if isinstance(s.get('run'), str) and s['run'].strip() == 'bash scripts/' + script]
    chk('the shellcheck job runs `bash scripts/%s` as its own step, no `|| true` (found %d)' % (script, len(found)),
        len(found) == 1 and 'continue-on-error' not in found[0] and 'if' not in found[0])
types = ((tree.get('on') or {}).get('pull_request') or {}).get('types')
chk('the pull_request trigger has ready_for_review (found %s)' % types, isinstance(types, list) and 'ready_for_review' in types)

os.makedirs(outdir, exist_ok=True)
open(os.path.join(outdir, 'structure.out'), 'w').write('\n'.join(res) + '\n')
open(os.path.join(outdir, 'gate-name'), 'w').write(str(g.get('name', '')))
if mg.get('name') == STEP and isinstance(mg.get('run'), str):
    open(os.path.join(outdir, 'gate.sh'), 'w').write(mg['run'])
else:
    sys.exit(3)
