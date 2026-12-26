// [EN] Unit tests of CYLAnimatedItemReadout.ts (what a parent reads about an animated item) and of its wiring in the item.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemReadout.ts（父组件可读取的动效条目状态）及其在条目中接线的单元测试。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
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
  assert.match(view, /import \{ CYLAnimatedItemReadout[^}]*\} from '\.\/CYLAnimatedItemReadout'/);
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

test('the item installs its closures through the link and detaches through it after the didStop event (the behaviour is in CYLAnimatedItemControllerLink.test.mjs)', () => {
  assert.match(view, /this\.cylControllerLink\.attachPlayback\(this\.controller, restart, hold, pause, resume\);/);
  assert.match(view, /this\.cylControllerLink\.attachCountdown\(this\.controller, start, reset, refresh\);/);
  const teardown = view.slice(view.indexOf('private cylTeardown(): void {'), view.indexOf('private cylDetachController(): void {'));
  assert.match(teardown, /this\.cylDetachController\(\);\s*\}/);
  assert.ok(teardown.indexOf("'cyl.animation.didStop'") >= 0 && teardown.indexOf("'cyl.animation.didStop'") < teardown.indexOf('this.cylDetachController()'), 'the controller is detached after the didStop event');
  assert.match(view, /private cylDetachController\(\): void \{\s*this\.cylControllerLink\.detach\(\);\s*\}/);
});

test('the view: the controller class implements the target, every default is the matching empty closure, the link is per item', () => {
  assert.match(view, /export class CYLAnimatedItemController implements CYLAnimatedItemControllerTarget \{/);
  for (const m of ['Restart', 'Hold', 'Pause', 'Resume', 'StartCountdown', 'ResetCountdown', 'RefreshCountdown']) {
    assert.match(view, new RegExp(`\\n {2}cyl${m}: .+ = cylControllerNo${m};`), `cyl${m} starts as the empty closure`);
  }
  assert.match(view, /\n {2}private cylControllerLink: CYLAnimatedItemControllerLink = new CYLAnimatedItemControllerLink\(\);/);
});

const { cylAnimatedItemFileKnownMissing: knownMissing } = await import('../src/main/ets/CYLAnimatedItemReadout.ts');

test('animationReady: in place before loaded; a failure and a new file clear it', () => {
  const r = new R();
  r.noteInPlace();
  assert.deepEqual([r.animationReady, r.animationFailed], [true, false]);
  r.noteFailed();
  assert.deepEqual([r.animationReady, r.animationFailed], [false, true]);
  r.resetAnimation();
  assert.deepEqual([r.animationReady, r.animationFailed], [false, false]);
});

test('a file is known missing only when it is a rawfile and no candidate opens; opened descriptors are closed', () => {
  const closed = [];
  const reader = {
    getRawFdSync: (name) => { if (name !== 'here.json') { throw new Error('none'); } return {}; },
    closeRawFdSync: (name) => closed.push(name)
  };
  assert.equal(knownMissing('https://example.com/a.json', undefined, ['a.json'], reader), false);
  assert.equal(knownMissing('', '{"v":1}', [''], reader), false);
  assert.equal(knownMissing('dir/here.json', undefined, ['dir/here.json', 'here.json'], reader), false);
  assert.deepEqual(closed, ['here.json']);
  assert.equal(knownMissing('dir/no.json', undefined, ['dir/no.json', 'no.json'], reader), true);
});

test('the item notes in place after the reset and before the context', () => {
  assert.match(view, /this\.controller\?\.cylReadout\.resetAnimation\(\);[\s\S]*?this\.cylNoteInPlace\(\);\s*this\.cylUpdateContext\(\);/);
  assert.match(view, /if \(CYLAnimatedItemEngineViews\.hasView\(source\.type\) && !cylAnimatedItemFileKnownMissing\(/);
});

test('a stop asked before the first attach is kept once; a later restart drops it; after an attach nothing is kept', () => {
  const r = new R();
  r.noteHoldRequest(false);
  r.resetAnimation();
  assert.equal(r.takeHoldRequest(), false);
  assert.equal(r.takeHoldRequest(), undefined);
  r.noteHoldRequest(true);
  r.clearHoldRequest();
  assert.equal(r.takeHoldRequest(), undefined);
  r.attachedOnce = true;
  r.noteHoldRequest(true);
  assert.equal(r.takeHoldRequest(), undefined);
});

test('the controller records the calls and the item delivers the kept one after the new file is set up', () => {
  assert.match(view, /restartAnimation\(\): void \{\s*this\.cylReadout\.clearHoldRequest\(\);/);
  assert.match(view, /stopAnimation\(\): void \{\s*this\.cylReadout\.noteHoldRequest\(false\);/);
  assert.match(view, /showAnimationLastFrame\(\): void \{\s*this\.cylReadout\.noteHoldRequest\(true\);/);
  assert.match(view, /this\.cylAnimationDidChange\(\);\s*\/\/[^\n]*\n\s*const lastFrameAsked[\s\S]*?this\.controller\?\.cylHold\(lastFrameAsked\);/);
});

test('the seconds left are read from the clock while running, as iOS', () => {
  const r = new R();
  let left = 5;
  r.noteCountdown(1, 5, () => left);
  assert.equal(r.countdownRemainingSeconds, 5);
  left = 4;
  assert.equal(r.countdownRemainingSeconds, 4, 'no second note is needed');
  for (const bad of [NaN, -1, Infinity]) {
    left = bad;
    assert.equal(r.countdownRemainingSeconds, 0);
  }
  left = 3;
  r.noteCountdown(2, 0, () => left);
  assert.equal(r.countdownRemainingSeconds, 0, 'finished');
  r.noteCountdown(0, 0);
  left = 9;
  assert.equal(r.countdownRemainingSeconds, 0, 'detached');
});

test('the item hands the readout a reader of its clock', () => {
  assert.match(view, /noteCountdown\(this\.cylCountdown\.state, this\.cylCountdown\.remainingSeconds,\s*\(\) => this\.cylCountdown\?\.remainingSeconds \?\? 0\);/);
});
