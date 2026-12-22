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
  assert.ok(text.includes('this.keyboardCoversTabBar = cylKeyboardCoversTabBar(height, mode, KeyboardAvoidMode.OFFSET);'));
  assert.equal(/!this\.keyboardCoversTabBar/.test(body('private cylBarVisible(): boolean {').join('\n')), false);
});
