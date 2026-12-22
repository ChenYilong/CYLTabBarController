// [EN] Pins of the FlatDesign bar's own Row fill: each of the three branches of its modifier ends with exactly one `instance.backgroundColor(`, FlatDesign gets this modifier, and the
//      public `CYLDefaultTabBarModifier` stays a no-op (an app may apply it to its own Row). Node does not load the .ets, so the code is pinned as text (comments removed).
// [CN] FlatDesign 栏自己的 Row 填充的钉：其 modifier 的三个分支各以恰好一个 `instance.backgroundColor(` 结尾，FlatDesign 使用此 modifier，公开的 `CYLDefaultTabBarModifier` 保持无操作
//      （App 可能把它用在自己的 Row 上）。Node 不加载 .ets，故以文本钉住代码（已去掉注释）。
import test from 'node:test';
import assert from 'node:assert/strict';
import { sourceLines } from './cyl-source.mjs';

const lines = sourceLines('CYLFlatDesignTabBar.ets');

function classBody(header) {
  const start = lines.findIndex((line) => line.startsWith(header));
  assert.notEqual(start, -1, header);
  const end = lines.findIndex((line, index) => index > start && line === '}');
  return lines.slice(start + 1, end).map((line) => line.trim()).filter((line) => line !== '');
}

const flat = classBody('export class CYLFlatDesignTabBarModifier');
const apply = flat.slice(flat.indexOf('applyNormalAttribute(instance: RowAttribute): void {') + 1);

test('the FlatDesign modifier writes the Row colour three times: once at the end of each branch', () => {
  assert.equal(apply.filter((line) => line.includes('instance.backgroundColor(')).length, 3);
  const returns = apply.map((line, index) => (line === 'return;' ? index : -1)).filter((index) => index !== -1);
  assert.equal(returns.length, 2, 'two early returns (image, tint)');
  assert.equal(apply[returns[0] - 1], 'instance.backgroundColor(this.barTintColor ?? Color.Transparent);', 'image branch');
  assert.equal(apply[returns[1] - 1], 'instance.backgroundColor(this.barTintColor);', 'tint branch');
  const last = apply.filter((line) => line !== '}').at(-1);
  assert.equal(last, "instance.backgroundColor(this.dark ? '#B31C1C1E' : '#BFF9F9F9');", 'default branch');
});

test('each branch sets its colour after its material and in its own branch', () => {
  const at = (needle) => apply.findIndex((line) => line.includes(needle));
  assert.ok(at('instance.backgroundImage(') < at('instance.backgroundColor(this.barTintColor ?? Color.Transparent)'));
  assert.ok(at('if (this.backgroundImage !== undefined) {') < at('instance.backgroundImage('));
  assert.ok(at('if (this.barTintColor !== undefined) {') < at('instance.backgroundColor(this.barTintColor);'));
  assert.ok(at('instance.backgroundBlurStyle(BlurStyle.COMPONENT_THICK') < at("instance.backgroundColor(this.dark ?"));
});

test('FlatDesign gets the FlatDesign modifier, Liquid Glass its tab bar modifier, the others the no-op default', () => {
  const body = lines.join('\n');
  assert.match(body, /return style === CYLTabBarStyleType\.FlatDesign \? new CYLFlatDesignTabBarModifier\(barTintColor, backgroundImage, dark\) : new CYLDefaultTabBarModifier\(\);/);
});

test('CYLDefaultTabBarModifier stays a no-op: no statement in applyNormalAttribute', () => {
  assert.deepEqual(classBody('export class CYLDefaultTabBarModifier'), ['applyNormalAttribute(instance: RowAttribute): void {', '}']);
});
