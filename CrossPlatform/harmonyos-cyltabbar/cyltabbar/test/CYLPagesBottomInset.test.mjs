// [EN] Unit tests of CYLPagesBottomInset.ts (the bottom height every page keeps free). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLPagesBottomInset.ts（每个页面保留的底部高度）的单元测试。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { cylPagesBottomInset, cylCoveredBottomInset, cylBottomInsetPlan, cylInsetOwnersNote, cylInsetOwnersRelease, cylInsetKeyValue } = await import('../src/main/ets/CYLPagesBottomInset.ts');

test('a hidden bar (hidden, hidden by scrolling, keyboard) keeps nothing free', () => {
  assert.equal(cylPagesBottomInset(false, true, 85), 0);
  assert.equal(cylPagesBottomInset(false, false, 56), 0);
});

test('a bar that does not lie over the pages (Default, System) keeps nothing free', () => {
  assert.equal(cylPagesBottomInset(true, false, 56), 0);
});

test('a bar that lies over the pages (FlatDesign, Liquid Glass) keeps exactly its measured height free', () => {
  assert.equal(cylPagesBottomInset(true, true, 85), 85);
  assert.equal(cylPagesBottomInset(true, true, 56), 56);
});

test('a measured ball height (42 vp, the minimized Liquid Glass row) is kept as it is', () => {
  assert.equal(cylPagesBottomInset(true, true, 42), 42);
});

test('a negative measure counts as 0', () => {
  assert.equal(cylPagesBottomInset(true, true, -5), 0);
});

test('the default mode covers nothing: the reported inset is 0 whatever the bar shows', () => {
  assert.equal(cylCoveredBottomInset(false, true, true, 85), 0);
  assert.equal(cylCoveredBottomInset(false, true, true, 42), 0);
});

test('the opt-out reports the measured bar height (the ball height while minimized) when the bar lies over the pages', () => {
  assert.equal(cylCoveredBottomInset(true, true, true, 85), 85);
  assert.equal(cylCoveredBottomInset(true, true, true, 42), cylPagesBottomInset(true, true, 42));
});

test('the opt-out reports 0 for a hidden bar and for the Default and System styles', () => {
  assert.equal(cylCoveredBottomInset(true, false, true, 85), 0);
  assert.equal(cylCoveredBottomInset(true, true, false, 56), 0);
});

test('a negative measure reports 0 and a fractional one is reported as it is (no rounding)', () => {
  assert.equal(cylCoveredBottomInset(true, true, true, -5), 0);
  assert.equal(cylCoveredBottomInset(true, true, true, 65.142857), 65.142857);
});

test('a default-mode controller that starts while the key holds 85 does not write it, and still calls the callback once', () => {
  const plan = cylBottomInsetPlan(false, -1, 85, 0, false);
  assert.equal(plan.writeKey, false);
  assert.equal(plan.callCallback, true);
});

test('a default-mode controller that starts while the key is absent writes 0, so the key exists from the start', () => {
  const plan = cylBottomInsetPlan(false, -1, undefined, 0, false);
  assert.equal(plan.writeKey, true);
  assert.equal(plan.callCallback, true);
});

test('an opt-out controller writes whenever the key differs from its inset, whatever its own cache holds (a stale 0 is repaired, a value of another controller is replaced)', () => {
  assert.equal(cylBottomInsetPlan(true, 85, 85, 0, true).writeKey, true);
  assert.equal(cylBottomInsetPlan(true, 85, 56, 85, true).writeKey, true);
  assert.equal(cylBottomInsetPlan(true, 85, 0, 85, true).writeKey, true);
  assert.equal(cylBottomInsetPlan(true, 85, 0, 85, true).callCallback, false);
  assert.equal(cylBottomInsetPlan(true, -1, undefined, 0, false).writeKey, true);
  assert.equal(cylBottomInsetPlan(true, 85, 85, 85, true).writeKey, false);
});

