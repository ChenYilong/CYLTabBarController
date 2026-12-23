// [EN] Unit tests of CYLAnimatedItemPlayState.ts (whether a stop posts `cyl.animation.didStop`) and of its wiring in the item.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemPlayState.ts（停住时是否发出 `cyl.animation.didStop`）及其在条目中接线的单元测试。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const { CYLAnimatedItemPlayState: State } = await import('../src/main/ets/CYLAnimatedItemPlayState.ts');
const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');

test('only the first end of a playing pass reports it', () => {
  const state = new State();
  assert.equal(state.end(), false);
  state.start(true);
  assert.equal(state.end(), true);
  assert.equal(state.end(), false);
});

test('nothing plays without an animation', () => {
  const state = new State();
  state.start(false);
  assert.equal(state.end(), false);
});

test('the hold closure reads the state first and posts didStop after the context, for a stop only', () => {
  assert.match(view, /const wasPlaying: boolean = this\.cylPlayState\.end\(\);[\s\S]*?this\.cylUpdateContext\(\);\s*this\.cylHoldRelay\.hold\(this\.cylHoldProgress\);\s*if \(wasPlaying && !lastFrame\) \{\s*this\.cylPostAnimationEvent\('cyl\.animation\.didStop'\);/);
});

test('a failed file and an ended play-once pass are not playing', () => {
  assert.match(view, /this\.animationFailed = true;\s*this\.cylPlayState\.end\(\);/);
  assert.match(view, /url !== this\.animationUrl \|\| this\.animationLoops\) \{\s*return;\s*\}\s*this\.cylPlayState\.end\(\);/);
});

test('a restart, a new selection, a new flag and a new file start the play state; a stop kept until the item appears ends it', () => {
  const change = view.slice(view.indexOf('  private cylUpdatePlayState('), view.indexOf('  cylPostAnimationEvent('));
  assert.match(change, /if \(restarted\) \{\s*this\.cylPlayState\.start\(this\.cylMakesAnimation\(\)\);/);
  assert.match(change, /\} else if \(this\.cylHoldToken === 0 && \(frameRuleChanged \|\|[\s\S]*?\)\)\) \{\s*this\.cylPlayState\.start\(this\.cylMakesAnimation\(\)\);/);
  assert.match(change, /this\.cylUpdatePlayState\(restarted, selectionChanged\);/);
  assert.match(change, /this\.cylLastSelected = this\.isItemSelected;\s*this\.cylLastLoops = this\.animationLoops;\s*this\.cylLastShowsLastFrame = this\.showsLastFrameWhenSelected;/);
  assert.match(view, /this\.cylPlayState\.start\(this\.isItemSelected && this\.drivesAnimationPlayback && !this\.showsLastFrameWhenSelected &&\s*this\.cylMakesAnimation\(\)\);/);
  assert.match(view, /this\.cylPlayState\.end\(\);\s*this\.controller\?\.cylHold\(lastFrameAsked\);/);
});
