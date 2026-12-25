// [EN] Unit tests of CYLGlassRelease: a lifted finger selects the tab under the lens, a cancelled touch or pan does not, and neither does the plus
//      slot, the selected tab or a disabled tab. Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLGlassRelease 的单元测试：手指抬起时选中镜片下的 Tab；被取消的触摸或拖动不选中；加号槽位、已选中的 Tab、不可用的 Tab 也不选中。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { sourceLines } from './cyl-source.mjs';
import './cyl-ts-import.mjs';

const { cylGlassReleaseTab } = await import('../src/main/ets/CYLGlassRelease.ts');

test('a lifted finger over another enabled tab selects it', () => {
  assert.equal(cylGlassReleaseTab(false, 3, 0, true, -2), 3);
});

test('a lifted finger over the selected tab, the plus slot or a disabled tab selects nothing', () => {
  assert.equal(cylGlassReleaseTab(false, 0, 0, true, -2), -1);
  assert.equal(cylGlassReleaseTab(false, -1, 0, true, -2), -1);
  assert.equal(cylGlassReleaseTab(false, 3, 0, false, -2), -1);
});

test('a cancelled touch or pan selects nothing, whatever slot is under the lens', () => {
  assert.equal(cylGlassReleaseTab(true, 3, 0, true, -2), -1);
  assert.equal(cylGlassReleaseTab(true, 1, 2, true, -2), -1);
});

test('the tab whose long press was reported in this touch is not selected, another one is', () => {
  assert.equal(cylGlassReleaseTab(false, 3, 0, true, 3), -1);
  assert.equal(cylGlassReleaseTab(false, 1, 0, true, 3), 1, 'the finger went on to another tab');
});

// [EN] Node does not load the .ets, so the use in the controller is pinned as text. [CN] Node 不加载 .ets，因此以文本钉住控制器中的使用。
test('the row: a finger that comes down starts the touch and clears the long press in every style, and a finger that lifts lowers the lens also when the bar is the ball by then', () => {
  const lines = sourceLines('CYLTabBarController.ets').map((line) => line.trim());
  const id = lines.indexOf(".id('cyl-tab-bar')");
  const start = lines.lastIndexOf('.onTouch((event: TouchEvent) => {', id);
  assert.ok(start !== -1 && id !== -1, 'the touches of the row');
  assert.deepEqual(lines.slice(start + 1, lines.indexOf('})', start)).filter((line) => line !== ''), [
    'if (event.type === TouchType.Down) {',
    'this.cylTouchOnce.start();',
    'this.cylLongPressedIndex = -2;',
    'if (this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass && !this.glassCollapsed) {',
    'this.glassTouchActive = true;',
    'this.cylGlassLift(true);',
    '}',
    '} else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {',
    'if (this.glassDragging) {',
    'this.cylGlassDragEnd(event.type === TouchType.Cancel);',
    '} else if (this.glassTouchActive) {',
    'this.glassTouchActive = false;',
    'this.cylGlassLift(false);',
    '}',
    '}',
  ]);
});

test('the click that ends a long press uses up the touch, so the end of a drag inside the tab is no tap', () => {
  const text = sourceLines('CYLTabBarController.ets').map((line) => line.trim()).filter((line) => line !== '').join('\n');
  assert.match(text, /if \(this\.cylLongPressedIndex === index\) \{\nthis\.cylTouchOnce\.take\(index\);\nthis\.cylLongPressedIndex = -2;\nreturn;\n\}/);
  assert.match(text, /this\.cylTabEnabled\(slot\.tabIndex\), this\.cylLongPressedIndex\);/);
});