test('a live switch from opt-out to default writes 0 when the key holds the opt-out value the controller reported', () => {
  const plan = cylBottomInsetPlan(false, 85, 85, 0, true);
  assert.equal(plan.writeKey, true);
  assert.equal(plan.callCallback, true);
});

test('a default-mode controller whose value does not change neither writes nor calls', () => {
  const plan = cylBottomInsetPlan(false, 0, 85, 0, false);
  assert.equal(plan.writeKey, false);
  assert.equal(plan.callCallback, false);
});

test('a live switch to default never overwrites the value of another controller in the key', () => {
  const plan = cylBottomInsetPlan(false, 85, 56, 0, true);
  assert.equal(plan.writeKey, false);
  assert.equal(plan.callCallback, true);
});

// [EN] A model that mirrors `cylReportBottomOverlayInset` and `aboutToDisappear` of the controller (CYLInsetReportGuard.test.mjs pins their source
//      text): the plan, the registry, the key, and a released controller that reports nothing.
// [CN] 镜像控制器的 `cylReportBottomOverlayInset` 与 `aboutToDisappear`（CYLInsetReportGuard.test.mjs 钉住其源码）：计划、注册表、键，以及释放后不再报告的控制器。
function liveWorld() {
  let owners = [];
  let seq = 0;
  let key;
  const cache = new Map();
  const calls = new Map();
  const released = new Set();
  return {
    report(id, draws, inset) {
      if (released.has(id)) { return; }
      const own = cache.has(id) ? cache.get(id) : -1;
      const plan = cylBottomInsetPlan(draws, own, key, inset, owners.some((o) => o.id === id));
      const keyBefore = key;
      cache.set(id, inset);
      seq++;
      owners = cylInsetOwnersNote(owners, id, inset, seq, draws);
      if (plan.writeKey) { key = cylInsetKeyValue(draws, keyBefore, inset, owners); }
      if (plan.callCallback) { calls.set(id, inset); }
    },
    leave(id) {
      released.add(id);
      const r = cylInsetOwnersRelease(owners, id, key);
      owners = r.owners;
      if (r.writeKey) { key = r.value; }
    },
    get key() { return key; },
    // [EN] A write by something that is not a controller. [CN] 由控制器之外的代码写入。
    set key(value) { key = value; },
    get owners() { return owners; },
    callback(id) { return calls.get(id); },
  };
}

// [EN] The short form of `liveWorld` (below): every report goes through the plan, the registry and the key helpers, so no case asserts a key value it
//      wrote itself. [CN] `liveWorld`(见下文)的简写：每次报告都经过计划、注册表与键的辅助函数，因此没有用例断言它自己写入的键值。
function world() {
  const w = liveWorld();
  return {
    optOut(id, inset) { w.report(id, true, inset); },
    defaultMode(id) { w.report(id, false, 0); },
    leave(id) { w.leave(id); },
    get key() { return w.key; },
    get owners() { return w.owners; },
  };
}

test('a single opt-out owner that disappears leaves 0 in the key', () => {
  const w = world();
  w.optOut(1, 85);
  w.leave(1);
  assert.equal(w.key, 0);
  assert.equal(w.owners.length, 0);
});

test('two owners with the same height: the first disappearing keeps the key, the second disappearing zeroes it', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 85);
  w.leave(1);
  assert.equal(w.key, 85);
  w.leave(2);
  assert.equal(w.key, 0);
});

test('owner B (56) disappearing restores the 85 of owner A, then A disappearing gives 0', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 56);
  w.leave(2);
  assert.equal(w.key, 85);
  w.leave(1);
  assert.equal(w.key, 0);
});

test('an owner whose value was overwritten by another controller leaves the key untouched', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 56);
  w.leave(1);
  assert.equal(w.key, 56);
  assert.equal(w.owners.length, 1);
});

test('releasing an unknown id is a no-op: no write, the registry unchanged', () => {
  const w = world();
  w.optOut(1, 85);
  const r = cylInsetOwnersRelease(w.owners, 99, 85);
  assert.equal(r.writeKey, false);
  assert.equal(r.owners.length, 1);
  w.leave(99);
  assert.equal(w.key, 85);
});

