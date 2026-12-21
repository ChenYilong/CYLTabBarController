// [EN] Unit tests of CYLAnimatedItemControllerLink.ts (the closures an item installs in a controller and takes out again), with a stub
//      controller. Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemControllerLink.ts（条目向控制器安装并再取出的闭包）的单元测试，使用桩控制器。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';

const L = await import('../src/main/ets/CYLAnimatedItemControllerLink.ts');
const { CYLAnimatedItemControllerLink: Link } = L;

const MEMBERS = ['cylRestart', 'cylHold', 'cylPause', 'cylResume', 'cylStartCountdown', 'cylResetCountdown', 'cylRefreshCountdown'];
const EMPTY = {
  cylRestart: L.cylControllerNoRestart, cylHold: L.cylControllerNoHold, cylPause: L.cylControllerNoPause,
  cylResume: L.cylControllerNoResume, cylStartCountdown: L.cylControllerNoStartCountdown,
  cylResetCountdown: L.cylControllerNoResetCountdown, cylRefreshCountdown: L.cylControllerNoRefreshCountdown
};

// [EN] A stub controller with the empty closures and a readout that records its calls. [CN] 带空闭包、并记录读数调用的桩控制器。
function stubController() {
  const calls = [];
  return {
    ...EMPTY,
    cylReadout: {
      resetAnimation: () => calls.push('resetAnimation'),
      noteCountdown: (a, b) => calls.push(`noteCountdown(${a}, ${b})`)
    },
    calls
  };
}

// [EN] One item's seven distinct closures, attached through the link. [CN] 一个条目的七个互不相同的闭包，通过 link 关联。
function attachItem(link, controller) {
  const mine = {
    cylRestart: () => 'restart', cylHold: () => 'hold', cylPause: () => 'pause', cylResume: () => 'resume',
    cylStartCountdown: () => 'start', cylResetCountdown: () => 'reset', cylRefreshCountdown: () => 'refresh'
  };
  link.attachPlayback(controller, mine.cylRestart, mine.cylHold, mine.cylPause, mine.cylResume);
  link.attachCountdown(controller, mine.cylStartCountdown, mine.cylResetCountdown, mine.cylRefreshCountdown);
  return mine;
}

test('the empty closures do nothing and return undefined', () => {
  assert.equal(L.cylControllerNoRestart(), undefined);
  assert.equal(L.cylControllerNoHold(true), undefined);
  assert.equal(L.cylControllerNoPause(), undefined);
  assert.equal(L.cylControllerNoResume(), undefined);
  assert.equal(L.cylControllerNoStartCountdown(5), undefined);
  assert.equal(L.cylControllerNoResetCountdown(), undefined);
  assert.equal(L.cylControllerNoRefreshCountdown(), undefined);
});

test('attach installs the seven closures in the controller', () => {
  const c = stubController();
  const mine = attachItem(new Link(), c);
  for (const m of MEMBERS) {
    assert.equal(c[m], mine[m], `${m} is the item's closure`);
  }
  assert.deepEqual(c.calls, [], 'attach does not touch the readout');
});

test('attach then detach: the seven members are the empty closures again and the readout is reset (resetAnimation, then noteCountdown(0, 0))', () => {
  const c = stubController();
  const link = new Link();
  attachItem(link, c);
  link.detach();
  for (const m of MEMBERS) {
    assert.equal(c[m], EMPTY[m], `${m} is the empty closure`);
  }
  assert.deepEqual(c.calls, ['resetAnimation', 'noteCountdown(0, 0)']);
});

test('a late teardown of the first item does not detach a second item that attached the same controller', () => {
  const c = stubController();
  const a = new Link();
  const b = new Link();
  attachItem(a, c);
  const second = attachItem(b, c);
  a.detach();
  for (const m of MEMBERS) {
    assert.equal(c[m], second[m], `${m} is still the second item's closure`);
  }
  assert.deepEqual(c.calls, [], 'the readout of the second item is untouched');
  b.detach();
  for (const m of MEMBERS) {
    assert.equal(c[m], EMPTY[m], `${m} is the empty closure after the second teardown`);
  }
  assert.deepEqual(c.calls, ['resetAnimation', 'noteCountdown(0, 0)']);
});

