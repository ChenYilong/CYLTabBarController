// [EN] Source rules of the symmetric bar in the ArkTS files, which Node cannot run: who builds the slots, what "More" may call, and
//      which fields feed the layout. Comments are removed first.
// [CN] 对称 TabBar 在 ArkTS 文件中的源码规则（Node 无法运行这些文件）：槽位由谁生成、「更多」可调用什么、哪些字段参与布局。先去掉注释。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const read = (name) => cylSourceCode(readFileSync(new URL(`../src/main/ets/${name}`, import.meta.url), 'utf8')).replace(/\r/g, '');
const controller = read('CYLTabBarController.ets');
// [EN] The text of a member of the controller, up to the closing brace at its indentation. [CN] 控制器某个成员的文本。
const member = (head) => {
  const from = controller.indexOf(`\n  ${head}`);
  assert.ok(from >= 0, head);
  return controller.slice(from, controller.indexOf('\n  }\n', from));
};

test('the slots come from the layout rules, with the switch and the requested index', () => {
  assert.match(member('cylSlots()'), /this\.cylBar\(\)\.slots\.map/);
  const bar = member('private cylBar()');
  assert.match(bar, /cylBarSlots\(/);
  assert.match(bar, /this\.plusButton !== undefined/);
  assert.match(bar, /this\.cylKeepsItemsSymmetric\(\), this\.plusButton\?\.index/);
  assert.match(member('private cylKeepsItemsSymmetric()'), /keepsItemsSymmetric !== false/);
});

test('widths are mirrored before the solver, only under the switch', () => {
  const widths = member('private cylSlotWidths()');
  const mirror = widths.indexOf('cylMirroredInputs(titles, slots)');
  assert.ok(widths.indexOf('this.cylKeepsItemsSymmetric()') >= 0 && mirror >= 0);
  assert.ok(widths.indexOf('cylMirroredInputs(icons, slots)') >= 0);
  assert.ok(mirror < widths.indexOf('cylTabSlotWidths('));
});

test('More selects nothing', () => {
  const tapped = member('private cylMoreTapped()');
  assert.doesNotMatch(tapped, /cylTap|cylSelect|selectedIndex|didSelect/);
  assert.doesNotMatch(read('CYLMoreItem.ets'), /selectedIndex|cylTap\(|cylSelect\(/);
});

test('the lens and the minimized ball follow the slot that looks selected', () => {
  assert.match(member('private cylGlassSelectedSlot()'), /this\.cylShownSelected\(\)/);
  assert.match(member('private cylGlassSlotTranslate('), /slotTabIndex !== this\.cylShownSelected\(\)/);
  assert.match(member('private cylGlassSlotVisible('), /slotTabIndex === this\.cylShownSelected\(\)/);
});

test('the field and its configuration key', () => {
  assert.match(read('CYLPlusButton.ets'), /keepsItemsSymmetric\?: boolean;/);
  assert.match(read('CYLTabBarConfiguration.ets'),
    /keepsItemsSymmetric: button\['CYLPlusButtonKeepsItemsSymmetric'\] !== undefined\s+\? CYLTabBarConfiguration\.boolValue/);
});

test('one-sided insets are mirrored wherever they are used, while the PlusButton is centered', () => {
  assert.doesNotMatch(controller, /this\.itemEdgeInsets\.(left|right)/);
  assert.match(member('private cylEdgeInsets()'), /Math\.max\(insets\.left, insets\.right\)[\s\S]*cylKeepsItemsSymmetric\(\) && cylPlusCentered\(this\.cylBar\(\)\.slots\) \? \{ top: insets\.top, left: larger, bottom: insets\.bottom, right: larger/);
  for (const head of ['private cylGlassSlotAt(', 'private cylRowWidth()']) {
    assert.match(member(head), /this\.cylEdgeInsets\(\)/, head);
  }
  assert.match(controller, /\.padding\(\{ left: this\.cylEdgeInsets\(\)\.left, right: this\.cylEdgeInsets\(\)\.right \}\)/);
});

test('the press animation flags follow the order shown', () => {
  const play = member('private cylPlayTabButtonAnimation(');
  assert.match(play, /cyl_toRight = order\.indexOf\(index\) > order\.indexOf\(previous\)/);
  assert.match(play, /order\.indexOf\(previous\) < order\.indexOf\(index\)/);
});

test('More: no property of the name of an attribute, the title offset, the dot where a badge is', () => {
  const more = read('CYLMoreItem.ets');
  assert.doesNotMatch(more, /@Prop position:/);
  assert.match(more, /\.offset\(\{ x: this\.titleOffsetX, y: this\.titleOffsetY \}\)/);
  assert.match(more, /markAnchor\(\{ x: '50%', y: '50%' \}\)\s+\.position\(\{ x: this\.iconSize \+ 2 \+ CYLBadgeAppearance\.globalAppearance\.centerOffset\.horizontal,\s+y: CYLBadgeAppearance\.globalAppearance\.centerOffset\.vertical \}\)/);
  assert.match(controller, /titleOffsetY: this\.titlePositionAdjustment\.vertical,/);
});

test('the page swipe step and the slide of the new page both follow the layout direction', () => {
  // [EN] A sign written inline would pass the node tests of cylSwipeStep and still fail in right to left on the device. [CN] 直接写入的符号会通过 cylSwipeStep 的 node 测试，却在右到左设备上出错。
  assert.match(controller, /cylSwipeStep\(event\.offsetX, i18n\.isRTL\(i18n\.System\.getAppPreferredLanguage\(\)\)\)/);
  assert.doesNotMatch(controller, /offsetX < 0 \? 1 : -1/);
  assert.match(member('private cylDoSelect('), /const rightToLeft = i18n\.isRTL\(i18n\.System\.getAppPreferredLanguage\(\)\);\s+this\.slideOffset = \(order\.indexOf\(index\) > order\.indexOf\(this\.selectedIndex\)\) !== rightToLeft \? 100 : -100;/);
});
