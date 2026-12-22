// [EN] Source guard of the single writer of the glass capsule's fill: the Row chain of the bar writes no background of its own, one modifier does (the capsule modifier for
//      Liquid Glass, a transparent one for the classic and System styles, FlatDesign its own). A second writer made the fill vanish after the first tap (ArkUI skips the modifier's unchanged value after the chain wrote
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

// [EN] The whole attribute chain of the bar's Row: from the closing brace of its children (the line before its width) to the closing brace that follows its id line,
//      so a writer before the width, or after the id, is inside. [CN] TabBar 的 Row 的完整属性链：从其子节点的右花括号（width 之前）到 id 行之后的右花括号，因此 width 之前或 id 之后的写入者都在其中。
function rowChainRange() {
  const width = controller.findIndex((line) => line.startsWith('.width(this.cylGlassMinimized() ? CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED'));
  const id = controller.findIndex((line, index) => index > width && line === ".id('cyl-tab-bar')");
  assert.ok(width !== -1 && id > width, 'the Row chain was not found');
  const open = controller.map((line, index) => (line === '}' && index < width ? index : -1)).filter((index) => index !== -1).pop();
  const close = controller.findIndex((line, index) => index > id && line === '}');
  assert.ok(open !== undefined && close > id, 'the Row braces were not found');
  return { from: open + 1, to: close };
}

function rowChain() {
  const { from, to } = rowChainRange();
  return controller.slice(from, to);
}

// [EN] The chain of the container Column that holds the Row: from the Row's closing brace to its id line. [CN] 包含 Row 的容器 Column 的属性链：从 Row 的右花括号到其 id 行。
function containerChain() {
  const start = rowChainRange().to;
  const end = controller.findIndex((line, index) => index > start && line === ".id('cyl-tab-bar-container')");
  assert.ok(end > start, 'the container chain was not found');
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
  assert.ok(chain.length > 20 && chain.some((line) => line.startsWith('.width(')) && chain.at(-1) === ".id('cyl-tab-bar')", 'the whole chain is read');
  for (const call of ['.backgroundColor(', '.backgroundBlurStyle(', '.backgroundEffect(', '.backgroundImage(', '.background(']) {
    assert.deepEqual(chain.filter((line) => line.includes(call)), [], call);
  }
});

test('the container Column paints the bar colour once, and no other background call is made on it', () => {
  const chain = containerChain();
  assert.equal(chain.filter((line) => line.startsWith('.backgroundColor(')).length, 1, 'one fill on the container');
  for (const call of ['.backgroundBlurStyle(', '.backgroundEffect(', '.backgroundImage(', '.background(']) {
    assert.deepEqual(chain.filter((line) => line.includes(call)), [], call);
  }
});

test('the ball and root positions are written inside the area changes of the Row and of the controller', () => {
  const chain = rowChain();
  const at = chain.findIndex((line) => line.startsWith('.onAreaChange('));
  assert.notEqual(at, -1);
  assert.deepEqual(chain.slice(at + 1, at + 4), ['this.cylBallX = Number(area.globalPosition.x);', 'this.cylBallY = Number(area.globalPosition.y);', '})']);
  const root = controller.findIndex((line, index) => line === '.onAreaChange((_old: Area, area: Area) => {' && controller[index + 1] === 'this.cylRootX = Number(area.globalPosition.x);');
  assert.notEqual(root, -1);
  assert.equal(controller[root + 2], 'this.cylRootY = Number(area.globalPosition.y);');
});

test('the Row gets its look from one modifier: the capsule for Liquid Glass, the transparent one for classic and System, FlatDesign its own', () => {
  const chain = rowChain();
  const at = chain.findIndex((line) => line === '.attributeModifier(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass');
  assert.notEqual(at, -1);
  assert.match(chain[at + 1], /^\? new CYLLiquidGlassCapsuleModifier\(this\.cylGlassTintColor\(\), /);
  assert.equal(chain.filter((line) => line.startsWith('.attributeModifier(')).length, 1, 'one modifier on the Row');
  assert.ok(at > chain.findIndex((line) => line.startsWith('.width(')) && at < chain.indexOf(".id('cyl-tab-bar')"), 'between the width and the id');
  assert.match(chain[at + 2], /^: this\.tabBarStyleType === CYLTabBarStyleType\.FlatDesign \? cyl_tabBarStyleModifier\(this\.tabBarStyleType, this\.barTintColor, this\.tabBarHeight, this\.barBackgroundImage, this\.cylIsDarkBar\(\)\) : new CYLTransparentBarModifier\(\)\)$/);
});

test('the transparent modifier writes Transparent and nothing else', () => {
  assert.deepEqual(classBody(flat, 'export class CYLTransparentBarModifier'), [
    'applyNormalAttribute(instance: RowAttribute): void {',
    'instance.backgroundColor(Color.Transparent);',
    '}',
  ]);
});

test('the capsule modifier writes the fill once, after the effect, as a top-level statement of applyNormalAttribute', () => {
  const body = classBody(glass, 'export class CYLLiquidGlassCapsuleModifier').join('\n');
  assert.equal((body.match(/instance\.backgroundColor\(/g) ?? []).length, 1);
  const effect = body.indexOf('instance.backgroundEffect(');
  const fill = body.indexOf('instance.backgroundColor(this.barTintColor ?? (');
  assert.ok(effect !== -1 && fill !== -1 && effect < fill, 'both calls exist and the effect comes first');
  // [EN] Top level: the fill line has the indentation of the method body (4 spaces), so it is not inside an if or a callback. [CN] 顶层：填充行的缩进与方法体相同（4 个空格），因此不在 if 或回调之中。
  const method = glass.findIndex((line) => line.startsWith('  applyNormalAttribute(instance: RowAttribute): void {'));
  const close = glass.findIndex((line, index) => index > method && line === '  }');
  const fillLine = glass.findIndex((line, index) => index > method && index < close && line.startsWith('    instance.backgroundColor(this.barTintColor ?? ('));
  assert.notEqual(fillLine, -1, 'the fill is a top-level statement of the method');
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

test('the defaults of the capsule fill: dark is dark and light is light, both far from transparent, and the flag is the controller\'s dark mode', () => {
  const expression = /this\.dark \? '(#[0-9A-F]{8})' : '(#[0-9A-F]{8})'/.exec(glass.join('\n'));
  assert.ok(expression, 'the two default colours');
  const [darkFill, lightFill] = [expression[1], expression[2]];
  const part = (colour) => ({ alpha: parseInt(colour.slice(1, 3), 16), red: parseInt(colour.slice(3, 5), 16) });
  assert.ok(part(darkFill).alpha >= 0xA0 && part(lightFill).alpha >= 0xA0, 'both defaults keep a fill that hides the content under the bar');
  assert.ok(part(darkFill).red < 0x60 && part(lightFill).red > 0xB0, 'the dark default is dark, the light default is light');
  const call = controller.find((line) => line.startsWith('? new CYLLiquidGlassCapsuleModifier('));
  assert.ok(call?.endsWith(', 3, this.cylIsDarkBar())'), 'the controller passes its dark mode as the last argument');
  assert.ok(glass.join('\n').includes('this.dark = dark;'), 'the modifier keeps the flag it is given');
});
