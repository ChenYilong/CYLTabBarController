// [EN] Source rules of the long-press card in the ArkTS files, which Node cannot run: what a tap on the bar may do while the card
//      is open, when the card closes, and when a row acts. Comments are removed first.
// [CN] 长按卡片在 ArkTS 文件中的源码规则（Node 无法运行这些文件）：卡片打开时点击 TabBar 的行为、关闭时机、行的执行时机。先去掉注释。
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

test('an open card: taps on a tab, the PlusButton and More only close it, before anything is selected', () => {
  for (const [head, action] of [['cylTab(index: number) {', 'this.cylTap(index);'],
    ['cylPlus() {', 'this.cylSelect(CYLPlusButtonPageIndex);']]) {
    const body = member(head);
    const guard = body.indexOf('if (this.cylCard !== undefined) {\n        this.cylCloseCard();\n        return;');
    assert.ok(guard >= 0 && guard < body.indexOf(action), head);
  }
  assert.match(member('private cylMoreTapped()'), /this\.cylCard !== undefined\) \{\n\s+this\.cylCloseCard\(\);\n\s+return;/);
  assert.match(member('cylCardCatcher() {'), /onClick\(\(\) => this\.cylCloseCard\(\)\)/);
});

test('the PlusButton click after a long press is swallowed only with a supplier', () => {
  const plus = member('cylPlus() {');
  assert.match(plus, /this\.cylPlusLongPressed = this\.cylFingerDown && this\.itemsForLongPress !== undefined;/);
  assert.ok(plus.indexOf('if (this.cylPlusLongPressed)') < plus.indexOf('this.cylTapFeedback'));
});

test('a swipe and a lens drag select nothing while a card is open', () => {
  assert.match(controller, /this\.cylCard === undefined && !this\.cylSheetShown && this\.swipeToSwitchTabEnabled/);
  assert.match(member('private cylGlassDragEnd()'), /this\.cylCard === undefined && !this\.cylSheetShown && slot !== undefined/);
});

test('the card closes on reload, hiding, resize, background and disappear', () => {
  assert.match(controller, /@Watch\('cylOnTabsChanged'\) tabBarItemsAttributes/);
  assert.match(controller, /@Watch\('cylOnPlusButtonChange'\) plusButton/);
  assert.match(member('cylOnTabBarHiddenChange()'), /this\.cylCloseCard\(\)/);
  assert.match(member('private cylSetScrollHidden('), /if \(hidden\) \{\n\s+this\.cylCloseCard\(\);\n\s+\}\n\s+this\.scrollHidden = hidden;/);
  assert.match(member('cylOnTabsChanged()'), /this\.cylCloseCard\(\)/);
  assert.match(member('cylOnPlusButtonChange()'), /this\.cylCloseCard\(\)/);
  assert.match(controller, /this\.cylPagesHeight !== Number\(area\.height\)\) \{\n\s+this\.cylCloseCard\(\)/);
  assert.match(controller, /onApplicationBackground: \(\) => this\.cylCloseCard\(\)/);
  assert.match(member('aboutToDisappear()'), /this\.cylStopObservingCardSurroundings\(\)/);
});

test('a row acts after the card is gone, and a folded tab is chosen by its index', () => {
  const choose = member('private cylChooseCardRow(');
  assert.match(choose, /this\.cylCloser\.setAction\(\(\) => action\(item\)\);/);
  assert.doesNotMatch(choose, /\n\s+action\(item\);/);
  assert.match(member('private cylOpenMoreCard('), /row\.action = \(\) => this\.cylSelectRow\(index, identifier\);/);
});

test('an empty answer shows no card; More does not ask the supplier', () => {
  assert.match(member('private cylOpenCard('), /this\.itemsForLongPress\(index, identifier\) \?\? \[\]/);
  assert.match(member('private cylShowCard('), /items\.length === 0/);
  assert.doesNotMatch(member('private cylOpenMoreCard('), /itemsForLongPress/);
  assert.doesNotMatch(member('private cylMoreLongPress('), /cylSelect|cylTap/);
});

