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
