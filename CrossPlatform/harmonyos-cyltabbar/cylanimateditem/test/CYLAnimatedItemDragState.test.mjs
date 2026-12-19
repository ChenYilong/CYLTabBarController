// [EN] Unit tests of CYLAnimatedItemDragState.ts (drag veto, cancelled flag) and of its wiring in the item.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemDragState.ts（拖动否决、取消标志）及其在条目中接线的单元测试。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const { CYLAnimatedItemDragState: D } = await import('../src/main/ets/CYLAnimatedItemDragState.ts');
const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');

test('a drag begins when enabled and not vetoed', () => {
  const d = new D();
  assert.equal(d.begin(false), false);
  assert.equal(d.begin(true), true);
  assert.equal(d.reportsMove(true), true);
  assert.equal(d.reportsMove(false), false);
  assert.equal(d.begin(true, () => true), true);
});

test('a veto, a non-true answer and a throwing veto stop the drag', () => {
  const d = new D();
  assert.equal(d.begin(true, () => false), false);
  assert.equal(d.reportsMove(true), false);
  assert.equal(d.begin(true, () => 1), false);
  assert.equal(d.begin(true, () => { throw new Error('x'); }), false);
  assert.equal(d.finish(), false, 'a vetoed drag reports no end');
});

test('an end is reported once, for an active drag only', () => {
  const d = new D();
  d.begin(true);
  assert.equal(d.finish(), true);
  assert.equal(d.finish(), false);
  assert.equal(d.reportsMove(true), false);
});

test('the item uses the state, the veto and the cancel callback', () => {
  assert.match(view, /shouldBeginDrag\?: \(\) => boolean/);
  assert.match(view, /onItemDragEndWithCancel\?: \(dx: number, dy: number, cancelled: boolean\) => void/);
  for (const use of ['cylDrag.begin(', 'cylDrag.reportsMove(', 'cylDrag.finish()', '.onActionCancel(']) {
    assert.ok(view.includes(use), `uses ${use}`);
  }
});