test('an owner whose value became 0 is still an owner: leaving it while the key holds another value writes nothing', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(1, 0);
  assert.equal(w.owners.length, 1);
  w.optOut(2, 56);
  w.leave(1);
  assert.equal(w.key, 56);
});

test('the new opt-out controller registers before the old one releases, and the reverse: both end with the new value', () => {
  const a = world();
  a.optOut(1, 85);
  a.optOut(2, 56);
  a.leave(1);
  assert.equal(a.key, 56);
  const b = world();
  b.optOut(1, 85);
  b.leave(1);
  b.optOut(2, 56);
  assert.equal(b.key, 56);
});

test('a new default-mode controller after an opt-out one: both orders end with 0', () => {
  const a = world();
  a.optOut(1, 85);
  a.defaultMode(2);
  assert.equal(a.key, 85);
  a.leave(1);
  assert.equal(a.key, 0);
  const b = world();
  b.optOut(1, 85);
  b.leave(1);
  b.defaultMode(2);
  assert.equal(b.key, 0);
});

test('release does not mutate the registry it was given', () => {
  const owners = cylInsetOwnersNote([], 1, 85, 1, true);
  const r = cylInsetOwnersRelease(owners, 1, 85);
  assert.equal(owners.length, 1);
  assert.equal(r.owners.length, 0);
});

test('three owners leave newest first: each release restores the value of the newest survivor', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 56);
  w.optOut(3, 40);
  assert.equal(w.key, 40);
  w.leave(3);
  assert.equal(w.key, 56);
  w.leave(2);
  assert.equal(w.key, 85);
  w.leave(1);
  assert.equal(w.key, 0);
});

test('an owner that reports again is the newest: when the other one leaves, the key goes to its value', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 56);
  w.optOut(1, 85);
  assert.equal(w.key, 85);
  w.leave(1);
  assert.equal(w.key, 56);
});

test('the middle of three owners leaving while the key holds the newest value leaves the key untouched', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 56);
  w.optOut(3, 40);
  w.leave(2);
  assert.equal(w.key, 40);
  assert.equal(w.owners.length, 2);
});

test('a live switch to default writes the value of the newest surviving owner, the callback still gets 0', () => {
  const w = liveWorld();
  w.report(2, true, 56);
  w.report(1, true, 85);
  assert.equal(w.key, 85);
  w.report(1, false, 0);
  assert.equal(w.key, 56);
  assert.equal(w.callback(1), 0);
});

test('a live switch to default of the only owner writes 0', () => {
  const w = liveWorld();
  w.report(1, true, 85);
  w.report(1, false, 0);
  assert.equal(w.key, 0);
});

test('a live switch to default leaves the key alone when another controller wrote it last', () => {
  const w = liveWorld();
  w.report(1, true, 85);
  w.report(2, true, 56);
  assert.equal(w.key, 56);
  w.report(1, false, 0);
  assert.equal(w.key, 56);
});

test('three owners switching to default one after the other: the key follows the newest survivor', () => {
  const w = liveWorld();
  w.report(1, true, 85);
  w.report(2, true, 56);
  w.report(3, true, 40);
  assert.equal(w.key, 40);
  w.report(3, false, 0);
  assert.equal(w.key, 56);
  w.report(2, false, 0);
  assert.equal(w.key, 85);
});

test('a default-mode controller that starts with the key absent creates it with its own 0 and nothing else', () => {
  const w = liveWorld();
  w.report(1, false, 0);
  assert.equal(w.key, 0);
  assert.equal(w.callback(1), 0);
});

test('an opt-out owner that reports 0 stays registered: it is the newest owner and the key holds its 0', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 56);
  w.optOut(2, 0);
  assert.equal(w.key, 0);
  assert.equal(w.owners.length, 2);
});

test('a new opt-out controller whose first report is 0 and that leaves gives the key back to the live owner', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 0);
  assert.equal(w.key, 0);
  w.leave(2);
  assert.equal(w.key, 85);
});

