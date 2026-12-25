// [EN] CYLTabOrderStore.ts, the saved tab order of the More sheet (docs/More-Sheet.md, "Saving and applying"), with a fake
//      storage that counts its calls. The same cases as the store test of CYLMoreSheetOrderTests.swift, and what iOS does
//      on a move and on a reset. Node 22.18+: node --test <this folder>/*.test.mjs
// [CN] 用统计调用次数的假存储检查 CYLTabOrderStore.ts（docs/More-Sheet.md「Saving and applying」中保存的 Tab 顺序）：与
//      CYLMoreSheetOrderTests.swift 的存储测试用例相同，并包括 iOS 在移动和还原时的行为。Node 22.18+。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const {
  CYLTabOrderStore, cylCommitTabOrder, cylClearTabOrder,
  CYL_DEFAULT_TAB_ORDER_STORAGE_KEY, CYL_TAB_ORDER_PREFERENCES_NAME,
} = await import('../src/main/ets/CYLTabOrderStore.ts');
const { cylMoreSheetDecode, cylMoreSheetMoveNative } = await import('../src/main/ets/CYLMoreSheetOrder.ts');

const fake = (values = {}) => {
  const calls = { reads: 0, writes: 0 };
  const store = new CYLTabOrderStore({
    read: (key) => { calls.reads++; return values[key] ?? null; },
    write: (key, value) => {
      calls.writes++;
      if (value === null) {
        delete values[key];
      } else {
        values[key] = value;
      }
    },
  });
  const reports = [];
  return { store, values, calls, reports, report: (identifiers) => reports.push(identifiers) };
};
const app = ['A', 'B', 'C', 'D'];

test('the names of the store and of the default key', () => {
  assert.equal(CYL_DEFAULT_TAB_ORDER_STORAGE_KEY, 'cyl.tabOrder.CYLTabBarController');
  assert.equal(CYL_TAB_ORDER_PREFERENCES_NAME, 'cyl_tab_order');
});

test('an empty or missing key stores and reads nothing', () => {
  const f = fake();
  for (const key of ['', null, undefined]) {
    f.store.save(['A'], key);
    assert.equal(f.store.savedOrder(key), null);
  }
  assert.deepStrictEqual(f.calls, { reads: 0, writes: 0 });
});

test('a JSON text of identifiers is written, read back and removed', () => {
  const f = fake();
  f.store.save(['B', 'A'], 'k');
  assert.equal(f.values.k, '["B","A"]');
  assert.deepStrictEqual(f.store.savedOrder('k'), ['B', 'A']);
  f.store.save(null, 'k');
  assert.deepStrictEqual(f.values, {});
});

test('reading and decoding never write, also for unreadable text', () => {
  for (const text of ['not json', '["B"', '7', '["D","A"]']) {
    const f = fake({ k: text });
    const order = cylMoreSheetDecode(f.store.savedOrder('k'), app, 1);
    assert.deepStrictEqual(order, text === '["D","A"]' ? ['A', 'D', 'B', 'C'] : app, text);
    assert.deepStrictEqual(f.calls, { reads: 1, writes: 0 }, text);
    assert.equal(f.values.k, text);
  }
});

test('a move that changes the order is saved and reported once', () => {
  const f = fake();
  const next = cylMoreSheetMoveNative(app, 4, 1, 3, 1);
  assert.deepStrictEqual(cylCommitTabOrder(f.store, 'k', app, next, app, f.report), ['A', 'D', 'B', 'C']);
  assert.equal(f.values.k, '["A","D","B","C"]');
  assert.deepStrictEqual(f.reports, [['A', 'D', 'B', 'C']]);
  assert.deepStrictEqual(f.calls, { reads: 0, writes: 1 });
});

test('a move that changes nothing, or is refused, neither saves nor reports', () => {
  const f = fake();
  for (const next of [cylMoreSheetMoveNative(app, 1, 1, 3, 1), cylMoreSheetMoveNative(app, 0, 2, 3, 1), null]) {
    assert.deepStrictEqual(cylCommitTabOrder(f.store, 'k', app, next, app, f.report), app);
  }
  assert.deepStrictEqual(f.calls, { reads: 0, writes: 0 });
  assert.deepStrictEqual(f.reports, []);
});

