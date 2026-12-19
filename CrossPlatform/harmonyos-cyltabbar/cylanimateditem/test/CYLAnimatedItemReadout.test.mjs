// [EN] Unit tests of CYLAnimatedItemReadout.ts (what a parent reads about an animated item) and of its wiring in the item.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemReadout.ts（父组件可读取的动效条目状态）及其在条目中接线的单元测试。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const { CYLAnimatedItemReadout: R } = await import('../src/main/ets/CYLAnimatedItemReadout.ts');
const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');

test('loaded, failed and a new file', () => {
  const r = new R();
  assert.deepEqual([r.animationReady, r.animationFailed], [false, false]);
  r.noteLoaded();
  assert.deepEqual([r.animationReady, r.animationFailed], [true, false]);
  r.noteFailed();
  assert.deepEqual([r.animationReady, r.animationFailed], [false, true]);
  r.noteAnimationRestart();
  r.noteAnimationRestart();
  assert.equal(r.restartCount, 2);
  r.resetAnimation();
  assert.deepEqual([r.animationReady, r.animationFailed, r.restartCount], [false, false, 0]);
});

test('the countdown is copied; only a running one has seconds left', () => {
  const r = new R();
  r.noteCountdown(1, 12.7);
  assert.deepEqual([r.countdownState, r.countdownRemainingSeconds], [1, 12]);
  r.noteCountdown(2, 5);
  assert.deepEqual([r.countdownState, r.countdownRemainingSeconds], [2, 0]);
  r.noteCountdown(1, -3);
  assert.equal(r.countdownRemainingSeconds, 0);
  r.noteCountdown(1, NaN);
  assert.equal(r.countdownRemainingSeconds, 0);
  r.noteCountdown(0, 9);
  assert.deepEqual([r.countdownState, r.countdownRemainingSeconds], [0, 0]);
});

test('the item feeds the readout and the controller exposes it', () => {
  assert.match(view, /import \{ CYLAnimatedItemReadout \} from '\.\/CYLAnimatedItemReadout'/);
  assert.match(view, /readout: CYLAnimatedItemReadout = new CYLAnimatedItemReadout\(\)/);
  for (const call of ['readout.resetAnimation()', 'readout.noteLoaded()', 'readout.noteFailed()',
    'readout.noteAnimationRestart()', 'readout.noteCountdown(']) {
    assert.ok(view.includes(call), `the item calls ${call}`);
  }
  for (const getter of ['get animationReady()', 'get animationFailed()', 'get countdownState()',
    'get countdownRemainingSeconds()', 'get animationRestartCount()']) {
    assert.ok(view.includes(getter), `the controller has ${getter}`);
  }
});