test('the controller the closures were installed on is detached, not the one the item holds at teardown', () => {
  const c1 = stubController();
  const c2 = stubController();
  const link = new Link();
  const mine = attachItem(link, c1);
  const others = attachItem(new Link(), c2);
  // [EN] Suppose the item's `controller` prop reads c2 at teardown: the link has no access to it, only to c1. [CN] 假设拆除时条目的 `controller` prop 读到 c2：link 无法访问它，只持有 c1。
  link.detach();
  for (const m of MEMBERS) {
    assert.equal(c1[m], EMPTY[m], `${m} of the attached controller is the empty closure`);
    assert.equal(c2[m], others[m], `${m} of the other controller is untouched`);
    assert.notEqual(c2[m], mine[m]);
  }
  assert.deepEqual(c1.calls, ['resetAnimation', 'noteCountdown(0, 0)']);
  assert.deepEqual(c2.calls, []);
});

test('a detach before any attach does not throw, and a repeated detach leaves the closures another item installed in between', () => {
  const link = new Link();
  link.detach();
  const c = stubController();
  const mine = attachItem(link, c);
  link.detach();
  c.calls.length = 0;
  // [EN] Another item attaches the same controller; the first item's second detach must leave it. [CN] 另一个条目关联同一控制器；第一个条目的第二次 detach 不得影响它。
  const second = attachItem(new Link(), c);
  link.detach();
  for (const m of MEMBERS) {
    assert.equal(c[m], second[m]);
    assert.notEqual(c[m], mine[m]);
  }
  assert.deepEqual(c.calls, []);
});

test('only the members another item replaced are kept, and the readout stays with the owner of the restart closure', () => {
  for (const replaced of MEMBERS) {
    const c = stubController();
    const link = new Link();
    attachItem(link, c);
    const foreign = () => 'foreign';
    c[replaced] = foreign;
    link.detach();
    for (const m of MEMBERS) {
      assert.equal(c[m], m === replaced ? foreign : EMPTY[m], `${m} when only ${replaced} was replaced`);
    }
    assert.deepEqual(c.calls, replaced === 'cylRestart' ? [] : ['resetAnimation', 'noteCountdown(0, 0)'],
      `the readout when only ${replaced} was replaced`);
  }
});

test('an item whose controller only got the countdown closures (no playback attach) detaches those', () => {
  const c = stubController();
  const link = new Link();
  const start = () => 'start';
  link.attachCountdown(c, start, () => 'reset', () => 'refresh');
  link.detach();
  for (const m of ['cylStartCountdown', 'cylResetCountdown', 'cylRefreshCountdown']) {
    assert.equal(c[m], EMPTY[m], `${m} is the empty closure`);
  }
  assert.deepEqual(c.calls, [], 'no restart closure of this item: the readout is not reset');
});

test('a controller that only got the playback closures (no countdown attach) detaches those', () => {
  const c = stubController();
  const link = new Link();
  link.attachPlayback(c, () => 'restart', () => 'hold', () => 'pause', () => 'resume');
  link.detach();
  for (const m of ['cylRestart', 'cylHold', 'cylPause', 'cylResume']) {
    assert.equal(c[m], EMPTY[m], `${m} is the empty closure`);
  }
  assert.deepEqual(c.calls, ['resetAnimation', 'noteCountdown(0, 0)']);
});

test('a second detach does nothing even when the controller holds the first detach\'s closures again', () => {
  const c = stubController();
  const link = new Link();
  const mine = attachItem(link, c);
  link.detach();
  c.calls.length = 0;
  for (const m of MEMBERS) {
    c[m] = mine[m];
  }
  link.detach();
  for (const m of MEMBERS) {
    assert.equal(c[m], mine[m], `${m} is left as it is`);
  }
  assert.deepEqual(c.calls, []);
});

