// [EN] Unit tests of CYLAnimatedItemStackModel, the rules of the HarmonyOS CYLAnimatedItemStackView (the same cases as
//      iOS CYLTabBarControllerTests/CYLAnimatedItemStackViewTests.m). Run with Node 22.18+ (type stripping):
//      node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemStackModel（鸿蒙 CYLAnimatedItemStackView 的规则）的单元测试，用例与 iOS CYLAnimatedItemStackViewTests.m 相同。
//      用 Node 22.18+（类型擦除）运行：node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const {
  CYLAnimatedItemStackModel, CYLAnimatedItemStackItem, CYLAnimatedItemStackDefaultSpacing,
} = await import('../src/main/ets/CYLAnimatedItemStackModel.ts');

function recorder() {
  const performed = [];
  const handler = (stack, action) => performed.push(action);
  return { performed, handler };
}

test('items are arranged in order and the first is reserved', () => {
  const a = new CYLAnimatedItemStackItem('No results');
  const b = new CYLAnimatedItemStackItem('Try another word');
  const stack = new CYLAnimatedItemStackModel([a, b]);
  assert.deepEqual(stack.items, [a, b]);
  assert.equal(stack.firstItem, a);
  assert.equal(stack.spacingBeforeOf(a), 0, 'the first item has no space above it');
  assert.equal(stack.spacingBeforeOf(b), CYLAnimatedItemStackDefaultSpacing);
  assert.equal(stack.contentMargin, 16);
});

test('an empty stack has no first item', () => {
  const stack = new CYLAnimatedItemStackModel();
  assert.equal(stack.firstItem, undefined);
  assert.deepEqual(stack.items, []);
});

test('append ignores duplicates and sets the spacing', () => {
  const stack = new CYLAnimatedItemStackModel();
  const first = stack.appendItem('Title');
  const hint = stack.appendItem('Hint', '', '', undefined, 8);
  stack.append(first, 'retry', 40);
  assert.equal(stack.items.length, 2);
  assert.equal(stack.actionFor(first), undefined, 'a duplicate append changes nothing');
  assert.equal(stack.spacingBeforeOf(hint), 8);
  const negative = stack.appendItem('Below', '', '', undefined, -5);
  assert.equal(stack.spacingBeforeOf(negative), 0);
});

test('an item tap performs its action', () => {
  const { performed, handler } = recorder();
  const stack = new CYLAnimatedItemStackModel([], new Map([['retry', handler]]));
  stack.appendItem('Empty');
  const button = stack.appendItem('Retry', '', '', 'retry');
  assert.equal(stack.actionFor(button), 'retry');
  assert.equal(stack.itemFor('retry'), button);
  assert.equal(stack.itemFor('missing'), undefined);
  assert.equal(stack.tapItem(button), true);
  assert.deepEqual(performed, ['retry']);
});

test('an item without an action takes no taps', () => {
  const stack = new CYLAnimatedItemStackModel();
  stack.appendItem('Title');
  const hint = stack.appendItem('Hint');
  assert.equal(stack.takesTaps(hint), false);
  assert.equal(stack.tapItem(hint), false);
  stack.setAction('open', hint);
  assert.equal(stack.takesTaps(hint), true);
  stack.setAction('', hint);
  assert.equal(stack.takesTaps(hint), false, "'' removes the action");
});

test('handlers can be set and removed', () => {
  const { performed, handler } = recorder();
  const stack = new CYLAnimatedItemStackModel();
  assert.equal(stack.performAction('retry'), false, 'no handler');
  stack.setHandler(handler, 'retry');
  assert.equal(stack.performAction('retry'), true);
  stack.setHandler(undefined, 'retry');
  assert.equal(stack.performAction('retry'), false);
  assert.deepEqual(performed, ['retry']);
});

test('the background action, and the first item reads as its button', () => {
  const { performed, handler } = recorder();
  const stack = new CYLAnimatedItemStackModel([], new Map([['reload', handler], ['retry', handler]]));
  const first = stack.appendItem('Nothing here');
  const button = stack.appendItem('Retry', '', '', 'retry');
  assert.equal(stack.tapBackground(), false, 'no background action yet');
  assert.equal(stack.readsAsButton(first), false);
  stack.backgroundAction = 'reload';
  assert.equal(stack.tapBackground(), true);
  assert.equal(stack.actsOnBackground(first), true);
  assert.equal(stack.readsAsButton(first), true);
  assert.equal(stack.takesTaps(first), true);
  assert.equal(stack.tapItem(first), true, "the first item's tap is the background's");
  assert.equal(stack.actsOnBackground(button), false, 'an item with its own action keeps it');
  stack.tapItem(button);
  assert.deepEqual(performed, ['reload', 'reload', 'retry']);
  stack.backgroundAction = '';
  assert.equal(stack.backgroundAction, undefined, "'' turns it off");
  assert.equal(stack.readsAsButton(first), false);
});

