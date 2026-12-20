// [EN] Unit tests of CYLPagesBottomInset.ts (the bottom height every page keeps free). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLPagesBottomInset.ts（每个页面保留的底部高度）的单元测试。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { cylPagesBottomInset, cylCoveredBottomInset } = await import('../src/main/ets/CYLPagesBottomInset.ts');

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
