// [EN] The Liquid Glass bar must be filled the same on its first show as after an update. The row's chain sets `.backgroundColor` and
//      the capsule's attributeModifier may set it too: on the first show the modifier wins, but on an update ArkUI applies the
//      chain again and a modifier value only when it changed (arkui_ace_engine ArkComponent.ts, ModifierWithKey.applyStage), so
//      the chain wins. This reads the two expressions from the source and evaluates them; the pixels are proved on a device.
//      Run: node --test (in the harmonyos-cyltabbar folder).
// [CN] 液态玻璃 TabBar 首次显示时的填充必须与更新后相同。行的链式调用设置 `.backgroundColor`，胶囊的 attributeModifier 也可能设置：
//      首次显示时 modifier 生效，但更新时 ArkUI 重新执行链式调用，而 modifier 的值只在变化时才应用，因此链式调用生效。本测试从源码
//      读取这两个表达式并求值；实际像素需在设备上验证。运行：在 harmonyos-cyltabbar 目录执行 node --test。
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const source = (name) => readFileSync(new URL(`../src/main/ets/${name}`, import.meta.url), 'utf8');
const controller = source('CYLTabBarController.ets');
const glass = source('CYLLiquidGlass.ets');

// [EN] The `backgroundColor` of the tab bar row's chain: the last one before the row's id. [CN] TabBar 行链式调用中的 `backgroundColor`。
const row = controller.slice(0, controller.indexOf(".id('cyl-tab-bar')"));
const chain = [...row.matchAll(/^\s*\.backgroundColor\((.*)\)\s*$/gm)].at(-1)?.[1];
// [EN] The capsule modifier's `backgroundColor`, if it sets one. [CN] 胶囊 modifier 的 `backgroundColor`（如有）。
const capsule = glass.slice(glass.indexOf('class CYLLiquidGlassCapsuleModifier'), glass.indexOf('class CYLLiquidGlassContainerModifier'));
const modifier = /instance\.backgroundColor\((.*)\);/.exec(capsule)?.[1];

const Color = { Transparent: 'transparent' };
const CYLTabBarStyleType = { Default: 0, LiquidGlass: 3 };
const evaluate = (expression, self) => new Function('Color', 'CYLTabBarStyleType', `return (${expression});`).call(self, Color, CYLTabBarStyleType);

function fills(barTintColor, dark) {
  const self = {
    tabBarStyleType: CYLTabBarStyleType.LiquidGlass,
    barTintColor,
    cylIsDarkBar: () => dark
  };
  const updated = evaluate(chain, self);
  return { shown: modifier === undefined ? updated : evaluate(modifier, self), updated };
}

for (const dark of [false, true]) {
  const mode = dark ? 'dark' : 'light';
  const defaultFill = dark ? '#C21C1C1E' : '#DBFAFAFC';
  test(`Liquid Glass, ${mode}: the default fill is consistent on first show and after an update`, () => {
    assert.deepEqual(fills(undefined, dark), { shown: defaultFill, updated: defaultFill });
  });
  test(`Liquid Glass, ${mode}: a barTintColor fills the first show and stays after an update`, () => {
    assert.deepEqual(fills('#166534', dark), { shown: '#166534', updated: '#166534' });
  });
}