test('roles survive a title change', () => {
  const stack = new CYLAnimatedItemStackModel();
  const button = stack.appendItem('Retry', '', '', 'retry');
  button.title = 'Try again';
  stack.update();
  assert.equal(stack.readsAsButton(button), true);
  assert.equal(stack.accessibilityTextOf(button), 'Try again');
  button.accessibilityText = 'Retry the search';
  assert.equal(stack.accessibilityTextOf(button), 'Retry the search');
});

test('a decorative item is hidden from the screen reader', () => {
  const stack = new CYLAnimatedItemStackModel();
  stack.appendItem('Title');
  const separator = stack.appendItem('', 'separator.png');
  assert.equal(stack.isAccessibilityHidden(separator), true);
  separator.accessibilityText = 'Section';
  assert.equal(stack.isAccessibilityHidden(separator), false, 'a label makes it readable');
  separator.accessibilityText = '';
  stack.setAction('more', separator);
  assert.equal(stack.isAccessibilityHidden(separator), false, 'an action makes it readable');
});

test('removing an item moves the reserved role', () => {
  const stack = new CYLAnimatedItemStackModel();
  const first = stack.appendItem('Title', '', '', 'open');
  const second = stack.appendItem('Hint');
  stack.backgroundAction = 'reload';
  assert.equal(stack.actsOnBackground(second), false);
  stack.remove(first);
  assert.equal(stack.firstItem, second);
  assert.equal(stack.actsOnBackground(second), true);
  assert.equal(stack.actionFor(first), undefined, 'a removed item has no action');
  assert.equal(stack.spacingBeforeOf(second), 0);
  stack.remove(first);
  assert.equal(stack.items.length, 1, 'removing twice is harmless');
});

test('a long title wraps to the view width', () => {
  const stack = new CYLAnimatedItemStackModel();
  const item = stack.appendItem('A long title that needs more than one line on a phone');
  assert.equal(item.titleLines, 0, 'no line limit by default');
  assert.equal(stack.maxItemWidth(360), 328);
  stack.contentMargin = 24;
  assert.equal(stack.maxItemWidth(360), 312);
  stack.contentMargin = -4;
  assert.equal(stack.contentMargin, 0, 'never negative');
  assert.equal(stack.maxItemWidth(0), 0);
});

test('every change tells the listeners', () => {
  const stack = new CYLAnimatedItemStackModel();
  let calls = 0;
  const listener = () => { calls += 1; };
  stack.addListener(listener);
  const item = stack.appendItem('A');
  stack.setAction('go', item);
  stack.backgroundAction = 'bg';
  stack.remove(item);
  assert.equal(calls, 4);
  stack.removeListener(listener);
  stack.appendItem('B');
  assert.equal(calls, 4);
});

test('a disabled item with an action lets the background act and reads as text', () => {
  const { performed, handler } = recorder();
  const stack = new CYLAnimatedItemStackModel([], new Map([['retry', handler], ['reload', handler]]));
  stack.appendItem('Nothing here');
  const button = stack.appendItem('Retry', '', '', 'retry');
  stack.backgroundAction = 'reload';
  assert.equal(stack.isItemInteractive(button), true, 'an action and enabled');
  button.enabled = false;
  stack.updateInteractionOfItemViews();
  assert.equal(stack.isItemInteractive(button), false);
  assert.equal(stack.takesTaps(button), false, 'a tap on it falls through to the background');
  assert.equal(stack.readsAsButton(button), false, 'reads as text');
  assert.equal(stack.actionFor(button), 'retry', 'it keeps its action');
  assert.equal(stack.tapItem(button), false, 'its action does not run');
  assert.equal(stack.tapBackground(), true);
  assert.deepEqual(performed, ['reload']);
  button.enabled = true;
  stack.updateInteractionOfItemViews();
  assert.equal(stack.tapItem(button), true);
  assert.deepEqual(performed, ['reload', 'retry']);
});

test('a disabled first item with an action stands for the background', () => {
  const { performed, handler } = recorder();
  const stack = new CYLAnimatedItemStackModel([], new Map([['open', handler], ['reload', handler]]));
  const first = stack.appendItem('Title', '', '', 'open');
  stack.backgroundAction = 'reload';
  first.enabled = false;
  assert.equal(stack.actsOnBackground(first), true);
  assert.equal(stack.readsAsButton(first), true, 'a button for the background action');
  stack.tapItem(first);
  assert.deepEqual(performed, ['reload']);
});

