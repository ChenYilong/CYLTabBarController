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

// [EN] The builder or method that starts with `from`, up to the one that starts with `to`. [CN] 从 `from` 开始到 `to` 之前的部分。
function part(from, to) {
  const start = view.indexOf(from);
  const end = view.indexOf(to, start + from.length);
  assert.ok(start >= 0 && end > start, `${from} .. ${to}`);
  return view.slice(start, end);
}

test('a picture accessory is as large as the picture, a text accessory keeps at least 44 x 44, as the iOS box and tap area', () => {
  assert.match(view, /\.constraintSize\(this\.cylIsEmpty\(this\.accessoryImage\) \? \{ minWidth: 44, minHeight: 44 \} :\s*\{ minWidth: cylAnimatedItemAccessorySide\(this\.accessoryWidth\), minHeight: cylAnimatedItemAccessorySide\(this\.accessoryHeight\) \}\)/);
  assert.doesNotMatch(part('  cylAccessory() {', '  cylTitle() {'), /responseRegion/);
});

test('the item is a row when horizontal or when an accessory sits beside the icon and title', () => {
  assert.equal(L.cylAnimatedItemRootIsRow(false, false), true);
  assert.equal(L.cylAnimatedItemRootIsRow(true, false), false);
  assert.equal(L.cylAnimatedItemRootIsRow(true, true), true);
  assert.equal(L.cylAnimatedItemRootIsRow(false, true), true);
  assert.match(view, /direction: cylAnimatedItemRootIsRow\(this\.axis === CYLAnimatedItemAxis\.Vertical, this\.cylHasInlineAccessory\(\)\) \? FlexDirection\.Row : FlexDirection\.Column,/);
});

test('the icon and title are aligned in their own Flex, between the accessories, with no height of 100%', () => {
  const content = part('  cylContent() {', 'private cylIsBareIcon()');
  assert.match(content, /if \(this\.accessoryPlacement === CYLAnimatedItemAccessoryPlacement\.Leading\) \{\s*this\.cylAccessory\(\)\s*\}[\s\S]*Flex\(\{[\s\S]*?\}\) \{\s*this\.cylGroup\(\)\s*\}[\s\S]*if \(this\.accessoryPlacement === CYLAnimatedItemAccessoryPlacement\.Trailing\) \{\s*this\.cylAccessory\(\)/);
  // [EN] Grown down, a vertical item in a Scroll would be as high as the viewport. [CN] 若向下增长，Scroll 中的竖排条目会与视口同高。
  assert.match(content, /\.flexGrow\(!this\.sizesToContent && this\.axis === CYLAnimatedItemAxis\.Vertical && this\.cylHasInlineAccessory\(\) \? 1 : 0\)\s*\.width\(this\.sizesToContent \? 'auto' : \(this\.axis === CYLAnimatedItemAxis\.Vertical && !this\.cylHasInlineAccessory\(\) \? '100%' : undefined\)\)/);
  assert.match(content, /\.height\(this\.sizesToContent \? 'auto' : undefined\)/);
  const group = part('  cylGroup() {', '  cylContent() {');
  assert.match(group, /this\.cylCornerIcon\(\)[\s\S]*this\.cylIcon\(\)[\s\S]*this\.cylTitle\(\)/);
  assert.doesNotMatch(group, /this\.cylAccessory\(\)/);
  assert.match(view, /return !this\.isBare \|\| this\.cylHasAccessory\(\);/, 'every item that is not bare nests, with an accessory or not');
  assert.match(view, /alignItems: !this\.cylNests\(\) && this\.cylPlacement\(\)\.crossAtStart \? ItemAlign\.Start : ItemAlign\.Center,\s*justifyContent: !this\.cylNests\(\) && this\.cylPlacement\(\)\.mainAtStart \? FlexAlign\.Start : FlexAlign\.Center/, 'a bare item without an accessory is aligned by the root');
});

test('an inline accessory keeps spacing from the icon and title at its start or end, on both axes', () => {
  const accessory = part('  cylAccessory() {', '  cylTitle() {');
  assert.match(accessory, /CYLAnimatedItemAccessoryPlacement\.Leading \? \{ end: LengthMetrics\.vp\(this\.spacing\) \} :\s*this\.accessoryPlacement === CYLAnimatedItemAccessoryPlacement\.Trailing \? \{ start: LengthMetrics\.vp\(this\.spacing\) \} : 0\)/);
  assert.doesNotMatch(accessory, /bottom:/);
});