test('the public model and its export', () => {
  assert.match(read('CYLTabCardItem.ets'), /export enum CYLTabCardItemKind \{\n\s+Normal = 0,\n\s+Create = 1,/);
  assert.match(cylSourceCode(readFileSync(new URL('../Index.ets', import.meta.url), 'utf8')), /CYLTabCardItem, CYLTabCardItemKind/);
});

test('the card is in a layer of its own that owns Back, and the overlay is one constant away', () => {
  assert.match(controller, /const CYL_CARD_IN_OWN_LAYER: boolean = true;/);
  assert.match(controller, /\.bindContentCover\(CYL_CARD_IN_OWN_LAYER && this\.cylCard !== undefined, this\.cylCardCover\(\)/);
  assert.match(controller, /modalTransition: ModalTransition\.NONE,\n\s+backgroundColor: Color\.Transparent,\n\s+onDisappear: \(\) => this\.cylCardLayerGone\(\),\n\s+onWillDismiss: \(_action: DismissContentCoverAction\) => this\.cylCloseCard\(\),/);
  assert.match(controller, /if \(!CYL_CARD_IN_OWN_LAYER\) \{\n\s+this\.cylCardLayer\(\)/);
  assert.match(controller, /!CYL_CARD_IN_OWN_LAYER && this\.cylCard !== undefined \? this\.cylCardCatcher/);
});

test('the card stays and catches touches for its 150 ms of closing, which fade it', () => {
  const close = member('cylCloseCard(): void {');
  assert.match(close, /this\.cylCard === undefined \|\| this\.cylCardClosing\) \{\n\s+return;/);
  assert.match(close, /this\.cylCloser\.close\([\s\S]*this\.cylCardClosing = true;/);
  const view = read('CYLTabCardView.ets');
  assert.match(view, /animateTo\(\{ duration: 150, curve: Curve\.EaseInOut \}[\s\S]*this\.gone = this\.closing;/);
  assert.match(view, /animateTo\(\{ duration: 200, curve: Curve\.EaseOut \}/);
  assert.doesNotMatch(view, /TransitionEffect/);
});

test('focus stays in the card', () => {
  // [EN] In its own layer the card is modal: making the pages unfocusable would drop their focus for good.
  // [CN] 卡片位于独立图层时为模态：将页面设为不可聚焦会使其焦点永久丢失。
  assert.equal(controller.match(/\.focusable\(CYL_CARD_IN_OWN_LAYER \|\| this\.cylCard === undefined\)/g).length, 2);
});

test('a screen reader can close the card, and its focus moves to the first row', () => {
  const view = read('CYLTabCardView.ets');
  assert.ok(view.indexOf("accessibilityText(CYLLocalizedString('关闭'))") < view.indexOf('ForEach(this.session.items'));
  assert.match(view, /new accessibility\.EventInfo\('requestFocusForAccessibility'/);
  assert.match(view, /event\.customId = id;/);
  assert.match(view, /this\.cylFocusForReader\(`cyl\.tabCard\.row\.\$\{item\.identifier\}`\)/);
});

test('the anchor of the PlusButton includes its raised part, and the room the safe insets', () => {
  const show = member('private cylShowCard(');
  assert.match(show, /const raised = pressed === CYLPlusButtonPageIndex \? this\.cylPlusRise\(minimized\) : 0;/);
  assert.match(member('private cylVeilHoles('), /overhang: shownPlus \? this\.cylPlusRise\(minimized\) : 0,/);
  assert.match(member('private cylPlusRise('), /cylBallOverhang\(cyl_plusButtonOverhang\([\s\S]*?\), minimized,\s+this\.cylPlusAlignsTitle\(\), CYLLiquidGlassTokens\.ROW_HEIGHT_COLLAPSED, this\.plusButton\?\.imageSize \?\? 54,\s+this\.plusButton\?\.centerYOffset \?\? 0, CYLLiquidGlassTokens\.COLLAPSED_ICON_DY\)/);
  // [EN] No card while the bar is hidden. [CN] TabBar 隐藏时不打开卡片。
  assert.match(show, /this\.cylKeyboardShown \|\| this\.scrollHidden \|\| this\.tabBarHidden\) \{\n\s+return;/);
  // [EN] A tab tapped before a login is looked up again, the PlusButton's -1 excepted. [CN] 登录前点按的 Tab 重新查找，PlusButton 的 -1 除外。
  assert.match(member('cylSelect(index: number): void {'), /this\.cylTakeParentUpdate\(\);[\s\S]*const at = index >= 0 \? cylFindTab\(this\.cylAppIdentifiers\(\), index, identifier\) : index;\n\s+if \(index < 0 \|\| at >= 0\) \{\n\s+this\.cylDoSelect\(at, identifier\);/);
  assert.match(member('private cylTakeParentUpdate('), /animateTo\(\{ duration: 0 \}/);
  assert.match(member('private cylSelectRow('), /this\.loginStateDidChange\?\.\(true\);\n\s+this\.cylTakeParentUpdate\(\);\n\s+select\(\);/);
  assert.match(show, /y: \(minimized \? row\.y : control\.y\) - raised,/);
  assert.match(show, /AvoidAreaType\.TYPE_SYSTEM\)[\s\S]*AvoidAreaType\.TYPE_CUTOUT\)/);
  assert.match(controller, /holes: this\.cylVeilHoles\(\),/);
});

test('the card and its veil use only this controller\'s own areas', () => {
  // [EN] The ids are shared by every controller of the window. [CN] id 由窗口内所有控制器共用。
  assert.doesNotMatch(controller, /getRectangleById|getInspectorByKey|getFrameNodeById\('cyl-(tab-bar|plus)/);
  assert.match(member('private cylShowCard('), /const row = this\.cylRowArea;/);
});

test('the veil\'s hole follows the live bar while the card is open', () => {
  const holes = member('private cylVeilHoles(');
  assert.match(holes, /container: cylBarMoved\(this\.cylBarArea, shift\),/);
  assert.match(holes, /row: cylBarMoved\(this\.cylRowArea, shift\),/);
  assert.match(holes, /plus: this\.cylPlusArea,/);
  assert.match(holes, /cylCardShift\(card\.shift, card\.minimized, minimized, card\.rowY, this\.cylRowArea\.y\)/);
});

test('the pressed control looks as before once the card takes over', () => {
  assert.ok(member('private cylShowCard(').indexOf('this.cylEndPress(pressed)') >= 0);
  const end = member('private cylEndPress(');
  for (const want of [/this\.plusPressed = false;/, /cyl_playDehighlightAnimationWithTabButton/, /this\.glassTouchActive = false;/,
    /this\.glassDragging = false;/, /this\.cylGlassLift\(false\);/]) {
    assert.match(end, want);
  }
});

test('after a long press the lift of a drag selects nothing while a supplier is set', () => {
  assert.match(member('private cylGlassDragEnd()'), /heldForRows = this\.itemsForLongPress !== undefined && this\.cylTouchLongPressed;\n\s+if \(!heldForRows &&/);
  assert.match(controller, /this\.cylTouchLongPressed = false;\n\s+this\.glassTouchActive = true;/);
  for (const head of ['cylTab(index: number) {', 'cylPlus() {', 'private cylMoreLongPress(']) {
    assert.match(member(head), /this\.cylTouchLongPressed = this\.cylFingerDown;/, head);
  }
});

test('no long press reaches the bar while a card is up, and no mark is left behind', () => {
  for (const head of ['cylTab(index: number) {', 'cylPlus() {', 'private cylMoreLongPress(']) {
    assert.match(member(head), /if \(this\.cylCard !== undefined\) \{\n\s+return;\n\s+\}\n\s+this\.cyl/, head);
  }
  for (const [head, mark] of [['cylTab(index: number) {', 'cylLongPressedIndex = -2'], ['cylPlus() {', 'cylPlusLongPressed = false'],
    ['cylMore() {', 'cylMoreLongPressed = false']]) {
    assert.match(member(head), new RegExp(`setTimeout\\(\\(\\) => \\{\\s+this\\.${mark};\\s+\\}, 0\\)`), head);
  }
});