test('a default-mode controller is no owner: it never takes part in the restore', () => {
  const w = world();
  w.optOut(1, 85);
  w.defaultMode(2);
  assert.equal(w.owners.length, 1);
  w.leave(2);
  assert.equal(w.key, 85);
});

test('the whole sequence A 85, B 56, B hides, B shows, B hides, B leaves, A leaves: the key after every step', () => {
  const w = world();
  const keys = [];
  w.optOut(1, 85); keys.push(w.key);
  w.optOut(2, 56); keys.push(w.key);
  w.optOut(2, 0); keys.push(w.key);
  w.optOut(2, 56); keys.push(w.key);
  w.optOut(2, 0); keys.push(w.key);
  w.leave(2); keys.push(w.key);
  w.leave(1); keys.push(w.key);
  assert.deepEqual(keys, [85, 56, 0, 56, 0, 85, 0]);
});

test('the release guard: a key that holds a value no owner wrote (here 70) is left alone', () => {
  const owners = cylInsetOwnersNote(cylInsetOwnersNote([], 1, 85, 1, true), 2, 56, 2, true);
  const r = cylInsetOwnersRelease(owners, 2, 70);
  assert.equal(r.writeKey, false);
  assert.equal(r.owners.length, 1);
  assert.equal(cylInsetOwnersRelease(owners, 2, 56).writeKey, true);
  assert.equal(cylInsetOwnersRelease(owners, 2, 56).value, 85);
});

test('the release guard: an absent key is not created by a release', () => {
  const owners = cylInsetOwnersNote([], 1, 85, 1, true);
  const r = cylInsetOwnersRelease(owners, 1, undefined);
  assert.equal(r.writeKey, false);
  assert.equal(r.owners.length, 0);
});

test('three controllers: A re-reports, then C comes and leaves, the key goes back to A and not to B', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 56);
  w.optOut(1, 85);
  w.optOut(3, 40);
  w.leave(3);
  assert.equal(w.key, 85);
});

test('a zero-valued newest survivor is restored as 0, not skipped', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 0);
  w.optOut(3, 40);
  w.leave(3);
  assert.equal(w.key, 0);
});

test('the older controller reports again after the newer one: the last writer has the key, and its release gives it back', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 56);
  w.optOut(1, 85);
  assert.equal(w.key, 85);
  w.optOut(2, 0);
  assert.equal(w.key, 0);
  w.optOut(1, 85);
  assert.equal(w.key, 85);
  w.leave(1);
  assert.equal(w.key, 0);
});

test('the release guard: a foreign value lower than the owner value is left alone, for a zero owner too', () => {
  const owners = cylInsetOwnersNote(cylInsetOwnersNote([], 1, 85, 1, true), 2, 56, 2, true);
  assert.equal(cylInsetOwnersRelease(owners, 2, 10).writeKey, false);
  const zero = cylInsetOwnersNote(owners, 3, 0, 3, true);
  assert.equal(cylInsetOwnersRelease(zero, 3, 10).writeKey, false);
  assert.equal(cylInsetOwnersRelease(zero, 3, 70).writeKey, false);
});

test('note does not change the registry it was given', () => {
  const owners = cylInsetOwnersNote([], 1, 85, 1, true);
  const before = JSON.stringify(owners);
  cylInsetOwnersNote(owners, 1, 56, 2, true);
  cylInsetOwnersNote(owners, 2, 40, 3, true);
  cylInsetOwnersNote(owners, 1, 0, 4, false);
  assert.equal(JSON.stringify(owners), before);
});

test('an owner that hid its bar and switches to default gives the key back to the newest survivor', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 56);
  w.optOut(2, 0);
  assert.equal(w.key, 0);
  w.defaultMode(2);
  assert.equal(w.key, 85);
  w.leave(2);
  assert.equal(w.key, 85);
});

test('an owner that only ever reported 0 (Default style) and switches to default gives the key back too', () => {
  const w = world();
  w.optOut(1, 85);
  w.optOut(2, 0);
  w.defaultMode(2);
  assert.equal(w.key, 85);
  w.leave(2);
  assert.equal(w.key, 85);
});

