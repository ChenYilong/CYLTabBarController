// [EN] Unit tests of CYLAnimatedItemGlassPress.ts (the glass button's press motion) and of its wiring in the item. The expected
//      numbers are those of the upstream bilalgursen/liquid-glass (commit 2107a389, engine.ts, glass-layer.tsx).
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemGlassPress.ts（玻璃按钮的按压动效）及其在条目中接线的单元测试。期望值取自上游
//      bilalgursen/liquid-glass（提交 2107a389 的 engine.ts、glass-layer.tsx）。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const { CYLAnimatedItemGlassPress: P } = await import('../src/main/ets/CYLAnimatedItemGlassPress.ts');
const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
const index = await readFile(new URL('../Index.ets', import.meta.url), 'utf8');

const near = (actual, expected, message) => assert.ok(Math.abs(actual - expected) < 1e-9, `${message ?? ''} ${actual} != ${expected}`);

test('the swell is 1.08, but at most 6 vp further each side', () => {
  near(P.pressScale(120), 1.08);
  near(P.pressScale(300), 1.04);
});

test('the light radius is 0.9 x the longer side, 36 to 180 vp', () => {
  near(P.lightRadius(30, 20), 36);
  near(P.lightRadius(100, 40), 90);
  near(P.lightRadius(400, 40), 180);
});

test('the light is white, weaker on dark glass', () => {
  assert.equal(P.lightColor(false), '#4DFFFFFF');
  assert.equal(P.lightColor(true), '#29FFFFFF');
});

test('the springs are upstream omega and zeta as stiffness and damping of a unit mass', () => {
  const check = (spring, omega, zeta) => {
    near(spring.stiffness, omega * omega);
    near(spring.damping, 2 * zeta * omega);
  };
  check(P.pressSpring(), 16, 0.6);
  check(P.lightSpring(true), 2 * Math.PI / 0.24, 0.8);
  check(P.lightSpring(false), 2 * Math.PI / 0.42, 1);
  check(P.pullSpring(true, 100), 2 * Math.PI / 0.23, 1);
  check(P.pullSpring(false, 100), 2 * Math.PI / 0.5, 0.58);
});

test('the pull goes through the rubber band to its limit', () => {
  near(P.rubberBand(40, 10), 6.875);
  near(P.rubberBand(-7, 16), -3.103274559193956);
  near(P.rubberBand(5, 0), 0);
  near(P.pullLimit(40), 10);
  near(P.pullLimit(100), 7);
  near(P.pullLimit(400), 10);
});

test('small glass follows the pointer, large glass only past its edge', () => {
  const small = P.pull(40, 40, 30, 0, 50, 20);
  near(small.x, P.rubberBand(30, 10));
  near(small.y, 0);
  assert.equal(P.pull(200, 40, 30, 0, 130, 20).x, 0);
  near(P.pull(200, 40, 130, 0, 230, 20).x, P.rubberBand(30, 10));
});

test('the glass stretches along the pull and thins across it', () => {
  const along = P.scale(1, 4, 0, 40, 40);
  near(along.x, 1.05);
  near(along.y, 1 / Math.sqrt(1.05));
  near(P.scale(1.08, 0, 0, 40, 40).x, 1.08);
  near(P.scale(1, 100, 0, 100, 100).x, 1.12, 'large glass stretches less');
});

test('the item presses only drawn, enabled, non-bare glass, and does not pull a draggable one', () => {
  assert.match(view, /private cylGlassPressable\(\): boolean \{\s*return this\.cylItemGlassDrawn\(\) && this\.cylEnabled\(\) && !this\.isBare && !this\.cylInternalDivider;/);
  assert.match(view, /this\.cylGlassTouch\(event\)/);
  assert.match(view, /if \(this\.isDragEnabled\) \{/);
  assert.match(view, /\.scale\(\{ x: this\.cylGlassPressable\(\) \? this\.cylGlassScaleX : 1,/);
});

test('nothing new is exported', () => {
  assert.doesNotMatch(index, /GlassPress/);
});