// [EN] A mixed attach: playback on c1, countdown on c2. The second attach does not move the closures the first one installed, and
//      the link follows the documented rule (a later attach replaces the kept controller): detach acts on c2, not on c1.
// [CN] 混合关联：播放闭包给 c1，倒计时闭包给 c2。后一次 attach 不会移动前一次安装的闭包，并且 link 遵循已记录的规则
//      （后一次 attach 替换所保存的控制器）：detach 作用于 c2，而不是 c1。
test('playback on one controller, then countdown on another: the second attach does not move the first, detach acts on the second', () => {
  const c1 = stubController();
  const c2 = stubController();
  const link = new Link();
  const restart = () => 'restart', hold = () => 'hold', pause = () => 'pause', resume = () => 'resume';
  const start = () => 'start', reset = () => 'reset', refresh = () => 'refresh';
  link.attachPlayback(c1, restart, hold, pause, resume);
  link.attachCountdown(c2, start, reset, refresh);
  assert.deepEqual([c1.cylRestart, c1.cylHold, c1.cylPause, c1.cylResume], [restart, hold, pause, resume], 'c1 keeps the playback closures');
  assert.deepEqual([c1.cylStartCountdown, c1.cylResetCountdown, c1.cylRefreshCountdown],
    [EMPTY.cylStartCountdown, EMPTY.cylResetCountdown, EMPTY.cylRefreshCountdown], 'c1 got no countdown closure');
  assert.deepEqual([c2.cylStartCountdown, c2.cylResetCountdown, c2.cylRefreshCountdown], [start, reset, refresh], 'c2 has the countdown closures');
  assert.deepEqual([c2.cylRestart, c2.cylHold, c2.cylPause, c2.cylResume],
    [EMPTY.cylRestart, EMPTY.cylHold, EMPTY.cylPause, EMPTY.cylResume], 'c2 got no playback closure');
  link.detach();
  assert.deepEqual([c2.cylStartCountdown, c2.cylResetCountdown, c2.cylRefreshCountdown],
    [EMPTY.cylStartCountdown, EMPTY.cylResetCountdown, EMPTY.cylRefreshCountdown], 'detach emptied the countdown members of c2');
  assert.deepEqual([c1.cylRestart, c1.cylHold, c1.cylPause, c1.cylResume], [restart, hold, pause, resume], 'detach left c1 as it was');
  assert.deepEqual(c1.calls, [], 'the readout of c1 is untouched');
  assert.deepEqual(c2.calls, [], 'c2 does not hold this item\'s restart closure, so its readout is untouched');
});

// [EN] The same in the other order: countdown on c1, then playback on c2.
// [CN] 相反的顺序：倒计时闭包给 c1，然后播放闭包给 c2。
test('countdown on one controller, then playback on another: the second attach does not move the first, detach acts on the second', () => {
  const c1 = stubController();
  const c2 = stubController();
  const link = new Link();
  const restart = () => 'restart', hold = () => 'hold', pause = () => 'pause', resume = () => 'resume';
  const start = () => 'start', reset = () => 'reset', refresh = () => 'refresh';
  link.attachCountdown(c1, start, reset, refresh);
  link.attachPlayback(c2, restart, hold, pause, resume);
  assert.deepEqual([c1.cylStartCountdown, c1.cylResetCountdown, c1.cylRefreshCountdown], [start, reset, refresh], 'c1 keeps the countdown closures');
  assert.deepEqual([c1.cylRestart, c1.cylHold, c1.cylPause, c1.cylResume],
    [EMPTY.cylRestart, EMPTY.cylHold, EMPTY.cylPause, EMPTY.cylResume], 'c1 got no playback closure');
  assert.deepEqual([c2.cylRestart, c2.cylHold, c2.cylPause, c2.cylResume], [restart, hold, pause, resume], 'c2 has the playback closures');
  link.detach();
  assert.deepEqual([c2.cylRestart, c2.cylHold, c2.cylPause, c2.cylResume],
    [EMPTY.cylRestart, EMPTY.cylHold, EMPTY.cylPause, EMPTY.cylResume], 'detach emptied the playback members of c2');
  assert.deepEqual(c2.calls, ['resetAnimation', 'noteCountdown(0, 0)'], 'c2 held the restart closure, so its readout was reset');
  assert.deepEqual([c1.cylStartCountdown, c1.cylResetCountdown, c1.cylRefreshCountdown], [start, reset, refresh], 'detach left c1 as it was');
  assert.deepEqual(c1.calls, [], 'the readout of c1 is untouched');
});

// [EN] Source-text check of the hold closure of the view (it is not executed on Node): `stopAnimation()` and `showAnimationLastFrame()`
//      show the animation again after a pass that ended on the still image. The line is matched inside the closure only, and not when commented out.
// [CN] 视图中 hold 闭包的源码文本检查（不在 Node 上执行）：`stopAnimation()` 与 `showAnimationLastFrame()` 在已停在静态图片上的一遍播放后
//      重新显示动画。只在闭包内匹配该行，注释掉的行不算。
test('the hold closure of the view shows the animation again after a pass that ended on the still image', async () => {
  const source = await (await import('node:fs/promises')).readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  const start = source.indexOf('const hold: (lastFrame: boolean) => void');
  const end = source.indexOf('const pause:', start);
  assert.ok(start >= 0 && end > start, 'the hold closure is found');
  assert.match(source.slice(start, end), /^\s*this\.cylShowsImageAfterEnd = false;\s*$/m);
});
