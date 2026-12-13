// [EN] Unit tests of CYLRivePausePolicy.ts (what the Rive player does when it is paused and resumed). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditemrive/test/*.test.mjs
// [CN] CYLRivePausePolicy.ts 的单元测试（Rive 播放器在暂停与恢复时的做法）。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { CYLRivePausePolicy as P } from '../src/main/ets/CYLRivePausePolicy.ts';

test('a pause holds a view that plays, once', () => {
  assert.equal(P.action(true, true, false), P.Hold);
  assert.equal(P.action(true, true, true), P.None, 'already held');
  assert.equal(P.action(true, false, true), P.None);
});

test('a pause never touches a view that rests or has ended, and its end does not start it', () => {
  assert.equal(P.action(true, false, false), P.None);
  assert.equal(P.action(false, false, false), P.None, 'nothing was held: nothing to continue');
  assert.equal(P.action(false, true, false), P.None, 'plays by itself: left alone');
});

test('the end of the pause continues what was held', () => {
  assert.equal(P.action(false, false, true), P.Continue);
  assert.equal(P.action(false, true, true), P.Continue);
});

test('a held view is not playing, and that is not the end of its pass', () => {
  assert.equal(P.mayReportEnd(true), false);
  assert.equal(P.mayReportEnd(false), true);
});

test('the player applies the policy: pause by the file controller, continue by name, forget on a new play or a stop', async () => {
  const source = await readFile(new URL('../src/main/ets/CYLAnimatedItemRive.ets', import.meta.url), 'utf8');
  assert.match(source, /protected applySpeed\(\): void \{[\s\S]*?CYLRivePausePolicy\.action\(this\.paused, playing, this\.heldByPause\)/);
  assert.match(source, /action === CYLRivePausePolicy\.Hold && view\.controller !== null[\s\S]*?view\.controller\.pauseAllAnimations\(\);\s*this\.heldByPause = true;/);
  assert.match(source, /action === CYLRivePausePolicy\.Continue[\s\S]*?machines\.forEach\(\(name: string\): void => \{\s*view\.play\(name, undefined, undefined, true, false\);/);
  assert.match(source, /seenPlaying && CYLRivePausePolicy\.mayReportEnd\(this\.heldByPause\)/);
  assert.match(source, /this\.active = true;\s*\/\/[^\n]*\n\s*this\.cylForgetHeld\(\);/, 'a new play forgets what was held');
  assert.match(source, /this\.active = false;\s*this\.cylForgetHeld\(\);/, 'a stop forgets what was held');
});
