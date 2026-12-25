// [EN] Source guard of the single writer of the glass capsule's fill: the Row chain of the bar writes no background of its own, one modifier does (the capsule modifier for
//      Liquid Glass, a transparent one for the classic and System styles, FlatDesign its own). A second writer made the fill vanish after the first tap (ArkUI skips the modifier's unchanged value after the chain wrote
//      Transparent again). Node does not load the .ets, so the code shape is pinned as text; the fill on a screen is checked by the device case in CYLLiquidGlassUnderBar.
// [CN] 玻璃胶囊填充只有一个写入者的源码守卫：TabBar 的 Row 链不写任何自己的背景，由一个 modifier 写（液态玻璃用胶囊 modifier，经典与 System 样式用透明 modifier，FlatDesign 用自己的 modifier）。第二个写入者会让填充在第一次点击后消失
//      （链再次写入 Transparent 后，ArkUI 跳过 modifier 未变化的值）。Node 不加载 .ets，因此以文本钉住代码形状；屏幕上的填充由 CYLLiquidGlassUnderBar 中的设备用例检查。
import test from 'node:test';
import assert from 'node:assert/strict';
import { fillCalls, sourceLines } from './cyl-source.mjs';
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

// [EN] The whole chain of the container Column that holds the Row: from the closing brace of the Column's children to the bracket that closes the block around the Column, so a writer after the id is inside.
//      Between the two is the node that hides the Row for the keyboard; it paints nothing.
// [CN] 包含 Row 的容器 Column 的完整属性链：从 Column 子节点的右花括号到关闭 Column 所在代码块的括号，因此 id 之后的写入者也在其中。两者之间是在键盘弹出时隐藏 Row 的节点，它不绘制任何内容。
function containerChain() {
  const around = rowChainRange().to + 1;
  const hides = controller.indexOf('.visibility(this.cylKeyboardHidesTabBar ? Visibility.Hidden : Visibility.Visible)', around);
  const close = controller.indexOf('}', hides);
  assert.deepEqual(controller.slice(around, close).filter((line) => line !== ''), ['.visibility(this.cylKeyboardHidesTabBar ? Visibility.Hidden : Visibility.Visible)'], 'the node around the Row hides the Row, nothing else');
  const start = close + 1;
  let depth = 0;
  const end = controller.findIndex((line, index) => {
    if (index >= start) {
      depth += (line.match(/[({]/g) ?? []).length - (line.match(/[)}]/g) ?? []).length;
    }
    return depth < 0;
  });
  const chain = controller.slice(start, end);
  assert.ok(chain.includes(".id('cyl-tab-bar-container')"), 'the container chain was not found');
  return chain;
}

function modifierCalls(chain) {
  return chain.join('\n').match(/\.\s*attributeModifier\s*\([^\n]*/g) ?? [];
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
  assert.deepEqual(fillCalls(chain.join('\n')), []);
  assert.equal(chain.some((line) => line.includes('cylKeyboardHidesTabBar')), false, 'the keyboard hides the node around the Row, so it does not write this chain again');
});

test('the container Column paints the bar colour once and has one modifier, which paints nothing', () => {
  const chain = containerChain();
  assert.deepEqual(fillCalls(chain.join('\n')), ['backgroundColor']);
  assert.deepEqual(modifierCalls(chain), ['.attributeModifier(new CYLLiquidGlassContainerModifier(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass, this.cylGlassFloats()))']);
  assert.deepEqual(fillCalls(classBody(glass, 'export class CYLLiquidGlassContainerModifier').join('\n')), []);
});

test('the ball position and the left edge of the controller are written inside the area changes of the Row and of the controller', () => {
  const chain = rowChain();
  // [EN] One handler: ArkUI keeps only the last `onAreaChange` of a component, so a second one would drop the ball position or the reading of the layout direction.
  // [CN] 只有一个处理函数：ArkUI 只保留组件最后一个 `onAreaChange`，第二个会丢掉球的位置或布局方向的读取。
  assert.equal(chain.filter((line) => line.startsWith('.onAreaChange(')).length, 1);
  const at = chain.findIndex((line) => line.startsWith('.onAreaChange('));
  assert.deepEqual(chain.slice(at + 1).filter((line) => line !== '').slice(0, 6), ['this.cylBallX = Number(area.globalPosition.x);', 'this.cylBallY = Number(area.globalPosition.y);',
    'this.cylBallWidth = Number(area.width);', 'this.cylBallHeight = Number(area.height);', 'this.cylScheduleDirectionMeasure();', '})']);
  const root = controller.findIndex((line, index) => line === '.onAreaChange((_old: Area, area: Area) => {' && controller[index + 1] === 'this.cylRootX = Number(area.globalPosition.x);');
  assert.notEqual(root, -1);
});

test('the Row gets its look from one modifier: the capsule for Liquid Glass, the transparent one for classic and System, FlatDesign its own', () => {
  const chain = rowChain();
  const at = chain.findIndex((line) => line === '.attributeModifier(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass');
  assert.notEqual(at, -1);
  assert.match(chain[at + 1], /^\? new CYLLiquidGlassCapsuleModifier\(this\.cylGlassTintColor\(\), /);
  assert.equal(modifierCalls(chain).length, 1, 'one modifier on the Row');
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
  assert.deepEqual(fillCalls(body), ['backgroundEffect', 'backgroundColor'], 'the effect, then the fill, and nothing else');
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

test('the defaults of the capsule fill are the designed colours, and the flag is the controller\'s dark mode', () => {
  const capsule = classBody(glass, 'export class CYLLiquidGlassCapsuleModifier');
  assert.ok(capsule.includes("instance.backgroundColor(this.barTintColor ?? (this.dark ? '#C21C1C1E' : '#DBFAFAFC'));"), 'dark #C21C1C1E, light #DBFAFAFC');
  const call = controller.find((line) => line.startsWith('? new CYLLiquidGlassCapsuleModifier('));
  assert.ok(call?.endsWith(', 3, this.cylIsDarkBar())'), 'the controller passes its dark mode as the last argument');
  assert.deepEqual(capsule.filter((line) => /this\.dark\s*=(?!=)/.test(line)), ['this.dark = dark;'], 'the modifier keeps the flag it is given');
  const dark = controller.indexOf('private cylIsDarkBar(): boolean {');
  assert.deepEqual(controller.slice(dark + 1).filter((line) => line !== '').slice(0, 8), ['const style = this.cylSkinStyle();', "if (style === 'dark') {", 'return true;', '}', "if (style === 'light') {", 'return false;', '}',
    'return CYLLiquidGlass.resolveDark(this.colorMode, this.cylHostColorMode >= 0 ? this.cylHostColorMode : this.cylSystemColorMode);']);
});
