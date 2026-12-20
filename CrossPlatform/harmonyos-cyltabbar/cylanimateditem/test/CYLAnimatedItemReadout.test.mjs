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
  r.noteCountdown(1, Infinity);
  assert.equal(r.countdownRemainingSeconds, 0);
  r.noteCountdown(0, 9);
  assert.deepEqual([r.countdownState, r.countdownRemainingSeconds], [0, 0]);
});

test('the item feeds the readout and the controller exposes it', () => {
  assert.match(view, /import \{ CYLAnimatedItemReadout \} from '\.\/CYLAnimatedItemReadout'/);
  assert.match(view, /cylReadout: CYLAnimatedItemReadout = new CYLAnimatedItemReadout\(\)/);
  for (const call of ['cylReadout.resetAnimation()', 'cylReadout.noteLoaded()', 'cylReadout.noteFailed()',
    'cylReadout.noteAnimationRestart()', 'cylReadout.noteCountdown(']) {
    assert.ok(view.includes(call), `the item calls ${call}`);
  }
  for (const getter of ['get animationReady()', 'get animationFailed()', 'get countdownState()',
    'get countdownRemainingSeconds()', 'get animationRestartCount()']) {
    assert.ok(view.includes(getter), `the controller has ${getter}`);
  }
});

test('a second file after a failed one: noteFailed, then resetAnimation, then noteLoaded', () => {
  const r = new R();
  r.noteFailed();
  r.noteAnimationRestart();
  assert.deepEqual([r.animationReady, r.animationFailed, r.restartCount], [false, true, 1]);
  r.resetAnimation();
  assert.deepEqual([r.animationReady, r.animationFailed, r.restartCount], [false, false, 0]);
  r.noteLoaded();
  assert.deepEqual([r.animationReady, r.animationFailed, r.restartCount], [true, false, 0]);
});

test('the field is internal (cylReadout), only the five getters are public', () => {
  assert.doesNotMatch(view, /\n {2}readout: CYLAnimatedItemReadout/);
  assert.doesNotMatch(view, /controller\??\.readout\./);
});

test('attaching a controller resets its readout before the countdown takes up a cached one', () => {
  const attach = view.indexOf('this.controller.cylReadout.resetAnimation()');
  assert.ok(attach > 0, 'the item resets the readout where the controller is attached');
  assert.ok(view.indexOf('this.controller.cylReadout.noteCountdown(0, 0)') > attach);
  assert.ok(attach < view.indexOf('this.cylSetUpCountdown();', attach), 'before cylSetUpCountdown() runs in aboutToAppear');
});

test('the teardown detaches the controller only where it still holds the closures of this item', () => {
  for (const [m, local] of [['Restart', 'restart'], ['Hold', 'hold'], ['Pause', 'pause'], ['Resume', 'resume'],
    ['StartCountdown', 'start'], ['ResetCountdown', 'reset'], ['RefreshCountdown', 'refresh']]) {
    assert.match(view, new RegExp(`this\\.cylAttached${m} = ${local};`));
    assert.match(view, new RegExp(`this\\.controller\\.cyl${m} = ${local};`));
  }
  const teardown = view.slice(view.indexOf('private cylTeardown(): void {'), view.indexOf('private cylDetachController(): void {'));
  assert.match(teardown, /this\.cylDetachController\(\);\s*\}/);
  assert.ok(teardown.indexOf("'cyl.animation.didStop'") >= 0 && teardown.indexOf("'cyl.animation.didStop'") < teardown.indexOf('this.cylDetachController()'), 'the controller is detached after the didStop event');
  for (const member of ['Restart', 'Hold', 'Pause', 'Resume', 'StartCountdown', 'ResetCountdown', 'RefreshCountdown']) {
    assert.match(view, new RegExp(`controller\\.cyl${member} === this\\.cylAttached${member}\\b`));
  }
  assert.match(view, /if \(ownsReadout\) \{\s*controller\.cylReadout\.resetAnimation\(\);\s*controller\.cylReadout\.noteCountdown\(0, 0\);/);
});
