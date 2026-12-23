// [EN] Unit tests of CYLAnimatedItemLayout.ts (alignment, content insets, accessory size, drag offset) and of their wiring in the item.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemLayout.ts（对齐、内边距、附件尺寸、拖动偏移）及其在条目中接线的单元测试。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { readFileSync } from 'node:fs';

const L = await import('../src/main/ets/CYLAnimatedItemLayout.ts');
const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');

test('the accessory side is used as it is, as iOS: 0 stays 0, a negative is 0, NaN and Infinity are 18', () => {
  assert.equal(L.cylAnimatedItemAccessorySide(24), 24);
  assert.equal(L.cylAnimatedItemAccessorySide(0), 0);
  assert.equal(L.cylAnimatedItemAccessorySide(-4), 0);
  for (const bad of [NaN, Infinity, -Infinity]) assert.equal(L.cylAnimatedItemAccessorySide(bad), 18);
  assert.match(view, /@Prop accessoryWidth: number = CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE;/);
  assert.match(view, /@Prop accessoryHeight: number = CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE;/);
  assert.match(view, /\.margin\(!this\.cylShowsIconOrTitle\(\) \|\| \(!this\.cylIsEmpty\(this\.accessoryImage\) && cylAnimatedItemAccessorySide\(this\.accessoryWidth\) === 0\) \? 0 :/,
    'no spacing next to a picture 0 wide');
  assert.match(view, /\.constraintSize\(\{ minWidth: this\.cylAccessoryDrawsNothing\(\) \? 0 : 44, minHeight: this\.cylAccessoryDrawsNothing\(\) \? 0 : 44 \}\)/,
    'no 44 vp box around a picture with a side of 0');
});

test('the fixed padding is used only while no inset is set; set insets are the whole margin, as iOS', () => {
  const none = undefined;
  assert.deepEqual(L.cylAnimatedItemPadding(4, 4, none, none, none, none, 0), { top: 4, bottom: 4, left: 4, right: 4 });
  assert.deepEqual(L.cylAnimatedItemPadding(8, 12, none, none, none, none, 0), { top: 8, bottom: 8, left: 12, right: 12 });
  assert.deepEqual(L.cylAnimatedItemPadding(4, 4, 0, 0, 0, 0, 0), { top: 0, bottom: 0, left: 0, right: 0 });
  assert.deepEqual(L.cylAnimatedItemPadding(8, 12, 2, 2, 3, 3, 0), { top: 2, bottom: 2, left: 3, right: 3 });
  assert.deepEqual(L.cylAnimatedItemPadding(4, 4, 2, 3, 5, 6, 8), { top: 2, bottom: 3, left: 13, right: 14 });
  assert.deepEqual(L.cylAnimatedItemPadding(4, 4, 7, none, none, none, 0), { top: 7, bottom: 0, left: 0, right: 0 }, 'an unset side is 0');
  assert.deepEqual(L.cylAnimatedItemPadding(4, 4, none, none, none, none, 8), { top: 4, bottom: 4, left: 12, right: 12 }, 'the background inset is added');
});

test('bad insets count as 0 but as set', () => {
  assert.deepEqual(L.cylAnimatedItemPadding(4, 4, -2, NaN, -1, 7, -9), { top: 0, bottom: 0, left: 0, right: 7 });
  assert.deepEqual(L.cylAnimatedItemPadding(4, 4, Infinity, -Infinity, Infinity, 7, Infinity), { top: 0, bottom: 0, left: 0, right: 7 });
  assert.equal(L.cylAnimatedItemHasInsets(NaN, undefined, undefined, undefined), true);
  assert.equal(L.cylAnimatedItemHasInsets(undefined, undefined, undefined, 0), true);
  assert.equal(L.cylAnimatedItemHasInsets(undefined, undefined, undefined, undefined), false);
});

test('the item leaves the insets unset by default and has no minimum height once one is set', () => {
  for (const side of ['Top', 'Bottom', 'Left', 'Right']) {
    assert.ok(view.includes(`@Prop contentInset${side}: number | undefined = undefined;`), side);
  }
  assert.match(view, /\.constraintSize\(\{ minHeight: this\.isBare \|\| this\.cylInternalDivider \|\|\s*cylAnimatedItemHasInsets\(this\.contentInsetTop, this\.contentInsetBottom, this\.contentInsetLeft, this\.contentInsetRight\) \? 0 : 44 \}\)/);
});

test('a bare icon grows by the insets around it', () => {
  assert.equal(L.cylAnimatedItemBareSide(32, 8, 8), 48);
  assert.equal(L.cylAnimatedItemBareSide(32, undefined, undefined), 32);
  assert.equal(L.cylAnimatedItemBareSide(32, -8, NaN), 32);
  assert.equal(L.cylAnimatedItemBareSide(32, 6, undefined), 38);
  assert.match(view, /cylIsBareIcon\(\) \? cylAnimatedItemBareSide\(this\.iconSize, this\.contentInsetLeft, this\.contentInsetRight\)/);
  assert.match(view, /cylIsBareIcon\(\) \? cylAnimatedItemBareSide\(this\.iconSize, this\.contentInsetTop, this\.contentInsetBottom\)/);
});

test('iconHidden also hides the badge on a title without an icon', () => {
  const title = view.slice(view.indexOf('  cylTitle() {'), view.indexOf('private cylBadgeIsOnTitle()'));
  assert.match(title, /CYLBadgeView\(\{ badge: this\.cylBadge, anchorWidth: 1,[^\n]*\}\)\s*\}\s*\.width\(1\)\s*\.height\(1\)\s*(\/\/[^\n]*\n\s*)?\.visibility\(this\.iconHidden \? Visibility\.Hidden : Visibility\.Visible\)/);
});

