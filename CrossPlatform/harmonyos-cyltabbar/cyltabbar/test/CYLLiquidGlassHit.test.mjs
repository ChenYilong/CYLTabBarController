// [EN] Unit tests of CYLLiquidGlassHit.ts (how much of the plus button takes touches above the bar) and of the touches of the minimized bar. Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLLiquidGlassHit.ts（加号按钮高出 TabBar 多少仍接收触摸）与缩小后的 TabBar 的触摸的单元测试。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { sourceLines } from './cyl-source.mjs';
import './cyl-ts-import.mjs';

const { cylRaisedHeight } = await import('../src/main/ets/CYLLiquidGlassHit.ts');

// [EN] Node does not load the .ets, so the use in the controller is pinned as text; the touches are checked by LiquidGlassSwitch.test.ets. [CN] Node 不加载 .ets，因此以文本钉住控制器中的使用；触摸由 LiquidGlassSwitch.test.ets 检查。
test('while the bar is the ball, the row takes the click and expands the bar, and no slot takes a touch', () => {
  const lines = sourceLines('CYLTabBarController.ets').map((line) => line.trim()).filter((line) => line !== '');
  const row = lines.indexOf(".id('cyl-tab-bar')");
  assert.deepEqual(lines.slice(row - 6, row), ['.onClick(() => {', 'if (this.cylGlassMinimized()) {', 'this.cylRestoreFromScroll();', '}', '})', ".accessibilityLevel('no')"], 'its own click runs beside its pan, so a finger that moves 6 vp still taps');
  assert.deepEqual(lines.slice(row + 1, row + 3), ['}', '.visibility(this.cylKeyboardHidesTabBar ? Visibility.Hidden : Visibility.Visible)'], 'the node around the row takes no click');
  assert.equal(lines.filter((line) => line === '.hitTestBehavior(this.cylGlassMinimized() ? HitTestMode.None : HitTestMode.Default)').length, 2, 'a tab and the plus button');
});

test('the raised part of the plus button is what its image has above the bar, at most the whole image', () => {
  assert.equal(cylRaisedHeight(700, 689.5, 52), 10.5);
  assert.equal(cylRaisedHeight(700, 700, 52), 0);
  assert.equal(cylRaisedHeight(700, 705, 52), 0, 'an image inside the bar');
  assert.equal(cylRaisedHeight(700, 600, 52), 52, 'an image that is above the bar as a whole');
});
