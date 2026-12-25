// [EN] Unit tests of CYLLiquidGlassHit.ts (which touches the bar takes instead of the page under it). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLLiquidGlassHit.ts（TabBar 代替其下方页面接收哪些触摸）的单元测试。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { cylBarTakesTouch, cylRaisedHeight } = await import('../src/main/ets/CYLLiquidGlassHit.ts');

test('a Liquid Glass bar with the pages under it takes the touches, whether it is the capsule or the ball', () => {
  assert.equal(cylBarTakesTouch.length, 2, 'the style and the option decide, not the ball');
  assert.equal(cylBarTakesTouch(true, true), true);
});

test('the default mode and the other styles need no layer: no page under a Liquid Glass bar, and their own bar takes the touches', () => {
  assert.equal(cylBarTakesTouch(true, false), false);
  assert.equal(cylBarTakesTouch(false, true), false);
  assert.equal(cylBarTakesTouch(false, false), false);
});

test('the raised part of the plus button is what its image has above the bar, at most the whole image', () => {
  assert.equal(cylRaisedHeight(700, 689.5, 52), 10.5);
  assert.equal(cylRaisedHeight(700, 700, 52), 0);
  assert.equal(cylRaisedHeight(700, 705, 52), 0, 'an image inside the bar');
  assert.equal(cylRaisedHeight(700, 600, 52), 52, 'an image that is above the bar as a whole');
});
