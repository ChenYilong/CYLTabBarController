// [EN] Source rules of the More sheet in the ArkTS files, which Node cannot run (the order model and the store have their own
//      tests): public names, when the order is read and applied, and what a chosen row does. Comments are removed first.
// [CN] 「更多」面板在 ArkTS 文件中的源码规则（顺序模型与存储另有测试）：公开名称、顺序的读取与应用时机、选中行的处理。先去掉注释。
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

test('the public names and defaults', () => {
  assert.match(controller, /moreSheetReorderingEnabled: boolean = true;/);
  assert.match(controller, /tabOrderStorageKey: string = CYL_DEFAULT_TAB_ORDER_STORAGE_KEY;/);
  assert.match(controller, /didReorderTabs\?: \(identifiers: string\[\]\) => void;/);
  assert.match(controller, /export function cyl_resetTabOrder\(storageKey\?: string\): void/);
  assert.match(cylSourceCode(readFileSync(new URL('../Index.ets', import.meta.url), 'utf8')), /cyl_resetTabOrder,/);
});

test('the saved order is read before the first layout, never while drawing', () => {
  assert.match(member('aboutToAppear()'), /this\.cylLoadOrder\(\);/);
  for (const head of ['cylSlots()', 'private cylBar()', 'private cylOrderNow()']) {
    assert.doesNotMatch(member(head), /savedOrder|cylLoadOrder/, head);
  }
  assert.match(member('private cylOrderNow()'), /!this\.cylFolds\(\)/);
});

test('only identifiers the app gave make the tabs reorderable', () => {
  assert.match(member('private cylReorderable()'), /this\.moreSheetReorderingEnabled && cylMoreSheetEligible/);
  assert.match(member('private cylReorderable()'), /cylIdentifierFilled \? undefined : item\.identifier/);
  assert.match(read('CYLTabBarConfiguration.ets'), /cylIdentifierFilled: typeof item\['CYLTabBarItemIdentifier'\] !== 'string'/);
});

test('one finishing step: the order first, then the chosen row, without didSelectControl', () => {
  const finish = member('private cylFinishSheet()');
  assert.ok(finish.indexOf('this.cylShowOrder(order)') < finish.indexOf('this.cylSelectRow(chosenIndex, chosen)'));
  assert.doesNotMatch(finish, /didSelectControl|cylTap/);
  assert.match(controller, /onDisappear: \(\) => this\.cylFinishSheet\(\)/);
  assert.doesNotMatch(member('private cylSheetMoved('), /cylShowOrder|cylShownTabs/);
});

test('More opens the sheet only after the card and ball guards, and only when tabs are folded', () => {
  const tapped = member('private cylMoreTapped()');
  assert.match(tapped, /this\.cylSetGlassCollapsed\(false\);\n\s+return;\n\s+\}\n\s+this\.cylOpenSheet\(\);/);
  assert.match(member('private cylOpenSheet()'), /!this\.cylFolds\(\)/);
});

test('a swipe and the slide direction follow the order shown', () => {
  assert.match(member('cylSelectNeighbor('), /this\.cylOrderNow\(\)/);
  assert.match(member('private cylDoSelect('), /order\.indexOf\(index\) > order\.indexOf\(this\.selectedIndex\)/);
});

test('tabs added later get a badge before anything draws them', () => {
  assert.match(member('cylOnTabsChanged()'), /this\.cylAddMissingBadges\(\)/);
  assert.match(member('aboutToAppear()'), /this\.cylAddMissingBadges\(\)/);
});

test('no second sheet before the first has finished', () => {
  const open = member('private cylOpenSheet()');
  assert.match(open, /if \(this\.cylSheetBusy \|\|/);
  assert.match(open, /this\.cylSheetBusy = true;/);
  assert.match(member('private cylFinishSheet()'), /this\.cylSheetBusy = false;/);
});

test('rows keep their key across the divider, and a refused move is drawn back', () => {
  const sheet = read('CYLMoreSheet.ets');
  assert.match(sheet, /row\.kind === 'split' \? 'split' : `row-\$\{row\.key\}`/);
  assert.match(sheet, /this\.order = this\.order\.slice\(\);/);
});

test('with no key the tabs set again show the app order', () => {
  assert.match(member('private cylLoadOrder()'), /tabOrderStorageKey\.length > 0[\s\S]*: app\);/);
});