test('the icon and the accessory do not shrink, the title does, and a title of several lines is centred', () => {
  for (const [from, to] of [['  cylIcon() {', '  cylCornerIcon() {'], ['  cylCornerIcon() {', 'private cylCornerPosition()'], ['  cylAccessory() {', '  cylTitle() {']]) {
    assert.match(part(from, to), /\.flexShrink\(0\)/, from);
  }
  const label = part('  cylTitleLabel() {', 'private cylLeadingGap(');
  assert.doesNotMatch(label, /flexShrink|TextAlign\.Start/);
  assert.match(label, /\.textAlign\(TextAlign\.Center\)/);
});

test('a TopTrailing accessory is centred on the icon corner, outside the icon stack, under the badge', () => {
  const icon = part('  cylIcon() {', '  cylCornerIcon() {');
  assert.doesNotMatch(icon, /this\.cylAccessory\(\)/);
  assert.match(icon, /if \(this\.cylBadge\.value !== null && this\.accessoryPlacement !== CYLAnimatedItemAccessoryPlacement\.TopTrailing\) \{/);
  assert.match(icon, /\.zIndex\(this\.cylBadge\.value !== null && this\.accessoryPlacement !== CYLAnimatedItemAccessoryPlacement\.TopTrailing \? 1 : 0\)/);
  const corner = part('  cylCornerIcon() {', 'private cylCornerPosition()');
  assert.match(corner, /this\.cylIcon\(\)[\s\S]*this\.cylAccessory\(\)[\s\S]*CYLBadgeView\(\{[\s\S]*\.hitTestBehavior\(HitTestMode\.None\)\s*\.visibility\(this\.iconHidden \? Visibility\.Hidden : Visibility\.Visible\)/);
  assert.match(corner, /\.position\(this\.cylCornerPosition\(\)\)/);
  assert.match(corner, /^  cylCornerIcon\(\) \{\s*(?:\/\/.*\s*)?Row\(\) \{/, 'a Stack would count the positioned accessory in its size');
  assert.doesNotMatch(corner, /\.margin\(/, 'the badge layer is positioned, so it takes no room in the Row');
  assert.match(corner, /\.position\(\{ start: LengthMetrics\.vp\(this\.cylBadgeReserve\(\)\), top: LengthMetrics\.vp\(this\.cylBadgeReserve\(\)\) \}\)/);
  assert.match(view, /const titled: boolean = this\.cylTitleText\(\)\.length > 0;/);
  assert.match(view, /return \{ end: LengthMetrics\.vp\(corner - width \/ 2\), top: LengthMetrics\.vp\(corner - height \/ 2 \+ shift\) \};/);
  assert.match(view, /\.clip\(this\.cylItemGlassDrawn\(\) && this\.cylBadge\.value === null &&\s*!\(this\.accessoryPlacement === CYLAnimatedItemAccessoryPlacement\.TopTrailing && this\.cylHasAccessory\(\)\)\)/);
  // [EN] Without an icon it is not dropped: `cylCornerTitle` draws it. [CN] 没有图标时不丢弃：由 `cylCornerTitle` 绘制。
  // [EN] One icon branch for every placement of a nested item, so a placement change does not build the icon again. [CN] 嵌套条目的所有位置共用一个图标分支，改变位置不会重建图标。
  assert.match(part('  cylGroup() {', '  cylContent() {'), /if \(this\.cylShowsIcon\(\) && this\.cylNests\(\)\) \{\s*this\.cylCornerIcon\(\)\s*\} else if \(this\.cylShowsIcon\(\)\) \{/);
  assert.match(corner, /if \(this\.cylHasAccessory\(\) && this\.accessoryPlacement === CYLAnimatedItemAccessoryPlacement\.TopTrailing\) \{[\s\S]*if \(this\.cylShowsIcon\(\) && this\.cylBadge\.value !== null && this\.accessoryPlacement === CYLAnimatedItemAccessoryPlacement\.TopTrailing\) \{/);
  assert.match(corner, /\.zIndex\(this\.cylBadge\.value !== null \|\| this\.accessoryPlacement === CYLAnimatedItemAccessoryPlacement\.TopTrailing \? 1 : 0\)/);
});

test('the top of a TopTrailing accessory stays inside the item, as iOS', () => {
  assert.equal(L.cylAnimatedItemCornerShift(false, 44, { top: 4, bottom: 4 }, 24, 4, 19, 18), 0);
  assert.equal(L.cylAnimatedItemCornerShift(false, 24, { top: 0, bottom: 0 }, 24, 4, 19, 18), 9);
  assert.equal(L.cylAnimatedItemCornerShift(true, 90, { top: 4, bottom: 4 }, 28, 4, 19, 18), 0);
  assert.equal(L.cylAnimatedItemCornerShift(true, 52, { top: 0, bottom: 0 }, 28, 4, 20, 18), 9);
  assert.equal(L.cylAnimatedItemCornerShift(false, 44, { top: 4, bottom: 4 }, 0, 0, 19, 18), 0, 'without an icon the corner is half way down');
  assert.equal(L.cylAnimatedItemCornerShift(false, 0, { top: 4, bottom: 4 }, 24, 4, 19, 18), 0, 'no height yet');
  assert.match(view, /cylAnimatedItemCornerShift\(this\.axis === CYLAnimatedItemAxis\.Vertical, this\.cylItemHeight, padding,\s*icon \? this\.iconSize : 0, icon && titled \? this\.spacing : 0, titled \? this\.cylTitleHeight : 0, height\)/);
});

test('the item and title heights are always stored: a later TopTrailing placement gets no new size report', () => {
  assert.match(view, /\.onSizeChange\(\(_: SizeOptions, value: SizeOptions\) => \{\s*this\.cylTitleHeight = value\.height as number;\s*\}\)/);
  assert.match(view, /\.onSizeChange\(\(_: SizeOptions, value: SizeOptions\) => \{\s*this\.cylItemHeight = value\.height as number;\s*\}\)/);
});

test('only an inline accessory makes a bare icon larger than the icon', () => {
  assert.match(view, /return this\.isBare && this\.cylTitleText\(\)\.length === 0 && !this\.cylHasInlineAccessory\(\);/);
});

test('a labelled accessory has its own screen reader focus', () => {
  assert.match(view, /return this\.cylHasAccessory\(\) && this\.cylAccessoryLabel\(\)\.length > 0 && !this\.isBare && !this\.cylInternalDivider;/);
  assert.match(view, /\.opacity\(this\.cylAnimationShows\(\) \? 0 : this\.cylPressedContentOpacity\(\)\)\s*\.accessibilityLevel\('no-hide-descendants'\)/, 'the tinted picture is hidden with its children and dims when a countdown is pressed');
  assert.match(view, /this\.cylAnimationAlpha\(\) : 0\)\s*\.accessibilityLevel\('no-hide-descendants'\)/, 'the animation is hidden with its children');
  assert.match(view, /private cylAccessoryIsFocusable\(\): boolean \{\s*return this\.cylHasAccessory\(\) && this\.cylAccessoryLabel\(\)\.length > 0 && !this\.isBare && !this\.cylInternalDivider;/);
  assert.match(view, /\.accessibilityGroup\(!this\.cylAccessoryIsFocusable\(\)\)/);
  assert.match(view, /\.accessibilityLevel\(this\.isBare \|\| this\.cylInternalDivider \? 'no-hide-descendants' : \(this\.cylAccessoryIsFocusable\(\) \? 'yes' : 'auto'\)\)/);
  assert.match(part('  cylAccessory() {', '  cylTitle() {'), /\.accessibilityLevel\(this\.cylAccessoryLabel\(\)\.length > 0 \? 'yes' : 'no-hide-descendants'\)/);
});

test('a title with a badge stays under a TopTrailing accessory', () => {
  assert.doesNotMatch(part('  cylTitle() {', 'private cylBadgeIsOnTitle()'), /\.zIndex\(/);
});

test('a TopTrailing accessory larger than its item keeps its centre on the corner', () => {
  assert.match(part('  cylCornerIcon() {', 'private cylCornerPosition()'), /\.constraintSize\(this\.cylIsEmpty\(this\.accessoryImage\) \? \{ minWidth: 44, minHeight: 44 \} :\s*\{ minWidth: cylAnimatedItemAccessorySide\(this\.accessoryWidth\), minHeight: cylAnimatedItemAccessorySide\(this\.accessoryHeight\) \}\)\s*\.position\(this\.cylCornerPosition\(\)\)/);
});

test('a badge wider than the icon adds no size', () => {
  assert.match(part('  cylIcon() {', '  cylCornerIcon() {'), /Stack\(\) \{\s*CYLBadgeView\([^\n]*\)\s*\}\s*\.alignContent\(Alignment\.TopEnd\)\s*\.width\(this\.iconSize\)\s*\.height\(this\.iconSize\)\s*\.hitTestBehavior\(HitTestMode\.None\)/);
});

test('a title without an icon lies under its TopTrailing accessory and the badge lies over both, as iOS', () => {
  assert.match(part('  cylGroup() {', '  cylContent() {'), /if \(this\.cylTitleHoldsCorner\(\)\) \{\s*this\.cylCornerTitle\(\)\s*\} else \{/);
  // [EN] zIndex orders only the children of one container. [CN] zIndex 只对同一容器内的子组件排序。
  assert.match(view, /return !this\.cylShowsIconAtRest\(\) && this\.cylHasAccessory\(\) &&\s*this\.accessoryPlacement === CYLAnimatedItemAccessoryPlacement\.TopTrailing;/);
  const box = part('  cylCornerTitle() {', '  cylCornerTitleParts() {');
  assert.match(box, /Column\(\) \{\s*this\.cylCornerTitleParts\(\)\s*\}\s*\.alignItems\(this\.cylPlacement\(\)\.crossAtStart \? HorizontalAlign\.Start : HorizontalAlign\.Center\)/);
  assert.match(box, /Row\(\) \{\s*this\.cylCornerTitleParts\(\)\s*\}/);
  const parts = part('  cylCornerTitleParts() {', '  cylAccessory() {');
  assert.match(parts, /this\.cylCornerIcon\(\)[\s\S]*if \(this\.cylTitleText\(\)\.length > 0\) \{[\s\S]*?Stack\(\) \{\s*this\.cylTitleLabel\(\)\s*\}[\s\S]*?\.margin\(this\.cylBadgeIsOnTitle\(\) \? this\.cylBadgeReserve\(\) : 0\)\s*\.flexShrink\(1\)\s*\}[\s\S]*if \(this\.cylBadgeIsOnTitle\(\)\)[\s\S]*CYLBadgeView/, 'no empty Text, which would keep a countdown width');
  assert.match(parts, /\.position\(\{ end: LengthMetrics\.vp\(this\.cylBadgeReserve\(\)\),\s*top: LengthMetrics\.vp\(this\.cylBadgeReserve\(\) \+ \(this\.axis === CYLAnimatedItemAxis\.Vertical \? 1 : 0\)\) \}\)\s*\.zIndex\(2\)\s*\.hitTestBehavior\(HitTestMode\.None\)\s*\.visibility\(this\.iconHidden \? Visibility\.Hidden : Visibility\.Visible\)/);
});

test('a countdown button takes the same way and its accessory is built once', () => {
  // [EN] The gate reads nothing that start, a second or the end changes: an empty idle or finished title and `countdownImage` included.
  // [CN] 该判断不读取开始、走秒或结束会改变的任何值：包括空的待机或结束标题与 `countdownImage`。
  const gate = part('private cylTitleHoldsCorner()', '\n  }\n');
  assert.doesNotMatch(gate, /cylIsCountdown|cylIsRunning|cylTitleText|cylShowsIcon\(\)|countdown[A-Z]|cylBadge/);
  assert.match(part('private cylShowsIconAtRest()', 'cylNests()'), /return !this\.cylIsEmpty\(this\.cylRestingImage\(\)\) \|\| this\.cylMakesAnimation\(\) \|\|\s*\(this\.animationUrl\.length > 0 && !this\.cylIsEmpty\(this\.placeholderImage\)\);/);
  const resting = part('private cylRestingImage()', 'cylIsEmpty(image: ResourceStr)');
  assert.match(resting, /this\.isItemSelected && \(!this\.disabledWinsImage \|\| this\.isItemEnabled\) && !this\.cylIsEmpty\(this\.selectedImage\)[\s\S]*return this\.selectedImage;[\s\S]*return this\.image;/);
  assert.doesNotMatch(resting, /cylIsRunning|countdownImage/);
  assert.match(part('  cylStaticImage(): ResourceStr {', 'private cylRestingImage()'), /this\.cylIsRunning\(\) && !this\.cylIsEmpty\(this\.countdownImage\)[\s\S]*return this\.countdownImage;\s*\}\s*return this\.cylRestingImage\(\);/);
});

// [EN] The `if` conditions around each `this.<call>(` in one builder, outermost first; an `else` keeps the condition of its `if`.
// [CN] 一个 builder 中包住每个 `this.<call>(` 的 `if` 条件，从最外层起；`else` 保留其 `if` 的条件。
function guards(builder, call) {
  const body = part(`\n  ${builder}() {\n`, '\n  }\n').replace(/\/\/.*$/gm, '');
  const tokens = /\bif \(|\belse\b|\{|\}|this\.(\w+)\(/g;
  const open = [];
  const found = [];
  let closed = [];
  let pending = [];
  for (let token = tokens.exec(body); token !== null; token = tokens.exec(body)) {
    if (token[0] === 'else') {
      pending = [...closed];
    } else if (token[0] === 'if (') {
      let end = tokens.lastIndex;
      for (let depth = 1; depth > 0; end++) {
        depth += body[end] === '(' ? 1 : (body[end] === ')' ? -1 : 0);
      }
      pending = [...pending, body.slice(tokens.lastIndex, end - 1)];
      tokens.lastIndex = end;
    } else if (token[0] === '{') {
      open.push(pending);
      pending = [];
    } else if (token[0] === '}') {
      closed = open.pop() ?? [];
    } else if (token[1] === call) {
      found.push(open.flat());
    }
  }
  return found;
}

test('no `if` on the way to the corner accessory reads what a badge or a countdown changes', () => {
  // [EN] None of these changes with a badge, a countdown start, a second or the end. [CN] 角标、倒计时开始、走秒或结束都不会改变这些值。
  const fixed = ['cylInternalDivider', 'cylNests', 'cylTitleHoldsCorner', 'axis', 'cylHasAccessory', 'accessoryPlacement'];
  const check = (builder, call, count, allowed) => {
    const found = guards(builder, call);
    assert.equal(found.length, count, `${call} in ${builder}`);
    for (const condition of found.flat()) {
      for (const [, name] of condition.matchAll(/this\.(\w+)/g)) {
        assert.ok(allowed.includes(name), `${call} in ${builder} depends on ${name}: ${condition}`);
      }
    }
  };
  check('build', 'cylContent', 1, fixed);
  check('cylContent', 'cylGroup', 2, fixed);
  check('cylGroup', 'cylCornerTitle', 1, fixed);
  check('cylCornerTitle', 'cylCornerTitleParts', 2, fixed);
  check('cylCornerTitleParts', 'cylCornerIcon', 1, fixed);
  check('cylCornerIcon', 'cylAccessory', 1, fixed);
  // [EN] The accessory's own builder does not branch on them either. [CN] 附件自己的 builder 也不按这些值分支。
  const own = [...part('\n  cylAccessory() {\n', '\n  }\n').matchAll(/\bif \((.*)\) \{$/gm)];
  assert.equal(own.length, 3);
  for (const [, condition] of own) {
    for (const [, name] of condition.matchAll(/this\.(\w+)/g)) {
      assert.ok(['cylIsEmpty', 'accessoryImage', 'accessoryText', 'isItemEnabled', 'onAccessoryTap'].includes(name), `cylAccessory depends on ${name}`);
    }
  }
  // [EN] An item with its own icon gets there from `cylGroup`; its icon stays while a countdown shows another picture.
  // [CN] 带自身图标的条目从 `cylGroup` 到达该处；倒计时显示另一张图片时它的图标仍保留。
  check('cylGroup', 'cylCornerIcon', 1, [...fixed, 'cylShowsIcon']);
});