test('isItemInteractive can be overridden, and updateInteractionOfItemViews applies it again', () => {
  class Placeholder extends CYLAnimatedItemStackModel {
    tapInteractionEnabled = true;
    isItemInteractive(item) {
      return this.tapInteractionEnabled && super.isItemInteractive(item);
    }
  }
  const { performed, handler } = recorder();
  const stack = new Placeholder([], new Map([['retry', handler], ['reload', handler]]));
  stack.appendItem('Title');
  const button = stack.appendItem('Retry', '', '', 'retry');
  stack.backgroundAction = 'reload';
  let redraws = 0;
  stack.addListener(() => { redraws += 1; });
  stack.tapInteractionEnabled = false;
  stack.updateInteractionOfItemViews();
  assert.equal(redraws, 1, 'the view redraws');
  assert.equal(stack.takesTaps(button), false);
  assert.equal(stack.readsAsButton(button), false);
  stack.tapItem(button);
  stack.tapBackground();
  assert.deepEqual(performed, ['reload']);
});

test('axis is vertical by default, horizontal lays the items in a row', () => {
  const stack = new CYLAnimatedItemStackModel();
  let redraws = 0;
  stack.addListener(() => { redraws += 1; });
  assert.equal(stack.axis, 'vertical');
  assert.equal(stack.isHorizontal, false);
  stack.axis = 'horizontal';
  assert.equal(stack.isHorizontal, true);
  assert.equal(redraws, 1, 'a change redraws the view');
  stack.axis = 'diagonal';
  assert.equal(stack.axis, 'vertical', 'anything else is vertical');
});

test('spacing applies to the items without their own spacingBefore', () => {
  const stack = new CYLAnimatedItemStackModel();
  stack.appendItem('Edit');
  const remove = stack.appendItem('Remove');
  const close = stack.appendItem('Close', '', '', undefined, 4);
  assert.equal(stack.spacingBeforeOf(remove), CYLAnimatedItemStackDefaultSpacing);
  stack.spacing = 10;
  assert.equal(stack.spacingBeforeOf(remove), 10, 'as iOS stackView.spacing');
  assert.equal(stack.spacingBeforeOf(close), 4, 'an item\'s own spacingBefore wins');
  stack.spacing = -3;
  assert.equal(stack.spacing, 0, 'never negative');
});

test('icon colors: the stack default, an item\'s own color wins, each property on its own (no selected fallback to normal)', () => {
  const stack = new CYLAnimatedItemStackModel();
  const edit = stack.appendItem('', 'edit.svg');
  const remove = stack.appendItem('', 'remove.svg');
  assert.equal(stack.iconColorOf(edit), '', 'no tint by default');
  stack.iconColor = '#8E8E93';
  assert.equal(stack.iconColorOf(edit), '#8E8E93');
  remove.iconColor = '#FF3B30';
  assert.equal(stack.iconColorOf(remove), '#FF3B30');
  assert.equal(stack.iconColorOf(edit, true), '', 'selected without an explicit selected color: none (the view draws the built-in selected color)');
  assert.equal(stack.iconColorOf(edit, false, false), '', 'disabled: the built-in disabled color unless set');
  stack.disabledIconColor = '#C7C7CC';
  assert.equal(stack.iconColorOf(edit, false, false), '#C7C7CC');
  stack.disabledIconColor = '';
  stack.selectedIconColor = '#007AFF';
  assert.equal(stack.iconColorOf(edit, true), '#007AFF');
  remove.selectedIconColor = '#34C759';
  assert.equal(stack.iconColorOf(remove, true), '#34C759');
});