test('a default-mode controller that never was an owner leaves a key written by something that is not a controller, even one equal to its own 0', () => {
  const w = liveWorld();
  w.report(1, true, 85);
  w.report(2, false, 0);
  w.key = 0;
  w.report(2, false, 0);
  assert.equal(w.key, 0);
  assert.equal(cylBottomInsetPlan(false, 0, 0, 0, false).writeKey, false);
});

test('a controller that has gone away reports nothing: the key, the registry and its callback stay as they were', () => {
  const w = liveWorld();
  w.report(1, true, 85);
  w.report(2, true, 56);
  w.leave(2);
  w.report(2, true, 40);
  assert.equal(w.key, 85);
  assert.equal(w.owners.length, 1);
  assert.equal(w.callback(2), 56);
});

const { cylBarShown, cylKeyboardCoversTabBar, cylKeyboardMovesPage } = await import('../src/main/ets/CYLPagesBottomInset.ts');

// [EN] KeyboardAvoidMode of the SDK (@ohos.arkui.UIContext.d.ts): OFFSET 0, RESIZE 1, OFFSET_WITH_CARET 2, RESIZE_WITH_CARET 3, NONE 4. The two OFFSET modes move the page. [CN] SDK 的 KeyboardAvoidMode（@ohos.arkui.UIContext.d.ts）：OFFSET 0、RESIZE 1、OFFSET_WITH_CARET 2、RESIZE_WITH_CARET 3、NONE 4；两个 OFFSET 模式上移页面。
const MOVES = [0, 2];

test('the keyboard takes the bar out of the layout in every avoid mode that does not move the page (also NONE 4), and only while it is up', () => {
  for (const mode of [0, 1, 2, 3, 4]) {
    assert.equal(cylKeyboardMovesPage(mode), MOVES.includes(mode), `mode ${mode} moves the page`);
    assert.equal(cylKeyboardCoversTabBar(300, cylKeyboardMovesPage(mode)), !MOVES.includes(mode), `mode ${mode}`);
    assert.equal(cylKeyboardCoversTabBar(0, cylKeyboardMovesPage(mode)), false, `mode ${mode}, no keyboard`);
  }
});

test('the keyboard factor decides the padding and the reported inset: a covering keyboard keeps nothing free and covers nothing', () => {
  for (const mode of [0, 1, 2, 3, 4]) {
    const covers = cylKeyboardCoversTabBar(300, cylKeyboardMovesPage(mode));
    const visible = cylBarShown(false, false, covers);
    assert.equal(cylPagesBottomInset(visible, true, 85), covers ? 0 : 85, `padding, mode ${mode}`);
    assert.equal(cylCoveredBottomInset(true, visible, true, 85), covers ? 0 : 85, `inset, mode ${mode}`);
  }
});

test('the bar is shown only when it is neither hidden, hidden by scrolling nor out of the layout for the keyboard', () => {
  assert.equal(cylBarShown(false, false, false), true);
  assert.equal(cylBarShown(true, false, false), false);
  assert.equal(cylBarShown(false, true, false), false);
  assert.equal(cylBarShown(false, false, true), false);
});

test('the keyboard height boundary: only a height above 0 counts, whether or not the page is moved', () => {
  for (const moves of [false, true]) {
    assert.equal(cylKeyboardCoversTabBar(1, moves), !moves, `1 px, moved ${moves}`);
    assert.equal(cylKeyboardCoversTabBar(0, moves), false, `0 px, moved ${moves}`);
    assert.equal(cylKeyboardCoversTabBar(-1, moves), false, `-1 px, moved ${moves}`);
  }
});

test('the bar shown predicate over all eight inputs: shown only with none of the three set', () => {
  for (let bits = 0; bits < 8; bits++) {
    const hidden = (bits & 1) !== 0; const scroll = (bits & 2) !== 0; const covers = (bits & 4) !== 0;
    assert.equal(cylBarShown(hidden, scroll, covers), bits === 0, `bits ${bits}`);
  }
});
