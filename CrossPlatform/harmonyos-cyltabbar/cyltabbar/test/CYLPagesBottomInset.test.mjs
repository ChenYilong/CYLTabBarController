// [EN] Unit tests of CYLPagesBottomInset.ts (the bottom height every page keeps free). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLPagesBottomInset.ts（每个页面保留的底部高度）的单元测试。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { cylPagesBottomInset, cylCoveredBottomInset, cylBottomInsetPlan } = await import('../src/main/ets/CYLPagesBottomInset.ts');

test('a hidden bar (hidden, hidden by scrolling, keyboard) keeps nothing free', () => {
  assert.equal(cylPagesBottomInset(false, true, 85), 0);
  assert.equal(cylPagesBottomInset(false, false, 56), 0);
});

test('a bar that does not lie over the pages (Default, System) keeps nothing free', () => {
  assert.equal(cylPagesBottomInset(true, false, 56), 0);
});

test('a bar that lies over the pages (FlatDesign, Liquid Glass) keeps exactly its measured height free', () => {
  assert.equal(cylPagesBottomInset(true, true, 85), 85);
  assert.equal(cylPagesBottomInset(true, true, 56), 56);
});

test('a measured ball height (42 vp, the minimized Liquid Glass row) is kept as it is', () => {
  assert.equal(cylPagesBottomInset(true, true, 42), 42);
});

test('a negative measure counts as 0', () => {
  assert.equal(cylPagesBottomInset(true, true, -5), 0);
});

test('the default mode covers nothing: the reported inset is 0 whatever the bar shows', () => {
  assert.equal(cylCoveredBottomInset(false, true, true, 85), 0);
  assert.equal(cylCoveredBottomInset(false, true, true, 42), 0);
});

test('the opt-out reports the bar height (the ball height while minimized) for FlatDesign and Liquid Glass, the number the default mode pads', () => {
  assert.equal(cylCoveredBottomInset(true, true, true, 85), 85);
  assert.equal(cylCoveredBottomInset(true, true, true, 42), cylPagesBottomInset(true, true, 42));
});

test('the opt-out reports 0 for a hidden bar and for the Default and System styles', () => {
  assert.equal(cylCoveredBottomInset(true, false, true, 85), 0);
  assert.equal(cylCoveredBottomInset(true, true, false, 56), 0);
});

test('a negative measure reports 0 and a fractional one is reported as it is (no rounding)', () => {
  assert.equal(cylCoveredBottomInset(true, true, true, -5), 0);
  assert.equal(cylCoveredBottomInset(true, true, true, 65.142857), 65.142857);
});

test('a default-mode controller that starts while the key holds 85 does not write it, and still calls the callback once', () => {
  const plan = cylBottomInsetPlan(false, -1, 85, 0);
  assert.equal(plan.writeKey, false);
  assert.equal(plan.callCallback, true);
});

test('a default-mode controller that starts while the key is absent writes 0, so the key exists from the start', () => {
  const plan = cylBottomInsetPlan(false, -1, undefined, 0);
  assert.equal(plan.writeKey, true);
  assert.equal(plan.callCallback, true);
});

test('an opt-out controller writes whenever the key differs from its inset, also when its own cache already equals it (a stale 0 is repaired)', () => {
  assert.equal(cylBottomInsetPlan(true, 85, 0, 85).writeKey, true);
  assert.equal(cylBottomInsetPlan(true, 85, 0, 85).callCallback, false);
  assert.equal(cylBottomInsetPlan(true, -1, undefined, 0).writeKey, true);
  assert.equal(cylBottomInsetPlan(true, 85, 85, 85).writeKey, false);
});

test('a live switch from opt-out to default writes 0 over the value the controller wrote itself', () => {
  const plan = cylBottomInsetPlan(false, 85, 85, 0);
  assert.equal(plan.writeKey, true);
  assert.equal(plan.callCallback, true);
});

test('a default-mode controller whose value does not change neither writes nor calls', () => {
  const plan = cylBottomInsetPlan(false, 0, 85, 0);
  assert.equal(plan.writeKey, false);
  assert.equal(plan.callCallback, false);
});