test('a move back to the app order stores nothing and is reported', () => {
  const f = fake({ k: '["A","C","B","D"]' });
  cylCommitTabOrder(f.store, 'k', ['A', 'C', 'B', 'D'], app.slice(), app, f.report);
  assert.deepStrictEqual(f.values, {});
  assert.deepStrictEqual(f.reports, [app]);
});

test('without a key a move is reported and nothing is stored', () => {
  const f = fake();
  cylCommitTabOrder(f.store, '', app, ['A', 'C', 'B', 'D'], app, f.report);
  assert.deepStrictEqual(f.calls, { reads: 0, writes: 0 });
  assert.equal(f.reports.length, 1);
});

test('a reset reports once, and only when it changed something', () => {
  const saved = fake({ k: '["A","C","B","D"]' });
  const applied = [];
  cylClearTabOrder(saved.store, 'k', ['A', 'C', 'B', 'D'], app, (order) => applied.push(order), saved.report);
  assert.deepStrictEqual(applied, [app]);
  assert.deepStrictEqual(saved.values, {});
  assert.deepStrictEqual(saved.reports, [app]);

  const onlyShown = fake();
  cylClearTabOrder(onlyShown.store, '', ['A', 'C', 'B', 'D'], app, () => {}, onlyShown.report);
  assert.equal(onlyShown.reports.length, 1);

  const onlySaved = fake({ k: '["X"]' });
  cylClearTabOrder(onlySaved.store, 'k', app.slice(), app, () => {}, onlySaved.report);
  assert.equal(onlySaved.reports.length, 1);

  const untouched = fake();
  cylClearTabOrder(untouched.store, 'k', app.slice(), app, () => {}, untouched.report);
  assert.deepStrictEqual(untouched.reports, []);
});

test('a reset means every bar without a key, else the bars with that key', async () => {
  const { cylResetTarget, cylResetMeans } = await import('../src/main/ets/CYLTabOrderStore.ts');
  assert.ok(cylResetMeans(cylResetTarget(undefined), 'a'));
  assert.ok(cylResetMeans(cylResetTarget('a'), 'a'));
  assert.ok(!cylResetMeans(cylResetTarget('a'), 'b'));
  assert.ok(!cylResetMeans(cylResetTarget(''), 'b'));
  assert.ok(cylResetMeans(cylResetTarget(''), ''));
});

// [EN] The reset of the controller: it reads the order shown, and the store applies the app's order before it reports. A reset
//      made inside the report then finds nothing to report.
// [CN] 控制器的还原流程：读取当前顺序，存储先应用 App 顺序再上报；上报中发起的还原因此没有可上报的内容。
for (const withSheet of [true, false]) {
  test(`a reset made inside the report ends, ${withSheet ? 'with' : 'without'} a sheet`, () => {
    const saved = fake();
    let shown = app.slice();
    const reports = [];
    const reset = () => cylClearTabOrder(saved.store, 'k', shown.slice(), app, (order) => { shown = order; }, report);
    const report = (order) => {
      reports.push(order);
      assert.ok(reports.length < 10, 'the reports do not stop');
      reset();
    };
    const moved = [app[0], app[2], app[1], app[3]];
    if (withSheet) {
      cylCommitTabOrder(saved.store, 'k', shown, moved, app, (order) => { shown = order; report(order); });
      assert.deepStrictEqual(reports, [moved, app]);
    } else {
      saved.store.save(moved, 'k');
      shown = moved.slice();
      reset();
      assert.deepStrictEqual(reports, [app]);
    }
    assert.deepStrictEqual(shown, app);
    assert.deepStrictEqual(saved.values, {});
  });
}

test('a reset before there is any tab clears the saved order and reports nothing', () => {
  const f = fake({ k: '["B","A"]' });
  const applied = [];
  cylClearTabOrder(f.store, 'k', [], [], (order) => applied.push(order), f.report);
  assert.deepStrictEqual(f.values, {});
  assert.deepStrictEqual(f.reports, []);
  assert.deepStrictEqual(applied, []);
});
