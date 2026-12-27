// [EN] The numbers of the press motion against values computed by the upstream bilalgursen/liquid-glass (commit 2107a389).
//      Node 22+: node --test CrossPlatform/cylweb/test/*.test.mjs
// [CN] 按压动效的数值，与上游 bilalgursen/liquid-glass（提交 2107a389）算出的结果对照。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import '../src/cyl_glass_press.js';

const { cylStepSpring, cylRubberBand, cylPressScale, cylLightRadius, cylPullLimit, cylPullStretch } = globalThis.cylGlassPressModel;

const near = (actual, expected) => assert.ok(Math.abs(actual - expected) < 1e-9, `${actual} != ${expected}`);
const run = (target, omega, zeta, frames) => {
  const spring = { x: 0, v: 0 };
  for (let i = 0; i < frames; i++) cylStepSpring(spring, target, omega, zeta, 1 / 60);
  return spring;
};

test('the springs move as upstream stepSpring', () => {
  const check = (spring, x, v) => { near(spring.x, x); near(spring.v, v); };
  check(run(1, 16, 0.6, 6), 0.615105692764008, 7.336349151121422);
  check(run(1, 16, 0.6, 12), 1.0620986334571696, 1.6107866332874754);
  check(run(1, 2 * Math.PI / 0.42, 1, 6), 0.44083375492109933, 5.01369753349928);
  check(run(1, 2 * Math.PI / 0.24, 0.8, 6), 0.8358070519064893, 5.373201661477329);
  check(run(10, 2 * Math.PI / 0.5, 1 - 0.42, 9), 7.497270719569397, 51.66344506250825);
});

test('the swell cap, the light radius, the rubber band, the pull limit and the stretch', () => {
  near(cylPressScale(120), 1.08);
  near(cylPressScale(300), 1.04);
  near(cylLightRadius(30, 20), 36);
  near(cylLightRadius(400, 40), 180);
  near(cylRubberBand(40, 10), 6.875);
  near(cylRubberBand(-7, 16), -3.103274559193956);
  near(cylRubberBand(5, 0), 0);
  near(cylPullLimit(40), 10);
  near(cylPullLimit(100), 7);
  near(cylPullStretch(4, 0, 40, 40), 0.05);
  near(cylPullStretch(40, 0, 100, 100), 0.12);
});