test('a finger already on the bar does nothing under the sheet', () => {
  for (const head of ['cylTab(index: number) {', 'cylPlus() {']) {
    assert.match(member(head), /if \(this\.cylSheetShown\) \{\n\s+this\.cylSheetShown = false;\n\s+return;/, head);
  }
  assert.match(controller, /!this\.cylSheetShown && this\.swipeToSwitchTabEnabled/);
  assert.match(member('private cylGlassDragEnd()'), /!this\.cylSheetShown/);
  assert.match(member('private cylShowCard('), /\|\| this\.cylSheetShown/);
});

test('a plain list shows the folded tabs only, and restore is not the first focus', () => {
  const sheet = read('CYLMoreSheet.ets');
  assert.match(sheet, /this\.folded\.indexOf\(tab\.index\) >= 0/);
  assert.match(sheet, /general_confirm[\s\S]{0,200}\.defaultFocus\(true\)/);
  assert.equal(sheet.match(/defaultFocus/g).length, 1);
});

test('a new PlusButton closes the sheet but keeps its order, and equal objects change nothing', () => {
  const plus = member('cylOnPlusButtonChange()');
  assert.match(plus, /signature === this\.cylPlusSignature\) \{\n\s+return;/);
  assert.match(plus, /this\.cylHideSheet\(\);/);
  assert.doesNotMatch(plus, /cylDropSheet|cylSheetOrder/);
  assert.match(plus, /this\.cylGlassMoveLens\(\);/);
  assert.match(member('private cylSignatureOfPlusButton()'), /keepsItemsSymmetric !== false\}\|\$\{plus\.index/);
  const tabs = member('cylOnTabsChanged()');
  assert.ok(tabs.indexOf('signature === this.cylTabsSignature') < tabs.indexOf('this.cylDropSheet()'));
  assert.match(member('private cylSignatureOfTabs()'), /this\.cylIdentifier\(i\)/);
  assert.doesNotMatch(member('private cylSignatureOfTabs()'), /title|image/);
});

test('rows are chosen by the tab index, in the sheet and its plain list', () => {
  const sheet = read('CYLMoreSheet.ets');
  assert.match(sheet, /this\.onChoose\(tab\.index, tab\.identifier\)/);
  assert.match(sheet, /this\.selected === tab\.index/);
  assert.match(sheet, /`plain-\$\{tab\.index\} \$\{cylSheetRowState\(/);
  assert.match(member('private cylSheetTabs()'), /tab\.index = i;/);
});

test('a chosen row: the current tab only dismisses; else login, then shouldSelect', () => {
  const row = member('private cylSelectRow(');
  assert.match(row, /cylFindTab\(this\.cylAppIdentifiers\(\), chosenIndex, chosen\)/);
  assert.match(row, /index < 0 \|\| index === this\.selectedIndex \|\| this\.tabBarItemsAttributes\[index\]\.enabled === false\) \{\n\s+return;/);
  assert.match(row, /if \(!this\.loggedIn && [\s\S]*this\.presentLogin\?\.\(/);
  const asked = row.indexOf('this.shouldSelect(at, identifier)');
  assert.ok(asked >= 0 && asked < row.indexOf('this.cylDoSelect(at, identifier)'));
  // [EN] After a login the tab is looked up again. [CN] 登录之后重新查找 Tab。
  assert.match(row, /const select = \(\) => \{[\s\S]*const at = cylFindTab\(this\.cylAppIdentifiers\(\), index, identifier\);\n\s+if \(at >= 0 && /);
  assert.doesNotMatch(member('private cylDropSheet()'), /cylSheetChosen/);
});

test('a reset during the closing animation or from didReorderTabs is kept', () => {
  const reset = member('cyl_resetTabOrder(): void {');
  assert.match(reset, /const busy = this\.cylSheetBusy;/);
  assert.match(reset, /this\.cylSheetBusy && this\.cylSheetOrder\.length > 0/);
  assert.match(reset, /if \(busy\) \{\n\s+this\.cylSheetOrder = identifiers;\n\s+\} else \{\n\s+this\.cylShowOrder\(identifiers\);/);
  const moved = member('private cylSheetMoved(');
  assert.doesNotMatch(moved, /this\.cylSheetOrder = cylCommitTabOrder/);
  assert.ok(moved.indexOf('this.cylSheetOrder = identifiers.slice()') < moved.indexOf('this.cylReportOrder('));
});

test('only the bars a reset names react to it', () => {
  assert.match(member('cylOnResetTabOrder()'), /cylResetMeans\([\s\S]*this\.tabOrderStorageKey\)\) \{\n\s+this\.cyl_resetTabOrder\(\)/);
  assert.match(controller, /@Watch\('cylOnResetTabOrder'\)/);
  assert.match(controller, /cylResetTarget\(storageKey\)/);
});

test('an empty key keeps the order shown', () => {
  assert.match(controller, /@Watch\('cylOnOrderKeyChange'\) tabOrderStorageKey/);
  assert.match(member('cylOnOrderKeyChange()'), /tabOrderStorageKey\.length > 0\) \{\n\s+this\.cylOnOrderSettingsChange\(\)/);
});

test('the lens follows when reordering stops', () => {
  assert.match(member('private cylLoadOrder()'), /this\.cylShownTabs = \[\];\n\s+this\.cylGlassMoveLens\(\);/);
});

test('a plain list says why in the log', () => {
  assert.match(member('private cylOpenSheet()'), /!this\.cylReorderable\(\)\) \{\n\s+console\.debug\(/);
});

test('the sheet is a bottom sheet with its own background, and a tap outside only closes it', () => {
  assert.match(controller, /preferType: SheetType\.BOTTOM,/);
  assert.match(controller, /enableOutsideInteractive: false,/);
  assert.match(controller, /backgroundColor: this\.colorMode === 'dark' \? '#1C1C1E' : '#FFFFFF',/);
});

test('without a drag: move buttons while the touch guide is on', () => {
  const sheet = read('CYLMoreSheet.ets');
  assert.match(sheet, /accessibility\.isOpenTouchGuideSync\(\)/);
  assert.match(sheet, /accessibility\.on\('touchGuideStateChange'/);
  assert.match(sheet, /this\.touchGuide && cylMoreSheetMoveStep\(this\.order, this\.order\.indexOf\(identifier\), -1,/);
  assert.match(sheet, /this\.touchGuide && cylMoreSheetMoveStep\(this\.order, this\.order\.indexOf\(identifier\), 1,/);
  assert.match(sheet, /this\.onOrder\(next\);/);
});

test('the sheet texts: system colors, two lines for restore, a band for the divider', () => {
  const sheet = read('CYLMoreSheet.ets');
  assert.doesNotMatch(sheet, /fontColor\(this\.tint\)|this\.tint : /);
  assert.match(sheet, /labelStyle\(\{ maxLines: 2 \}\)/);
  assert.match(sheet, /\.backgroundColor\('rgba\(120,120,128,0\.16\)'\)/);
});

test('a row without a title has a spoken name, and no made-up title', () => {
  assert.match(member('private cylRowTitle('), /cylIdentifierFilled \? '' :/);
  assert.match(member('private cylOpenMoreCard('), /this\.cylRowTitle\(index\)/);
  assert.match(member('private cylSheetTabs()'), /this\.cylRowTitle\(i\)/);
  assert.match(read('CYLMoreSheet.ets'), /tab\.title\.length > 0 \? tab\.title : tab\.spokenName/);
});

test('a row shows the first frame of a GIF, also of gifFilePath', () => {
  const image = member('private cylRowImage(');
  assert.match(image, /item\.gifFilePath \?\? item\.imageURL \?\? item\.image/);
  assert.match(image, /\?\.frames\[0\]/);
  assert.match(image, /: this\.cylGIFStills\.get\(this\.cylGIFFile\(item\.gifFilePath\)\)/);
  assert.match(member('private cylLoadGIFImages()'), /cylRowStillPaths\([\s\S]*this\.cylFolds\(\)\)\.forEach\([\s\S]*this\.cylLoadGIFStill\(path\)/);
  const still = member('private async cylLoadGIFStill(');
  assert.match(still, /source\.createPixelMap\(\)/);
  assert.doesNotMatch(still, /createPixelMapList/);
  // [EN] The source is released also when a corrupt file cannot be decoded. [CN] 损坏的文件无法解码时也释放 ImageSource。
  assert.match(still, /try \{\n\s+this\.cylGIFStills\.set\(path, await source\.createPixelMap\(\)\);\n\s+\} finally \{[\s\S]*?await source\.release\(\);/);
  assert.match(member('private async cylLoadGIFImage('), /frames = await source\.createPixelMapList\(\);[\s\S]*?\} finally \{\n[^\n]*\n\s+await source\.release\(\);/);
  assert.match(still, /this\.cylGIFFailed\.add\(path\)/);
  for (const head of ['cylOnTabsChanged()', 'cylOnPlusButtonChange()']) {
    assert.match(member(head), /this\.cylLoadGIFImages\(\);/, head);
  }
  const tabs = member('cylOnTabsChanged()');
  assert.ok(tabs.indexOf('this.cylLoadGIFImages()') < tabs.indexOf('signature === this.cylTabsSignature'));
  assert.match(member('private cylSheetTabs()'), /this\.cylRowImage\(i\)/);
});
