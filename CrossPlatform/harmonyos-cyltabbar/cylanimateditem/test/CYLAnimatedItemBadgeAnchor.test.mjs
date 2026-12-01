// [EN] Where the item's badge anchors (docs/Animated-Item-Badge-CrossPlatform.md, edge cases). Run: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] item 角标的锚定位置（docs/Animated-Item-Badge-CrossPlatform.md 的边界准则）。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
const { cylAnimatedItemBadgeAnchor, CYLAnimatedItemBadgeAnchorPlace } = await import('../src/main/ets/CYLAnimatedItemTypes.ts');

test('with an icon the badge is on the icon slot, with or without a title', () => {
  assert.equal(cylAnimatedItemBadgeAnchor(true, 'Inbox', false), CYLAnimatedItemBadgeAnchorPlace.icon);
  assert.equal(cylAnimatedItemBadgeAnchor(true, '', false), CYLAnimatedItemBadgeAnchorPlace.icon);
});

test('with no icon the badge is on the title', () => {
  assert.equal(cylAnimatedItemBadgeAnchor(false, 'Inbox', false), CYLAnimatedItemBadgeAnchorPlace.title);
});

test('neither icon nor title, or a divider: no badge', () => {
  assert.equal(cylAnimatedItemBadgeAnchor(false, '', false), CYLAnimatedItemBadgeAnchorPlace.none);
  assert.equal(cylAnimatedItemBadgeAnchor(true, 'Inbox', true), CYLAnimatedItemBadgeAnchorPlace.none);
});
