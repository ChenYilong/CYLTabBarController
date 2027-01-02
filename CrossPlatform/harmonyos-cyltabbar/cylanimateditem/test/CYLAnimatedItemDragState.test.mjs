// [EN] Unit tests of CYLAnimatedItemDragState.ts (drag veto, cancelled flag) and of its wiring in the item.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemDragState.ts（拖动否决、取消标志）及其在条目中接线的单元测试。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const { CYLAnimatedItemDragState: D } = await import('../src/main/ets/CYLAnimatedItemDragState.ts');
const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');

test('a pan may become a drag only when enabled and not vetoed', () => {
  const d = new D();
  let asked = 0;
  assert.equal(d.allows(false, () => { asked += 1; return true; }), false);
  assert.equal(asked, 0, 'a disabled drag does not ask the veto');
  assert.equal(d.allows(true), true);
  assert.equal(d.allows(true, () => true), true);
  assert.equal(d.active, false, 'the answer alone is no drag');
  assert.equal(d.begin(d.allows(true)), true);
  assert.equal(d.active, true);
  assert.equal(d.begin(false), false);
  assert.equal(d.active, false);
});

test('a veto, a non-true answer and a throwing veto refuse the drag', () => {
  const d = new D();
  assert.equal(d.allows(true, () => false), false);
  assert.equal(d.allows(true, () => 1), false);
  assert.equal(d.allows(true, () => { throw new Error('x'); }), false);
  assert.equal(d.begin(false), false);
  assert.equal(d.finish(), false, 'a refused drag reports no end');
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
  d.begin(d.allows(true, () => false));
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
  assert.match(cancel, /const end = this\.cylDrag\.end\(true, 0, 0\);\s*if \(end !== undefined\) \{\s*this\.cylSpringBack\(\);\s*this\.onItemDragEndWithCancel\?\.\(end\.dx, end\.dy, end\.cancelled\);/);
  const finish = view.slice(view.indexOf('.onActionEnd('), view.indexOf('.onActionCancel('));
  assert.match(finish, /const end = this\.cylDrag\.end\(false, event\.offsetX, event\.offsetY\);/);
  assert.match(finish, /this\.onItemDragEnd\?\.\(end\.dx, end\.dy\);\s*this\.onItemDragEndWithCancel\?\.\(end\.dx, end\.dy, end\.cancelled\);/);
});

test('the item uses the state, the veto and the cancel callback', () => {
  assert.match(view, /shouldBeginDrag\?: \(\) => boolean/);
  assert.match(view, /onItemDragEndWithCancel\?: \(dx: number, dy: number, cancelled: boolean\) => void/);
  for (const use of ['cylDrag.allows(', 'cylDrag.begin(', 'cylDrag.reportsMove(', 'cylDrag.end(', '.onActionCancel(']) {
    assert.ok(view.includes(use), `uses ${use}`);
  }
  // [EN] Source-text checks (the handlers are not executed on Node). [CN] 源码文本检查（处理函数不在 Node 上执行）。
  assert.match(view, /this\.cylDrag\.reportsMove\(this\.isDragEnabled, event\.offsetX, event\.offsetY\)/, 'the last translation comes from the gesture event');
  assert.match(view, /this\.cylDrag\.allows\(this\.isDragEnabled, this\.shouldBeginDrag\)/, 'the veto is asked before the recognition');
  assert.match(view, /this\.cylDrag\.begin\(this\.cylDragAllowed\)/, 'the start of the pan takes the answer of the judge');
  const actionStart = view.slice(view.indexOf('PanGesture()'), view.indexOf('.onActionUpdate('));
  assert.doesNotMatch(actionStart, /shouldBeginDrag/);
  assert.match(actionStart, /this\.cylDragAllowed = false;/, 'the answer is used once');
  const finish = view.slice(view.indexOf('.onActionEnd('), view.indexOf('.onActionCancel('));
  assert.match(finish, /if \(end !== undefined\) \{\s*this\.cylSpringBack\(\);\s*this\.onItemDragEnd\?/, 'only a drag that was active springs back, then the end is reported');
  const cancel = view.slice(view.indexOf('.onActionCancel('));
  assert.equal(finish.split('cylSpringBack').length - 1, 1, 'no spring back outside the active drag');
  assert.match(cancel, /if \(end !== undefined\) \{\s*this\.cylSpringBack\(\);\s*this\.onItemDragEndWithCancel\?/, 'a cancelled drag springs back, then reports cancelled true');
});

test('a throwing veto is logged once; false and true answers log nothing', () => {
  const warn = console.warn;
  const logged = [];
  console.warn = (message) => logged.push(message);
  try {
    const d = new D();
    d.allows(true, () => false);
    d.allows(true, () => true);
    d.allows(false, () => { throw new Error('never asked'); });
    assert.deepEqual(logged, []);
    assert.equal(d.allows(true, () => { throw new Error('boom'); }), false);
    assert.deepEqual(logged, ['[CYLAnimatedItem] shouldBeginDrag threw, the drag is vetoed: Error: boom']);
  } finally {
    console.warn = warn;
  }
});

test('isDragEnabled turned false during a drag: one cancelled end with the last translation, and no later one', () => {
  const d = new D();
  d.begin(true);
  d.reportsMove(true, 30, 7);
  assert.deepEqual(d.end(true, 0, 0), { dx: 30, dy: 7, cancelled: true });
  assert.equal(d.reportsMove(true, 50, 9), false);
  assert.equal(d.end(false, 99, 99), undefined);
});

test('isDragEnabled is watched, and switching it off ends the drag deferred, without onItemDragEnd', () => {
  assert.match(view, /@Prop @Watch\('cylDragEnabledDidChange'\) isDragEnabled: boolean = false;/);
  const start = view.indexOf('  cylDragEnabledDidChange(): void {');
  const method = view.slice(start, view.indexOf('private cylSpringBack()'));
  assert.match(method, /if \(this\.isDragEnabled\) \{\s*return;/);
  assert.match(method, /const end = this\.cylDrag\.end\(true, 0, 0\);/);
  assert.match(method, /setTimeout\(\(\) => \{\s*this\.cylSpringBack\(\);\s*this\.onItemDragEndWithCancel\?\.\(end\.dx, end\.dy, end\.cancelled\);\s*\}, 0\)/);
  assert.doesNotMatch(method, /onItemDragEnd\?/);
  const teardown = view.slice(view.indexOf('private cylTeardown()'), view.indexOf('private cylDetachController()'));
  assert.match(teardown, /clearTimeout\(this\.cylDragDisabledTimer\)/);
});

// [EN] The gesture judge is ArkUI code, so these are source-text checks. [CN] 手势判定是 ArkUI 代码，因此这里是源码文本检查。
const judge = view.slice(view.indexOf('private cylJudgeGesture('), view.indexOf('private cylAnimationAlpha()'));
const branch = (from, to) => judge.slice(judge.indexOf(from), to === undefined ? undefined : judge.indexOf(to));

test('the judge refuses a tap after a drag began, on the item and on its accessory', () => {
  assert.match(branch('GestureType.CLICK', 'GestureType.LONG_PRESS_GESTURE'), /refused = this\.cylDragBegan;/);
  assert.equal(view.split('.onGestureJudgeBegin((info: GestureInfo, event: BaseGestureEvent) => this.cylJudgeGesture(info, event))').length - 1, 2);
  const accessory = view.slice(view.indexOf('  cylAccessory() {'), view.indexOf('  cylTitle() {'));
  assert.match(accessory, /\.onGestureJudgeBegin\(/, 'the accessory has its own click and needs the judge too');
});

test('cylDragBegan and cylLongPressed are reset only by a touch-down with no other finger on the item, before the highlight check can return', () => {
  const touch = view.slice(view.indexOf('private cylTouchChanged('), view.indexOf('private cylJudgeGesture('));
  assert.match(touch, /const starts: boolean = down && others\.length === 0;\s*if \(starts\) \{\s*this\.cylDragBegan = false;\s*this\.cylLongPressed = false;\s*\}\s*if \(!CYLAnimatedItemColorResolver/);
  assert.match(touch, /if \(starts\) \{\s*this\.cylPressed = true;/, 'a second finger does not bring the pressed look back');
  const start = view.slice(view.indexOf('PanGesture()'), view.indexOf('.onActionUpdate('));
  assert.match(start, /if \(this\.cylDrag\.active\) \{\s*this\.cylDragBegan = true;/, 'only a drag that began counts, not a vetoed one');
});

test('no long press during a drag; no drag after a handled long press or from a wheel, only while drag is enabled', () => {
  assert.match(branch('GestureType.LONG_PRESS_GESTURE', 'GestureType.PAN_GESTURE'), /refused = this\.cylDragBegan \|\| this\.onItemLongPress === undefined;/);
  assert.match(branch('GestureType.PAN_GESTURE'),
    /this\.cylDragAllowed = !this\.cylLongPressed && \(event\.axisVertical \?\? 0\) === 0 && \(event\.axisHorizontal \?\? 0\) === 0 &&\s*this\.cylDrag\.allows\(this\.isDragEnabled, this\.shouldBeginDrag\);\s*refused = !this\.cylDragAllowed;/);
  assert.match(view, /if \(this\.cylEnabled\(\) && this\.onItemLongPress\) \{\s*this\.cylLongPressed = true;/);
  assert.match(view, /this\.cylLongPressed = true;\s*(\/\/[^\n]*\n\s*)?this\.cylPressed = false;\s*this\.onItemLongPress\(\);/, 'a reported long press ends the pressed look');
});

test('a drag that begins ends the pressed look', () => {
  const start = view.slice(view.indexOf('PanGesture()'), view.indexOf('.onActionUpdate('));
  assert.match(start, /if \(this\.cylDrag\.active\) \{[\s\S]*this\.cylPressed = false;/);
});

test('a refused gesture is rejected and every other one goes on; the drag-off end and the spring back run for a drag', () => {
  assert.match(judge, /return refused \? GestureJudgeResult\.REJECT : GestureJudgeResult\.CONTINUE;/);
  assert.match(view, /const end = this\.cylDrag\.end\(true, 0, 0\);\s*if \(end !== undefined\) \{\s*this\.cylDragDisabledTimer = setTimeout\(/);
  assert.match(view, /curve: Curve\.EaseInOut \}, \(\) => \{\s*this\.cylDragging = false;\s*\}\);/);
});
