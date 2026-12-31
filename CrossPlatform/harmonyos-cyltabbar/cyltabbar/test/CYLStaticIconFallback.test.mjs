// [EN] Guards the fallback color of a static tab icon (`cylStaticTintOf` in CYLTabBarController.ets): a template icon (and the unselected FlatDesign icon) without an
//      icon color takes the BAR tint: the resolved selected tint when selected, the resolved unselected tint otherwise, not the title color of the item and not the raw
//      `tintColor` / `unselectedColor` props (empty by default). The method is part of a component and cannot run in Node, so the test reads its source.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLStaticIconFallback.test.mjs
// [CN] 守护静态 Tab 图标的回退颜色（CYLTabBarController.ets 的 `cylStaticTintOf`）：没有图标颜色的模板图标（以及扁平样式的未选中图标）取 TabBar 的着色：
//      选中时为解析后的选中着色，否则为解析后的未选中着色，不是条目的标题颜色，也不是原始的 `tintColor` / `unselectedColor` 属性（默认为空）。
//      该方法属于组件，不能在 Node 中运行，因此测试读取其源码。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLStaticIconFallback.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const source = cylSourceCode(readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8').replaceAll('\r\n', '\n'));
const start = source.indexOf('private cylStaticTintOf(');
assert.ok(start > 0, 'cylStaticTintOf exists');
const body = source.slice(start, source.indexOf('\n  }\n', start));
const fallback = /const fallback\b[^;]*;/.exec(body);

test('selected takes the resolved bar tint and unselected the resolved bar unselected color', () => {
  assert.ok(fallback, 'cylStaticTintOf declares a fallback');
  assert.equal(fallback[0], 'const fallback = selected ? this.cylBarTintColor() : this.cylBarUnselectedColor();');
});

test('the fallback uses no title color, no animation icon color helper and not the raw props', () => {
  assert.ok(fallback, 'cylStaticTintOf declares a fallback');
  assert.doesNotMatch(fallback[0], /titleColor|TitleColor|cylTabNormalIconColor|cylTabSelectedIconColor|this\.tintColor|this\.unselectedColor/);
});
