// [EN] Source guard of the controller's side of the clearer glass tint and of the bar visibility: node does not load the .ets, so the calls are pinned as text.
//      It sees that the controller passes the live option, dark mode and app tint to the pure functions and builds the modifier from them (the modifier is
//      created in build(), so a change of any of these state values rebuilds it); the colour on a screen is not seen here.
// [CN] 控制器一侧“更通透玻璃着色”与栏可见性的源码守卫：Node 不加载 .ets，因此以文本钉住这些调用。它能看到控制器把实时的选项、深色模式与应用着色传给纯函数，
//      并由此构造修饰器（修饰器在 build() 中创建，故任一状态值变化都会重建）；屏幕上的颜色在这里看不到。
import test from 'node:test';
import assert from 'node:assert/strict';
import { sourceLines } from './cyl-source.mjs';

const lines = sourceLines('CYLTabBarController.ets');
const text = lines.join('\n');

function body(signature) {
  const start = lines.findIndex((line) => line.trim() === signature);
  assert.notEqual(start, -1, signature);
  const end = lines.findIndex((line, index) => index > start && line === '  }');
  return lines.slice(start + 1, end).map((line) => line.trim()).filter((line) => line !== '');
}

// [EN] Every write of the state `name` in the controller, wherever it stands and whatever the operator. [CN] 控制器中对状态 `name` 的每次写入，无论位置与运算符。
function writes(name) {
  return [...text.matchAll(new RegExp(`this\\.${name}\\s*(?:(?![<>]=)[-+*/%&|^?<>]{0,3}=(?!=)|\\+\\+|--)[^\\n]*`, 'g'))].map((match) => match[0]);
}

test('the glass tint helper passes the live option, dark mode and app tint, and the app tint still wins', () => {
  assert.deepEqual(body('private cylGlassTintColor(): ResourceColor | undefined {'), [
    'const tint = cylGlassCapsuleTint(this.cylIsDarkBar(), this.drawsPagesUnderTabBar, this.barTintColor !== undefined);',
    'return tint !== undefined ? tint : this.barTintColor;',
  ]);
});

test('the capsule modifier takes its tint from the helper, in the Liquid Glass branch only', () => {
  const uses = text.match(/new CYLLiquidGlassCapsuleModifier\([^\n]*/g) ?? [];
  assert.equal(uses.length, 1, 'one modifier paints the capsule and the minimized ball');
  for (const use of uses) {
    assert.match(use, /^new CYLLiquidGlassCapsuleModifier\(this\.cylGlassTintColor\(\), /, use);
    assert.match(use, /this\.cylIsDarkBar\(\)\)/, use);
  }
  assert.equal(/CYLLiquidGlassCapsuleModifier\(this\.barTintColor/.test(text), false);
});

test('the bar visibility and the keyboard factor go through the pure functions', () => {
  assert.deepEqual(body('private cylBarVisible(): boolean {'), ['return cylBarShown(this.tabBarHidden, this.scrollHidden, this.keyboardCoversTabBar);']);
  const start = lines.findIndex((line) => line.trim() === 'private cylKeyboardListener: (height: number) => void = (height: number) => {');
  assert.notEqual(start, -1, 'the keyboard listener');
  const end = lines.findIndex((line, index) => index > start && line === '  };');
  const listener = lines.slice(start + 1, end).map((line) => line.trim()).filter((line) => line !== '');
  assert.equal(listener[listener.length - 1], 'this.keyboardCoversTabBar = cylKeyboardCoversTabBar(height, mode, KeyboardAvoidMode.OFFSET);', 'the last statement stores the predicate');
  assert.deepEqual(writes('keyboardCoversTabBar'), [listener[listener.length - 1]], 'nothing else in the controller writes it');
  assert.ok(listener.includes('mode = this.getUIContext().getKeyboardAvoidMode();'), 'the mode is read from the window');
  assert.equal(/!this\.keyboardCoversTabBar/.test(body('private cylBarVisible(): boolean {').join('\n')), false);
});

test('the ball-sized hit layer: shown by cylBallTakesTouch, ball sized, placed from the ball, blocking, under the container', () => {
  const start = lines.findIndex((line) => line.trim() === 'if (cylBallTakesTouch(this.cylGlassMinimized(), this.drawsPagesUnderTabBar)) {');
  assert.notEqual(start, -1, 'the layer is shown by cylBallTakesTouch(minimized, option)');
  const end = lines.findIndex((line, index) => index > start && line.trim() === '}');
  assert.deepEqual(lines.slice(start + 1, end).map((line) => line.trim()), [
    'Column()',
    '.width(CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED)',
    '.height(CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED)',
    '.position({ x: this.cylBallX - this.cylRootX, y: this.cylBallY - this.cylRootY })',
    '.hitTestBehavior(HitTestMode.Block)',
    ".id('cyl-glass-ball-hit')",
  ]);
  const container = lines.findIndex((line) => line.trim() === ".id('cyl-tab-bar-container')");
  assert.ok(start < container, 'the layer is declared before (under) the container');
  assert.equal(text.includes('CYLLiquidGlassContainerModifier(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass, this.cylGlassFloats())'), true, 'the container modifier takes no ball argument: it stays touch-transparent');
});

// [EN] Where the one write stands (the Row's area change, the controller's) is pinned in CYLCapsuleFillWiring.test.mjs. [CN] 唯一写入所在的位置（Row 的与控制器的区域变化）由 CYLCapsuleFillWiring.test.mjs 钉住。
test('the ball and root positions have one write each in the whole controller', () => {
  for (const [name, axis] of [['cylBallX', 'x'], ['cylBallY', 'y'], ['cylRootX', 'x'], ['cylRootY', 'y']]) {
    assert.deepEqual(writes(name), [`this.${name} = Number(area.globalPosition.${axis});`]);
  }
});
