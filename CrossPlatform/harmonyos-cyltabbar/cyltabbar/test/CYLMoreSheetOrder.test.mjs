// [EN] CYLMoreSheetOrder.ts, the tab order rules of docs/More-Sheet.md ("Order model"), against the shared cases of
//      docs/More-Sheet-Cases.json (and the layout table of docs/PlusButton-Symmetry-Cases.json), counted as
//      `node docs/More-Sheet-Cases.check.js` counts them. Node 22.18+: node --test <this folder>/*.test.mjs
// [CN] 用 docs/More-Sheet-Cases.json 的共享用例（以及 docs/PlusButton-Symmetry-Cases.json 的布局表）检查
//      CYLMoreSheetOrder.ts（docs/More-Sheet.md「Order model」的 Tab 顺序规则），计数方式与
//      `node docs/More-Sheet-Cases.check.js` 相同。Node 22.18+。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import './cyl-ts-import.mjs';

const model = await import('../src/main/ets/CYLMoreSheetOrder.ts');

const read = (name) => JSON.parse(readFileSync(new URL(`../../../../docs/${name}`, import.meta.url), 'utf8'));
const cases = read('More-Sheet-Cases.json');
const symmetry = read('PlusButton-Symmetry-Cases.json');

let checks = 0;
const groups = new Set();
const same = (id, got, want) => { assert.deepStrictEqual(got, want, id); checks++; };
const group = (name) => {
  assert.ok(cases[name].length > 0, name);
  groups.add(name);
  return cases[name];
};
const range = (n) => Array.from({ length: n }, (_, i) => i);
const text = (rows) => rows.map((row) => (row.kind === 'split' ? 'split' : `${row.kind}:${row.identifier}`));

test('slotsFor, effectiveLocked, eligible', () => {
  group('slotsFor').forEach((t) => t.slotsByN.forEach((slots, n) => {
    const got = model.cylMoreSheetSlotsFor(n, t.capacity);
    same(`slotsFor c${t.capacity} n${n}`, [got.slots, got.hasMore], [slots, t.hasMoreByN[n]]);
  }));
  group('effectiveLocked').forEach((c) => same(c.id, model.cylMoreSheetEffectiveLocked(c.locked, c.slots, c.n), c.expected));
  group('eligible').forEach((c) => same(c.id, model.cylMoreSheetEligible(c.current), c.expected));
});

test('decode and decodeRaw', () => {
  group('decode').forEach((c) => same(c.id, model.cylMoreSheetDecode(c.saved, c.current, c.locked), c.expected));
  group('decodeRaw').forEach((c) => same(c.id, model.cylMoreSheetDecodeRaw(c.raw, c.current, c.locked), c.expected));
});

test('rows, move, moveStep, moveNative', () => {
  group('rows').forEach((c) => same(c.id, text(model.cylMoreSheetRows(c.order, c.slots, c.locked)), c.expected));
  group('move').forEach((c) => same(c.id, model.cylMoreSheetMove(c.order, c.from, c.to, c.slots, c.locked), c.expected));
  group('moveStep').forEach((c) => same(c.id, model.cylMoreSheetMoveStep(c.order, c.index, c.delta, c.locked), c.expected));
  group('moveNative').forEach((c) => same(c.id, model.cylMoreSheetMoveNative(c.order, c.from, c.to, c.slots, c.locked), c.expected));
});

