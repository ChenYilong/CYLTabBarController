// [EN] Unit tests of CYLTouchOnce: the drag and the click of one touch run the tap of a tab once. Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLTouchOnce 的单元测试：一次触摸的拖动与点击只执行一次 Tab 的点击。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { CYLTouchOnce } = await import('../src/main/ets/CYLTouchOnce.ts');

test('the second of the drag and the click of one touch is not a tap, whichever comes first', () => {
  const once = new CYLTouchOnce();
  once.start();
  assert.equal(once.take(1), true);
  assert.equal(once.take(1), false);
});

test('a new touch on the same tab is a tap again: a double tap stays two taps', () => {
  const once = new CYLTouchOnce();
  once.start();
  once.take(1);
  once.start();
  assert.equal(once.take(1), true);
});

test('another tab in the same touch is a tap', () => {
  const once = new CYLTouchOnce();
  once.start();
  once.take(1);
  assert.equal(once.take(2), true);
});

test('a click without a touch, as a screen reader sends it, is a tap each time', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const once = new CYLTouchOnce();
  assert.equal(once.take(1), true);
  t.mock.timers.tick(199);
  assert.equal(once.take(1), false, 'the click that belongs to the same release');
  t.mock.timers.tick(1);
  assert.equal(once.take(1), true);
});

test('the timer of an earlier tap does not end a later touch', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const once = new CYLTouchOnce();
  once.take(1);
  t.mock.timers.tick(150);
  once.start();
  once.take(1);
  t.mock.timers.tick(100);
  assert.equal(once.take(1), false);
});
