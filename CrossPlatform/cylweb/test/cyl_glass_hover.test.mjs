// [EN] The hover swell against values computed by the upstream bilalgursen/liquid-glass (commit 2107a389). The upstream press is not
//      ported: a press stays still, as on iOS (browser test "a pressed glass button stays still").
//      Node 22+: node --test CrossPlatform/cylweb/test/*.test.mjs
// [CN] 悬停放大的数值，与上游 bilalgursen/liquid-glass（提交 2107a389）算出的结果对照。上游的按压未移植：与 iOS 相同，按下时保持不动
//      （浏览器测试「a pressed glass button stays still」）。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import '../src/cyl_glass_hover.js';

const { cylStepSpring, cylHoverScale } = globalThis.cylGlassHoverModel;

const near = (actual, expected) => assert.ok(Math.abs(actual - expected) < 1e-9, `${actual} != ${expected}`);
const run = (target, omega, zeta, frames) => {
  const spring = { x: 0, v: 0 };
  for (let i = 0; i < frames; i++) cylStepSpring(spring, target, omega, zeta, 1 / 60);
  return spring;
};

test('the hover spring moves as upstream stepSpring', () => {
  const check = (spring, x, v) => { near(spring.x, x); near(spring.v, v); };
  check(run(1, 16, 0.6, 6), 0.615105692764008, 7.336349151121422);
  check(run(1, 16, 0.6, 12), 1.0620986334571696, 1.6107866332874754);
});

test('the hover swell is 1.04, but at most 6 px further each side', () => {
  near(cylHoverScale(200), 1.04);
  near(cylHoverScale(600), 1.02);
});
