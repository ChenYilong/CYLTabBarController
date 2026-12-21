// [EN] Unit tests of CYLKeyboardRestore: the keyboard coming up restores a scroll-hidden bar and a minimized Liquid Glass bar.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLKeyboardRestore 的单元测试：键盘弹出时恢复被滚动隐藏的 TabBar 与缩小的液态玻璃 TabBar。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import './cyl-ts-import.mjs';

const { cylKeyboardRestores } = await import('../src/main/ets/CYLKeyboardRestore.ts');

test('the keyboard coming up restores a minimized Liquid Glass bar', () => {
  assert.equal(cylKeyboardRestores(300, false, false, true), true);
});

test('the keyboard coming up restores a scroll-hidden bar', () => {
  assert.equal(cylKeyboardRestores(300, false, true, false), true);
});

test('no restore for a bar that is shown, a keyboard already up or a keyboard going away', () => {
  assert.equal(cylKeyboardRestores(300, false, false, false), false);
  assert.equal(cylKeyboardRestores(300, true, true, true), false);
  assert.equal(cylKeyboardRestores(0, false, true, true), false);
});

test('source text: the controller passes glassCollapsed to the check and then restores the bar', () => {
  const controller = readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8');
  assert.match(controller, /cylKeyboardRestores\(height, this\.cylKeyboardShown, this\.scrollHidden, this\.glassCollapsed\)\) \{\s*this\.cylRestoreFromScroll\(\);/);
});
