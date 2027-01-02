// [EN] Source rules for what only ArkUI can run: the shape of the card's and the sheet's layers, and when they are left alone.
// [CN] 只能由 ArkUI 运行部分的源码规则：卡片与面板图层的结构，以及何时不处理。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const read = (name) => cylSourceCode(readFileSync(new URL(`../src/main/ets/${name}`, import.meta.url), 'utf8')).replace(/\r/g, '');
const controller = read('CYLTabBarController.ets');
const member = (head) => {
  const from = controller.indexOf(`\n  ${head}`);
  assert.ok(from >= 0, head);
  return controller.slice(from, controller.indexOf('\n  }\n', from));
};

test('the cover has a container as its root', () => {
  assert.match(controller, /@Builder\n\s+cylCardCover\(\) \{\n\s+Stack\(\) \{\n\s+this\.cylCardLayer\(\)\n\s+\}/);
});

test('the sheet has a container as its root', () => {
  assert.match(controller, /cylMoreSheetContent\(\) \{\n\s+Column\(\) \{\n\s+CYLMoreSheet\(\{/);
});

test('a layer the router removed leaves no card behind', () => {
  assert.match(member('private cylCardLayerGone()'), /if \(!this\.cylCardClosing\) \{\n\s+this\.cylCard = undefined;/);
});

test('the controller leaves nothing running or observed', () => {
  assert.match(member('aboutToDisappear()'), /this\.cylCloser\.dispose\(\);/);
  assert.match(controller, /getUIObserver\(\)\.on\('navDestinationSwitch', navSwitch\)/);
  assert.match(member('private cylStopObservingCardSurroundings()'), /getUIObserver\(\)\.off\('navDestinationSwitch', navSwitch\)/);
});

test('the card is measured in the controller\'s own window, and the catcher covers the insets', () => {
  // [EN] The keyboard's lookup of the own window serves both. [CN] 与键盘处理共用同一个查找本控制器窗口的方法。
  assert.equal(controller.match(/private (async )?cylFindOwnWindow\(/g).length, 1);
  assert.match(member('private cylAvoidInsets('), /this\.cylKeyboardWindow\?\.getWindowAvoidArea\(type\)/);
  assert.doesNotMatch(controller, /this\.cylWindow\b/);
  assert.match(read('CYLTabCardView.ets'), /\.accessibilityLevel\('no'\)\s+\.expandSafeArea\([^\n]+\)\s+\.onClick\(\(\) => this\.onClose\(\)\)/);
});

test('a closing sheet takes no move, and one never built still finishes', () => {
  assert.match(member('private cylSheetMoved('), /store === undefined \|\| !this\.cylSheetShown\) \{\n\s+return;/);
  assert.match(member('private cylHideSheet()'), /this\.cylSheetShown = false;\n\s+if \(this\.cylSheetBusy && !this\.cylSheetAppeared\) \{\n\s+this\.cylFinishSheet\(\);/);
  assert.match(controller, /onWillAppear: \(\) => \{\n\s+this\.cylSheetAppeared = true;/);
  assert.match(member('private cylFinishSheet()'), /if \(!this\.cylSheetBusy\) \{\n\s+return;/);
  assert.match(member('private cylDropSheet()'), /this\.cylHideSheet\(\);/);
});

test('a later tab choice drops the row the sheet still holds', () => {
  assert.match(member('cylSelect(index: number)'), /this\.cylSheetChosenIndex = -1;/);
});

test('the key is declared before the tabs, so that both set together load by the new key', () => {
  assert.ok(controller.indexOf('tabOrderStorageKey: string') < controller.indexOf('tabBarItemsAttributes: CYLTabBarItemAttributes[]'));
});

test('other titles close a card only for tabs without identifiers', () => {
  assert.match(member('private cylTitlesWithoutIdentifier()'), /cylIdentifierFilled \|\| item\.identifier === undefined \? cyl_textOf\(item\.title\) : ''/);
  assert.match(member('cylOnTabsChanged()'), /titles !== this\.cylUnnamedTitles\) \{\n[^}]*this\.cylCard\?\.onMore \?\? false\) \{\n\s+this\.cylCloseCard\(\);/);
});

test('the open sheet reads its tabs again when a row changes, badges too', () => {
  assert.match(controller, /revision: this\.cylSheetRevision\(\),/);
  const sheet = read('CYLMoreSheet.ets');
  assert.match(sheet, /@Prop @Watch\('cylReload'\) revision: string/);
  assert.match(sheet, /@ObjectLink @Watch\('cylChanged'\) badge: CYLBadge;/);
});

test('a long press without a finger leaves no click to ignore', () => {
  assert.match(controller, /this\.cylLongPressedIndex = this\.cylFingerDown \? index : -2;/);
  assert.match(member('private cylMoreLongPress('), /this\.cylMoreLongPressed = this\.cylFingerDown;/);
});

test('both languages of the PlusButton index say when it counts', () => {
  const plus = readFileSync(new URL('../src/main/ets/CYLPlusButton.ets', import.meta.url), 'utf8');
  assert.match(plus, /仅在 keepsItemsSymmetric 为 false 时使用/);
});

test('a keyboard that comes up closes the card and the sheet, and none opens under it', () => {
  assert.match(controller, /if \(shown && !this\.cylKeyboardShown\) \{\n\s+this\.cylCloseCard\(\);\n\s+this\.cylHideSheet\(\);\n\s+\}\n\s+this\.cylKeyboardShown = shown;/);
  assert.match(member('private cylShowCard('), /this\.cylSheetShown \|\| this\.cylKeyboardShown \|\| this\.scrollHidden \|\| this\.tabBarHidden\) \{\n\s+return;/);
  assert.match(member('private cylOpenSheet()'), /this\.cylSheetBusy \|\| this\.cylKeyboardShown \|\| !this\.cylFolds\(\)/);
});

test('the card keeps its own copy of the rows it was opened with', () => {
  assert.match(member('private cylShowCard('), /session\.items = items\.slice\(\);/);
});

test('a drag of the lens does not select a disabled tab', () => {
  assert.match(member('private cylGlassDragEnd()'), /this\.tabBarItemsAttributes\[slot\.tabIndex\]\.enabled !== false\) \{\n\s+this\.cylTap\(slot\.tabIndex\);/);
});

// [EN] ArkTS refuses an untyped object literal, as the first build did. [CN] ArkTS 拒绝无类型的对象字面量（首次编译即因此失败）。
test('the event for the screen reader is built without an object literal', () => {
  assert.match(read('CYLTabCardView.ets'), /new accessibility\.EventInfo\('requestFocusForAccessibility', /);
});

test('the PlusButton takes its long press although an image is under the finger', () => {
  const plus = controller.slice(controller.indexOf('\n  cylPlus() {'), controller.indexOf('\n  cylCardCatcher() {'));
  assert.match(plus, /\.parallelGesture\(LongPressGesture\(/);
  assert.equal(plus.match(/\.draggable\(false\)/g).length, 2);
});
