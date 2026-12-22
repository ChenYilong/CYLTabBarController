// [EN] Unit tests of CYLLiquidGlassHit.ts (when the minimized ball alone takes the touches). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLLiquidGlassHit.ts（何时只有缩小成球的 TabBar 接收触摸）的单元测试。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { cylBallTakesTouch } = await import('../src/main/ets/CYLLiquidGlassHit.ts');

test('only a minimized ball with the pages under the bar takes the touches', () => {
  assert.equal(cylBallTakesTouch(true, true), true);
});

test('the expanded capsule keeps passing touches through, with or without the option', () => {
  assert.equal(cylBallTakesTouch(false, true), false);
  assert.equal(cylBallTakesTouch(false, false), false);
});

test('the default mode keeps passing touches through even when minimized (no page under the ball)', () => {
  assert.equal(cylBallTakesTouch(true, false), false);
});