test('the enum values are those of iOS', () => {
  assert.match(view, /export enum CYLAnimatedItemAxis \{\s*Horizontal = 0,\s*Vertical = 1\s*\}/);
  assert.match(view, /export enum CYLAnimatedItemAccessoryPlacement \{\s*Leading = 0,\s*Trailing = 1,\s*TopTrailing = 2\s*\}/);
});

test('right-to-left: the gaps are start / end and the insets stay left / right', () => {
  assert.match(view, /\? \{ top: LengthMetrics\.vp\(gap\) \} : \{ start: LengthMetrics\.vp\(gap\) \};/);
  assert.match(view, /return \{ top: padding\.top, bottom: padding\.bottom, left: padding\.left, right: padding\.right \};/);
});

test('the tab bar passes neither axis nor alignment to its items', () => {
  const bar = readFileSync(new URL('../../cyltabbar/src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8');
  const calls = bar.split('CYLAnimatedItemView({').slice(1).map((part) => part.slice(0, part.indexOf('})')));
  assert.ok(calls.length >= 2);
  for (const call of calls) assert.doesNotMatch(call, /\b(axis|alignment):/);
});

test('only Leading is leading', () => {
  assert.equal(L.cylAnimatedItemIsLeading(L.CYLAnimatedItemAlignment.Leading), true);
  assert.equal(L.cylAnimatedItemIsLeading(L.CYLAnimatedItemAlignment.Center), false);
  assert.equal(L.cylAnimatedItemIsLeading(7), false);
});

test('the alignment prop is typed 0 | 1, the class values have that type, the fallback for other numbers stays', () => {
  const layout = readFileSync(new URL('../src/main/ets/CYLAnimatedItemLayout.ts', import.meta.url), 'utf8');
  assert.match(layout, /export type CYLAnimatedItemAlignmentValue = 0 \| 1;/);
  assert.match(layout, /static readonly Center: CYLAnimatedItemAlignmentValue = 0;/);
  assert.match(layout, /static readonly Leading: CYLAnimatedItemAlignmentValue = 1;/);
  assert.match(view, /@Prop alignment: CYLAnimatedItemAlignmentValue = 0;/);
  assert.doesNotMatch(view, /@Prop alignment: number/);
  assert.equal(L.CYLAnimatedItemAlignment.Center, 0);
  assert.equal(L.CYLAnimatedItemAlignment.Leading, 1);
  for (const other of [2, -1, NaN]) assert.equal(L.cylAnimatedItemIsLeading(other), false);
});

test('the view is offset only while dragging is set', () => {
  assert.equal(L.cylAnimatedItemDragOffset(true, 12), 12);
  assert.equal(L.cylAnimatedItemDragOffset(false, 12), 0);
  assert.equal(L.cylAnimatedItemDragOffset(true, NaN), 0);
});

test('the item has the props and uses the rules', () => {
  for (const prop of ['alignment: CYLAnimatedItemAlignmentValue', 'contentInsetTop: number \\| undefined', 'contentInsetBottom: number \\| undefined',
    'contentInsetLeft: number \\| undefined', 'contentInsetRight: number \\| undefined', 'accessoryWidth: number', 'accessoryHeight: number', 'iconHidden: boolean', 'dragMovesView: boolean']) {
    assert.ok(new RegExp(`@Prop[^\\n]*\\b${prop}`).test(view), `prop ${prop}`);
  }
  for (const use of ['cylAnimatedItemPadding(', 'cylAnimatedItemAccessorySide(', 'cylAnimatedItemPlacement(', 'cylAnimatedItemDragOffset(']) {
    assert.ok(view.includes(use), `uses ${use}`);
  }
  assert.match(view, /\.visibility\(this\.iconHidden \? Visibility\.Hidden : Visibility\.Visible\)/, 'iconHidden hides the icon but keeps its place');
  assert.doesNotMatch(view, /cylShowsIcon\(\): boolean \{\s*return !this\.iconHidden/, 'iconHidden does not remove the icon from the layout (iOS cylShowsIcon ignores isIconHidden)');
});

test('only a drag that moves the view writes state, and a cancelled drag springs back too', () => {
  const update = view.slice(view.indexOf('.onActionUpdate('), view.indexOf('.onActionEnd('));
  assert.match(update, /if \(this\.cylDrag\.active && this\.dragMovesView\) \{\s*this\.cylDragging = true;\s*this\.cylDragX = event\.offsetX;/,
    'dragMovesView is read on every move (iOS), and state is written only while the view follows');
  const cancel = view.slice(view.indexOf('.onActionCancel('));
  assert.ok(view.includes('.onActionCancel('), 'a cancel handler');
  assert.match(cancel, /this\.cylSpringBack\(\)/, 'the cancel springs back');
});

test('a new drag starts at 0, not at the offset of the last drag', () => {
  const start = view.slice(view.indexOf('PanGesture()'), view.indexOf('.onActionUpdate('));
  assert.match(start, /this\.cylDragX = 0;\s*this\.cylDragY = 0;\s*this\.cylDragging = /);
});

test('dragMovesView switched off during a drag leaves the item where it is, as iOS', () => {
  const spring = view.slice(view.indexOf('private cylSpringBack()'), view.indexOf('private cylHandleTap()'));
  assert.match(spring, /if \(this\.cylDragging && this\.dragMovesView\) \{/, 'no spring back once switched off');
  assert.match(view, /cylAnimatedItemDragOffset\(this\.cylDragging, this\.cylDragX\)/, 'the offset stays while cylDragging is set');
  const start = view.slice(view.indexOf('PanGesture()'), view.indexOf('.onActionUpdate('));
  assert.match(start, /if \(this\.cylDrag\.begin\([^)]*\) && this\.dragMovesView\) \{\s*this\.cylDragX = 0;/, 'a displaced item is reset only by a drag that moves it');
});

test('the spring back takes 200 ms with ease-in-out, as iOS', () => {
  const spring = view.slice(view.indexOf('private cylSpringBack()'), view.indexOf('private cylHandleTap()'));
  assert.match(spring, /getUIContext\(\)\.animateTo\(\{ duration: 200, curve: Curve\.EaseInOut \}/);
});

test('the vertical axis keeps the group centered vertically and moves it to the leading edge horizontally', () => {
  assert.deepEqual(L.cylAnimatedItemPlacement(true, L.CYLAnimatedItemAlignment.Leading), { mainAtStart: false, crossAtStart: true });
  assert.deepEqual(L.cylAnimatedItemPlacement(true, L.CYLAnimatedItemAlignment.Center), { mainAtStart: false, crossAtStart: false });
  assert.deepEqual(L.cylAnimatedItemPlacement(false, L.CYLAnimatedItemAlignment.Leading), { mainAtStart: true, crossAtStart: false });
  assert.deepEqual(L.cylAnimatedItemPlacement(false, L.CYLAnimatedItemAlignment.Center), { mainAtStart: false, crossAtStart: false });
  assert.deepEqual(L.cylAnimatedItemPlacement(true, 7), { mainAtStart: false, crossAtStart: false }, 'any other number is centered');
  assert.match(view, /cylAnimatedItemPlacement\(this\.axis === CYLAnimatedItemAxis\.Vertical, this\.alignment\)/);
  assert.match(view, /alignItems: this\.cylPlacement\(\)\.crossAtStart \? ItemAlign\.Start : ItemAlign\.Center/);
  assert.match(view, /justifyContent: this\.cylPlacement\(\)\.mainAtStart \? FlexAlign\.Start : FlexAlign\.Center/);
});

test('a vertical item takes the width of its parent, so Center and Leading differ in a wide slot (emulator: a Column Flex is content-wide otherwise)', () => {
  assert.match(view, /this\.sizesToContent \? 'auto' : \(this\.axis === CYLAnimatedItemAxis\.Vertical \? '100%' : undefined\)/);
});