// [EN] The component is ArkUI and does not run on Node, so these read its source. [CN] 组件是 ArkUI，不能在 Node 上运行，因此下面两个用例读取其源代码。
const view = readFileSync(new URL('../src/main/ets/CYLAnimatedItemStackView.ets', import.meta.url), 'utf8');
// [EN] Without comments, so that a line that is commented out does not count. [CN] 去掉注释，被注释掉的行不算。
const code = view.replace(/\/\*[\s\S]*?\*\//g, '').replace(/^\s*\/\/.*$/gm, '');

test('the axis and the hit testing of the root read revision (source text)', () => {
  assert.match(code, /if \(this\.revision >= 0 && this\.model\.isHorizontal\)/, 'revision is read before the axis');
  assert.match(code, /\.width\(this\.revision >= 0 && this\.model\.hugsContent \? undefined : '100%'\)/, 'the root reads revision');
  assert.match(code, /\.hitTestBehavior\(HitTestMode\.Default\)/);
});

test('the space before an element of a row is on its leading side, so it follows right-to-left', () => {
  assert.doesNotMatch(code, /\bleft: (element\.)?spacingBefore/);
  assert.match(code, /isHorizontal \? \{ start: LengthMetrics\.vp\(spacingBefore\) \} : \{ top: LengthMetrics\.vp\(spacingBefore\) \}/);
  assert.equal(code.match(/\.margin\(this\.cylSpacingMargin\(/g)?.length, 3, 'the divider and both item wrappers');
});

test('an item can carry a controller, which the stack hands to its item view', () => {
  const item = new CYLAnimatedItemStackItem('a');
  assert.ok('controller' in item);
  assert.equal(item.controller, undefined);
  const view = readFileSync(new URL('../src/main/ets/CYLAnimatedItemStackView.ets', import.meta.url), 'utf8');
  assert.match(view, /controller: item\.controller as CYLAnimatedItemController \| undefined,/);
});

// [EN] The view keeps an element by `viewKey`, so a change of the stack leaves the other views, as iOS.
// [CN] 视图按 `viewKey` 保留元素，因此堆叠的变化保留其他视图，与 iOS 一致。
test('a view key stays through changes of the stack and is per item instance', () => {
  const stack = new CYLAnimatedItemStackModel();
  const first = new CYLAnimatedItemStackItem('first');
  const second = new CYLAnimatedItemStackItem('second');
  first.id = 'same';
  second.id = 'same';
  stack.append(first);
  stack.append(second);
  const keys = () => stack.elements.map((e) => e.viewKey);
  const [a, b] = keys();
  assert.notEqual(a, b, 'two items with the same id');
  second.title = 'changed';
  stack.update();
  assert.deepEqual(keys(), [a, b], 'after update()');
  const third = new CYLAnimatedItemStackItem('third');
  stack.append(third);
  assert.deepEqual(keys().slice(0, 2), [a, b], 'after an append');
  stack.move(third, 0);
  assert.deepEqual(keys().slice(1), [a, b], 'after a reorder');
  stack.move(third, 2);
  stack.remove(second);
  assert.equal(keys()[0], a, 'after a removal');
  assert.equal(keys().length, 2);
  assert.ok(!keys().includes(b));
  stack.showsDividers = true;
  assert.equal(new Set(keys()).size, 3, 'two items and their divider');
});

test('a view key changes with what a kept view would not read again', () => {
  const stack = new CYLAnimatedItemStackModel();
  const item = new CYLAnimatedItemStackItem('first');
  stack.append(item);
  const key = () => stack.elements[0].viewKey;
  const start = key();
  item.iconSize = 32;
  const sized = key();
  assert.notEqual(sized, start, 'iconSize');
  const controller = {};
  item.controller = controller;
  const held = key();
  assert.notEqual(held, sized, 'controller');
  item.controller = controller;
  assert.equal(key(), held, 'the same controller again');
  assert.equal(item.controller, controller);
  item.animationUrl = 'lottie/other.json';
  assert.notEqual(key(), held, 'animationUrl');
});

test('the stack view reads revision wherever a kept element shows the model', () => {
  const view = readFileSync(new URL('../src/main/ets/CYLAnimatedItemStackView.ets', import.meta.url), 'utf8');
  assert.match(view, /\(element: CYLAnimatedItemStackElement\) => element\.viewKey\)/);
  assert.doesNotMatch(view, /\$\{this\.revision\}/);
  assert.match(view, /itemTitle: this\.revision >= 0 \? item\.title : '',/);
  assert.match(view, /cylInternalDividerColor: this\.revision >= 0 \? this\.model\.dividerColor : '',/);
  assert.match(view, /if \(this\.revision >= 0 && this\.model\.takesTaps\(element\.item\)\) \{/);
  assert.equal(view.match(/\.margin\(this\.cylSpacingMargin\(this\.cylSpacingBefore\(element\)\)\)/g)?.length, 3);
  assert.match(view, /private cylSpacingBefore\(element: CYLAnimatedItemStackElement\): number \{[\s\S]{0,120}this\.cylElementList\(\)/);
  assert.match(view, /return now === undefined \? element\.spacingBefore : now\.spacingBefore;/);
});

// [EN] An empty default would replace every item's engine view. [CN] 空的默认值会替换掉每个条目的引擎视图。
test('a stack without its own animationBuilder leaves each item its engine view', () => {
  assert.match(view, /@BuilderParam animationBuilder\?: \(context: CYLAnimatedItemAnimationContext\) => void;\n/);
  assert.doesNotMatch(view, /cylNoAnimation/);
});