test('isDefault, reset, isFolded, moreBadge, target', () => {
  group('isDefault').forEach((c) => same(c.id, model.cylMoreSheetIsDefault(c.order, c.current), c.expected));
  group('reset').forEach((c) => {
    same(`${c.id} before`, !model.cylMoreSheetIsDefault(c.order, c.current), c.showsResetBefore);
    same(`${c.id} reset`, model.cylMoreSheetDecode(null, c.current, c.locked), c.expected);
    same(`${c.id} after`, !model.cylMoreSheetIsDefault(c.expected, c.current), c.showsResetAfter);
  });
  group('isFolded').forEach((c) => same(c.id, model.cylMoreSheetIsFolded(c.order, c.tab, c.slots), c.expected));
  group('moreBadge').forEach((c) => same(c.id, model.cylMoreSheetBadge(c.order, c.slots, c.badges), c.expected));
  group('target').forEach((c) => {
    const to = model.cylMoreSheetTarget(c.heights, c.splitIndex, c.locked, c.from, c.top);
    same(c.id, to, c.expected);
    same(`${c.id} order`, model.cylMoreSheetMove(c.order, c.from, to, c.slots, c.locked), c.expectedOrder);
  });
});

test('stories', () => {
  group('stories').forEach((s) => {
    let current = s.current;
    let order = [];
    s.steps.forEach((step, i) => {
      const id = `${s.id}.${i + 1} ${step.op}`;
      if (step.op === 'decode') {
        order = model.cylMoreSheetDecode(step.saved, current, s.locked);
      } else if (step.op === 'move') {
        order = model.cylMoreSheetMove(order, step.from, step.to, s.slots, s.locked);
      } else if (step.op === 'tabSet') {
        current = step.current;
        order = model.cylMoreSheetDecode(order, current, s.locked);
      } else if (step.op === 'reset') {
        order = model.cylMoreSheetDecode(null, current, s.locked);
      }
      const answers = {
        rows: () => text(model.cylMoreSheetRows(order, s.slots, s.locked)),
        isDefault: () => model.cylMoreSheetIsDefault(order, current),
        isFolded: () => model.cylMoreSheetIsFolded(order, s.selected, s.slots),
      };
      same(id, answers[step.op] ? answers[step.op]() : order, step.expected);
    });
  });
});

test('the layout table: slot counts agree and the divider of the default order follows them', () => {
  symmetry.expected.forEach((r) => {
    const got = model.cylMoreSheetSlotsFor(r.n, r.capacity);
    same(`table c${r.capacity} n${r.n}`, [got.slots, got.folded], [r.visible.length, r.more.length]);
    if (r.more.length === 0) {
      return;
    }
    const rows = text(model.cylMoreSheetRows(range(r.n).map((i) => `t${i}`), got.slots, 1));
    same(`divider c${r.capacity} n${r.n}`, [rows.indexOf('split'), rows.filter((x) => x.startsWith('folded')).length],
      [got.slots, r.more.length]);
  });
});

test('moves and decode leave their inputs as they were', () => {
  const order = ['A', 'B', 'C', 'D'];
  const saved = ['D', 'A'];
  model.cylMoreSheetMove(order, 1, 4, 3, 0);
  model.cylMoreSheetMoveStep(order, 1, 1, 0);
  model.cylMoreSheetDecode(saved, order, 1);
  assert.deepStrictEqual(order, ['A', 'B', 'C', 'D']);
  assert.deepStrictEqual(saved, ['D', 'A']);
});

// [EN] Plain assertions outside the counted helper (the total stays 262): identifiers are compared as they are, a missing one is not
// an identifier, and a target position beyond the end is refused. [CN] 计数辅助函数之外的普通断言（总数仍为 262）：标识符按原样比较，
// 缺失的标识符不算标识符，超出末尾的目标位置被拒绝。
test('eligible is case-sensitive and refuses a missing identifier; move refuses a position beyond the end', () => {
  assert.strictEqual(model.cylMoreSheetEligible(['home', 'Home']), true);
  assert.strictEqual(model.cylMoreSheetEligible(['A', undefined]), false);
  assert.strictEqual(model.cylMoreSheetMove(['A', 'B', 'C', 'D', 'E', 'F'], 1, 7, 3, 0), null);
});

test('every group of the case file ran, with as many checks as the check script', () => {
  const all = Object.keys(cases).filter((name) => Array.isArray(cases[name]) && name !== 'howToRead');
  assert.deepStrictEqual([...groups].sort(), all.sort());
  assert.strictEqual(checks, 262);
});
