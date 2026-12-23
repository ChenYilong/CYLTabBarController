// [EN] Unit tests of CYLAnimatedItemHoldRelay.ts (what an own animationBuilder gets through setHoldHandler) and of its wiring.
//      Node 22.18+.
// [CN] CYLAnimatedItemHoldRelay.ts（自定义 animationBuilder 通过 setHoldHandler 得到的内容）及其接线的单元测试。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const { CYLAnimatedItemHoldRelay } = await import('../src/main/ets/CYLAnimatedItemHoldRelay.ts');
const view = readFileSync(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');

function relay() {
  const got = [];
  return { relay: new CYLAnimatedItemHoldRelay(), got, handler: (progress) => got.push(progress) };
}

test('a stop and a last frame reach the registered handler; without one nothing happens', () => {
  const { relay: r, got, handler } = relay();
  r.hold(1);
  r.register(handler, undefined, undefined);
  assert.deepEqual(got, []);
  r.hold(0.5);
  r.hold(1);
  assert.deepEqual(got, [0.5, 1]);
});

test('a hold asked before the handler registered is delivered at registration, before the resting progress', () => {
  const { relay: r, got, handler } = relay();
  r.register(handler, 1, 0.5);
  assert.deepEqual(got, [1]);
});

test('an item at rest sends the resting progress at registration, on a change and on deselection', () => {
  const { relay: r, got, handler } = relay();
  r.register(handler, undefined, 0.5);
  r.follow(0.5, false);
  assert.deepEqual(got, [0.5], 'the same value again gives nothing');
  r.follow(0.8, false);
  r.follow(undefined, false);
  r.follow(0.8, true);
  assert.deepEqual(got, [0.5, 0.8, 0.8], 'nothing while it plays or the host drives it, again on deselection');
});

test('the item hands the handler to the context and to the builder, and feeds it', () => {
  assert.match(view, /setHoldHandler\?: \(handler: \(progress: number\) => void\) => void;/);
  assert.match(view, /context\.setHoldHandler = this\.cylSetHoldHandler;/);
  assert.match(view, /setRestartHandler: this\.cylSetRestartHandler,\s*setHoldHandler: this\.cylSetHoldHandler/);
  assert.match(view, /this\.cylHoldRelay\.register\(handler, this\.cylHoldToken !== 0 \? this\.cylHoldProgress : undefined, this\.cylOwnViewResting\(\)\);/);
  assert.match(view, /this\.cylUpdateContext\(\);\s*this\.cylHoldRelay\.hold\(this\.cylHoldProgress\);/);
  assert.match(view, /this\.cylHoldRelay\.follow\(this\.cylOwnViewResting\(\), selectionChanged && !this\.isItemSelected\);/);
  assert.match(view, /if \(!this\.drivesAnimationPlayback \|\| this\.cylPlayState\.playing \|\| \(this\.isItemSelected && this\.showsLastFrameWhenSelected\)\) \{\s*return undefined;/);
});
