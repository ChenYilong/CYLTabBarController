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
  assert.equal(d.reportsMove(true, 1, 2), true);
  assert.equal(d.reportsMove(false, 3, 4), false);
  assert.equal(d.begin(true, () => true), true);
});

test('a veto, a non-true answer and a throwing veto stop the drag', () => {
  const d = new D();
  assert.equal(d.begin(true, () => false), false);
  assert.equal(d.reportsMove(true, 1, 1), false);
  assert.equal(d.begin(true, () => 1), false);
  assert.equal(d.begin(true, () => { throw new Error('x'); }), false);
  assert.equal(d.finish(), false, 'a vetoed drag reports no end');
});

// [EN] UNVERIFIED on a device (static, 2026-12-21). [CN] 未在设备上验证（静态编写，2026-12-21）。
test('a throwing veto reports its error to the caller, once; other answers report none', () => {
  const d = new D();
  const errors = [];
  const report = (error) => errors.push(error);
  const thrown = new Error('veto failed');
  assert.equal(d.begin(true, () => { throw thrown; }, report), false);
  assert.deepEqual(errors, [thrown]);
  assert.equal(errors[0], thrown, 'the same error object');
  assert.equal(d.begin(true, () => { throw 'text'; }, report), false);
  assert.ok(errors[1] instanceof Error && errors[1].message === 'text', 'a non-Error is wrapped');
  // [EN] `String(value)` throws for an object without a prototype: the drag is still vetoed, with a fixed message.
  // [CN] 对没有原型的对象 `String(value)` 会抛出异常：拖动仍被否决，使用固定的消息。
  assert.equal(d.begin(true, () => { throw Object.create(null); }, report), false);
  assert.ok(errors[2] instanceof Error && errors[2].message === 'shouldBeginDrag threw a value that is not an Error');
  errors.pop();
  d.begin(true, () => false, report);
  d.begin(true, () => true, report);
  d.begin(false, () => { throw thrown; }, report);
  assert.equal(errors.length, 2);
});

test('the view logs the error of a throwing veto with hilog.warn', () => {
  const start = view.slice(view.indexOf('.onActionStart('), view.indexOf('.onActionUpdate('));
  assert.match(start, /this\.cylDrag\.begin\(this\.isDragEnabled, this\.shouldBeginDrag,\s*\(error: Error\) => \{\s*hilog\.warn\(/);
  assert.match(view, /import \{ hilog \} from '@kit\.PerformanceAnalysisKit';/);
});

test('an end is reported once, for an active drag only', () => {
  const d = new D();
  d.begin(true);
  assert.equal(d.finish(), true);
  assert.equal(d.finish(), false);
  assert.equal(d.reportsMove(true, 1, 1), false);
});

test('a cancelled end has the last translation of the drag, as iOS', () => {
  const d = new D();
  d.begin(true);
  d.reportsMove(true, 12, -5);
  d.reportsMove(true, 30, -8);
  assert.deepEqual(d.end(true, 0, 0), { dx: 30, dy: -8, cancelled: true }, 'end(true, ...) reports the last translation, not the event one');
  assert.deepEqual([d.lastX, d.lastY], [30, -8]);
  d.reportsMove(true, 99, 99);
  assert.deepEqual([d.lastX, d.lastY], [30, -8], 'no drag, no translation');
  d.begin(true);
  assert.deepEqual([d.lastX, d.lastY], [0, 0], 'a new drag starts at 0');
});

test('end(): a normal end reports the event translation, a cancelled end the last translation seen', () => {
  const d = new D();
  d.begin(true);
  d.reportsMove(true, 12, -5);
  d.reportsMove(true, 30, -8);
  assert.deepEqual(d.end(true, 0, 0), { dx: 30, dy: -8, cancelled: true }, 'the cancel branch reads lastX / lastY');
  assert.equal(d.end(true, 0, 0), undefined, 'a second end reports nothing');
  d.begin(true);
  d.reportsMove(true, 12, -5);
  assert.deepEqual(d.end(false, 44, 9), { dx: 44, dy: 9, cancelled: false }, 'a normal end reports the event translation');
});

test('end(): a cancel straight after begin() reports 0, 0; a vetoed or disabled drag reports nothing', () => {
  const d = new D();
  d.begin(true);
  assert.deepEqual(d.end(true, 7, 7), { dx: 0, dy: 0, cancelled: true });
  d.begin(true, () => false);
  assert.equal(d.end(true, 7, 7), undefined);
  assert.equal(d.end(false, 7, 7), undefined);
  d.begin(false);
  assert.equal(d.end(true, 7, 7), undefined);
});

test('end(): moves after a drag ended (no drag) do not change what a late cancel reports', () => {
  const d = new D();
  d.begin(true);
  d.reportsMove(true, 3, 4);
  assert.equal(d.finish(), true);
  d.reportsMove(true, 99, 99);
  assert.equal(d.end(true, 0, 0), undefined);
  assert.deepEqual([d.lastX, d.lastY], [3, 4]);
});

test('the gesture handlers report what end() returns', () => {
  const cancel = view.slice(view.indexOf('.onActionCancel('));
  assert.match(cancel, /const end = this\.cylDrag\.end\(true, 0, 0\);\s*if \(end !== undefined\) \{\s*this\.onItemDragEndWithCancel\?\.\(end\.dx, end\.dy, end\.cancelled\);/);
  const finish = view.slice(view.indexOf('.onActionEnd('), view.indexOf('.onActionCancel('));
  assert.match(finish, /const end = this\.cylDrag\.end\(false, event\.offsetX, event\.offsetY\);/);
  assert.match(finish, /this\.onItemDragEnd\?\.\(end\.dx, end\.dy\);\s*this\.onItemDragEndWithCancel\?\.\(end\.dx, end\.dy, end\.cancelled\);/);
});

test('the item uses the state, the veto and the cancel callback', () => {
  assert.match(view, /shouldBeginDrag\?: \(\) => boolean/);
  assert.match(view, /onItemDragEndWithCancel\?: \(dx: number, dy: number, cancelled: boolean\) => void/);
  for (const use of ['cylDrag.begin(', 'cylDrag.reportsMove(', 'cylDrag.end(', '.onActionCancel(']) {
    assert.ok(view.includes(use), `uses ${use}`);
  }
  // [EN] Source-text checks (the handlers are not executed on Node). [CN] 源码文本检查（处理函数不在 Node 上执行）。
  assert.match(view, /this\.cylDrag\.reportsMove\(this\.isDragEnabled, event\.offsetX, event\.offsetY\)/, 'the last translation comes from the gesture event');
  assert.match(view, /this\.cylDrag\.begin\(this\.isDragEnabled, this\.shouldBeginDrag,/, 'the veto is passed to begin()');
  const finish = view.slice(view.indexOf('.onActionEnd('), view.indexOf('.onActionCancel('));
  assert.match(finish, /this\.cylSpringBack\(\);\s*const end = this\.cylDrag\.end\(false/, 'a normal end springs back, then ends');
  const cancel = view.slice(view.indexOf('.onActionCancel('));
  assert.match(cancel, /this\.cylSpringBack\(\);\s*const end = this\.cylDrag\.end\(true/, 'a cancel springs back, then ends with cancelled true');
});
