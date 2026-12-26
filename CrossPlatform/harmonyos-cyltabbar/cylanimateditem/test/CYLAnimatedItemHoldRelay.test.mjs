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
  r.register(handler, undefined, 0.5, false);
  assert.deepEqual(got, []);
  r.hold(0.5);
  r.hold(1);
  assert.deepEqual(got, [0.5, 1]);
});

test('a hold asked before the handler registered is delivered at registration, before the resting progress', () => {
  const { relay: r, got, handler } = relay();
  r.register(handler, 1, 0.5, true);
  assert.deepEqual(got, [1]);
});

test('an item at rest sends the resting progress at registration, on a change and on deselection', () => {
  const { relay: r, got, handler } = relay();
  r.register(handler, undefined, 0.5, true);
  r.follow(0.5, true, false);
  assert.deepEqual(got, [0.5], 'the same value again gives nothing');
  r.follow(0.8, true, false);
  r.follow(0.8, false, false);
  r.follow(0.8, true, true);
  assert.deepEqual(got, [0.5, 0.8, 0.8], 'nothing while it plays or the host drives it, again on deselection');
});

test('a view that registered while the item played keeps its last frame when only the speed changes (iOS)', () => {
  const { relay: r, got, handler } = relay();
  r.register(handler, undefined, 0, false);
  r.follow(0.5, false, false);
  r.follow(0.5, true, false);
  assert.deepEqual(got, [], 'the value changed while it played is only remembered');
  r.hold(1);
  r.follow(0.5, true, false);
  assert.deepEqual(got, [1], 'a last frame stays');
});

test('the item hands the handler to the context and to the builder, and feeds it', () => {
  assert.match(view, /setHoldHandler\?: \(handler: \(progress: number\) => void\) => void;/);
  assert.match(view, /context\.setHoldHandler = this\.cylSetHoldHandler;/);
  assert.match(view, /setRestartHandler: this\.cylSetRestartHandler,\s*setHoldHandler: this\.cylSetHoldHandler/);
  assert.match(view, /this\.cylHoldRelay\.register\(handler, this\.cylHoldToken !== 0 \? this\.cylHoldProgress : undefined,\s*cylAnimatedItemClampProgress\(this\.animationRestingProgress\), this\.cylOwnViewRests\(\)\);/);
  assert.match(view, /this\.cylUpdateContext\(\);\s*this\.cylHoldRelay\.hold\(this\.cylHoldProgress\);/);
  assert.match(view, /this\.cylHoldRelay\.follow\(cylAnimatedItemClampProgress\(this\.animationRestingProgress\), this\.cylOwnViewRests\(\),\s*\(selectionChanged && !this\.isItemSelected\) \|\| \(this\.drivesAnimationPlayback && !this\.cylLastDrives\)\);/);
  assert.equal(view.match(/this\.cylLastDrives = this\.drivesAnimationPlayback;/g)?.length, 2, 'stored at the start and after every change');
  // [EN] Rive has no progress: an unselected .riv item must not get its resting progress as a stop. [CN] Rive 没有进度：未选中的 .riv 条目不能把静止进度当作停住。
  assert.match(view, /return this\.drivesAnimationPlayback && !this\.cylPlayState\.playing && !\(this\.isItemSelected && this\.showsLastFrameWhenSelected\) &&\s*cylAnimatedItemTypeOf\(this\.animationUrl\) !== 'Rive';/);
});
