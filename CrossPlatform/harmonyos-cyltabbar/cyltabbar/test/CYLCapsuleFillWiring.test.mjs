// [EN] Source guard of the single writer of the glass capsule's fill: the Row chain of the bar writes no background of its own, one modifier does (the capsule modifier for
//      Liquid Glass, a transparent one for the other styles). A second writer made the fill vanish after the first tap (ArkUI skips the modifier's unchanged value after the chain wrote
//      Transparent again). Node does not load the .ets, so the code shape is pinned as text; the fill on a screen is checked by the device case in CYLLiquidGlassUnderBar.
// [CN] 玻璃胶囊填充只有一个写入者的源码守卫：TabBar 的 Row 链不写任何自己的背景，由一个 modifier 写（液态玻璃用胶囊 modifier，其他样式用透明 modifier）。第二个写入者会让填充在第一次点击后消失
//      （链再次写入 Transparent 后，ArkUI 跳过 modifier 未变化的值）。Node 不加载 .ets，因此以文本钉住代码形状；屏幕上的填充由 CYLLiquidGlassUnderBar 中的设备用例检查。
import test from 'node:test';
import assert from 'node:assert/strict';
import { sourceLines } from './cyl-source.mjs';
import './cyl-ts-import.mjs';

const { cylGlassCapsuleTint } = await import('../src/main/ets/CYLLiquidGlassTint.ts');

const controller = sourceLines('CYLTabBarController.ets').map((line) => line.trim());
const flat = sourceLines('CYLFlatDesignTabBar.ets');
const glass = sourceLines('CYLLiquidGlass.ets');

// [EN] The attribute chain of the bar's Row: from its width line to its id line. [CN] TabBar 的 Row 属性链：从 width 行到 id 行。
function rowChain() {
  const start = controller.findIndex((line) => line.startsWith('.width(this.cylGlassMinimized() ? CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED'));
  const end = controller.findIndex((line, index) => index > start && line === ".id('cyl-tab-bar')");
  assert.ok(start !== -1 && end > start, 'the Row chain was not found');
  return controller.slice(start, end + 1);
}

function classBody(lines, header) {
  const start = lines.findIndex((line) => line.startsWith(header));
  assert.notEqual(start, -1, header);
  const end = lines.findIndex((line, index) => index > start && line === '}');
  return lines.slice(start + 1, end).map((line) => line.trim()).filter((line) => line !== '');
}

test('the Row chain writes no background of its own', () => {
  const chain = rowChain();
  for (const call of ['.backgroundColor(', '.backgroundBlurStyle(', '.backgroundEffect(', '.backgroundImage(', '.background(']) {
    assert.deepEqual(chain.filter((line) => line.includes(call)), [], call);
  }
});

test('the Row gets its look from one modifier: the capsule for Liquid Glass, the transparent one for the others', () => {
  const chain = rowChain();
  const at = chain.findIndex((line) => line === '.attributeModifier(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass');
  assert.notEqual(at, -1);
  assert.match(chain[at + 1], /^\? new CYLLiquidGlassCapsuleModifier\(this\.cylGlassTintColor\(\), /);
  assert.equal(chain.filter((line) => line.startsWith('.attributeModifier(')).length, 1, 'one modifier on the Row');
  assert.match(chain[at + 2], /^: this\.tabBarStyleType === CYLTabBarStyleType\.FlatDesign \? cyl_tabBarStyleModifier\(this\.tabBarStyleType, this\.barTintColor, this\.tabBarHeight, this\.barBackgroundImage, this\.cylIsDarkBar\(\)\) : new CYLTransparentBarModifier\(\)\)$/);
});

test('the transparent modifier writes Transparent and nothing else', () => {
  assert.deepEqual(classBody(flat, 'export class CYLTransparentBarModifier'), [
    'applyNormalAttribute(instance: RowAttribute): void {',
    'instance.backgroundColor(Color.Transparent);',
    '}',
  ]);
});

test('the capsule modifier writes the fill once, after the effect', () => {
  const body = classBody(glass, 'export class CYLLiquidGlassCapsuleModifier').join('\n');
  assert.equal((body.match(/instance\.backgroundColor\(/g) ?? []).length, 1);
  assert.ok(body.indexOf('instance.backgroundEffect(') < body.indexOf('instance.backgroundColor(this.barTintColor ?? ('));
});

test('an app barTintColor wins over every default and tint, in both modes, with and without the option', () => {
  // [EN] The expression the capsule modifier paints and the controller's argument are taken from the source and run for all inputs. [CN] 胶囊 modifier 绘制的表达式与控制器的参数取自源码，并对所有输入运行。
  const expression = /instance\.backgroundColor\((this\.barTintColor \?\? \(this\.dark \? '#[0-9A-F]{8}' : '#[0-9A-F]{8}'\))\);/.exec(glass.join('\n'));
  assert.ok(expression, 'the capsule fill expression');
  const paint = new Function('barTintColor', 'dark', `return ${expression[1].replace(/this\./g, '')};`);
  const argument = controller.find((line) => line.startsWith('const tint = cylGlassCapsuleTint('));
  assert.ok(argument?.includes('this.barTintColor !== undefined'), 'the app tint is passed as hasAppTint');
  for (const dark of [false, true]) {
    for (const under of [false, true]) {
      const app = '#FF123456';
      const tint = cylGlassCapsuleTint(dark, under, true);
      assert.equal(paint(tint !== undefined ? tint : app, dark), app, `dark ${dark}, option ${under}`);
    }
  }
});
