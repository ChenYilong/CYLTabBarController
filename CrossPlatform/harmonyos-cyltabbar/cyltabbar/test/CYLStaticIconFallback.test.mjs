// [EN] Guards the fallback color of a static tab icon (`cylStaticTintOf` in CYLTabBarController.ets): a template icon (and the unselected FlatDesign icon) without an
//      icon color takes the BAR tint, `tintColor` when selected and `unselectedColor` otherwise, not the title color of the item (`titleColor`, `selectedTitleColor`).
//      The method is part of a component and cannot run in Node, so the test reads its source: the fallback expression must use the two bar colors and no title color.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLStaticIconFallback.test.mjs
// [CN] 守护静态 Tab 图标的回退颜色（CYLTabBarController.ets 的 `cylStaticTintOf`）：没有图标颜色的模板图标（以及扁平样式的未选中图标）取 TabBar 的着色：
//      选中时为 `tintColor`，否则为 `unselectedColor`，而不是条目的标题颜色（`titleColor`、`selectedTitleColor`）。
//      该方法属于组件，不能在 Node 中运行，因此测试读取其源码：回退表达式必须使用这两个 TabBar 颜色，且不得使用标题颜色。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLStaticIconFallback.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const source = cylSourceCode(readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8'));
const start = source.indexOf('private cylStaticTintOf(');
assert.ok(start > 0, 'cylStaticTintOf exists');
const body = source.slice(start, source.indexOf('\n  }\n', start));
const fallback = /const fallback\b[^;]*;/.exec(body);

test('the fallback of a template icon is the bar tint: tintColor selected, unselectedColor otherwise', () => {
  assert.ok(fallback, 'cylStaticTintOf declares a fallback');
  assert.match(fallback[0], /this\.(tintColor|cylBarTintColor\(\))/);
  assert.match(fallback[0], /this\.(unselectedColor|cylBarUnselectedColor\(\))/);
});

test('the fallback uses no title color of the item and not the animation icon color helpers', () => {
  assert.ok(fallback, 'cylStaticTintOf declares a fallback');
  assert.doesNotMatch(fallback[0], /titleColor|TitleColor|cylTabNormalIconColor|cylTabSelectedIconColor/);
});
