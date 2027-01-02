// [EN] The Liquid Glass bar is meant to be filled the same on its first show as after an update. These tests read the two
//      `backgroundColor` expressions from the source and evaluate them under a model of ArkUI that we wrote. Passing tests do not
//      prove ArkUI behaviour: the model has not been traced on a device, and no pixel is checked here.
//      Run: node --test (in the harmonyos-cyltabbar folder).
// [CN] 液态玻璃 TabBar 首次显示时的填充应与更新后相同。本测试从源码读取两个 `backgroundColor` 表达式，并按我们自己编写的 ArkUI 模型求值。
//      测试通过并不证明 ArkUI 的实际行为：该模型未在设备上跟踪，这里也不检查像素。运行：在 harmonyos-cyltabbar 目录执行 node --test。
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
  const self = { tabBarStyleType: CYLTabBarStyleType.LiquidGlass, barTintColor, dark };
  const updated = evaluate(chain, self);
  return { shown: modifier === undefined ? updated : evaluate(modifier, self), updated };
}

for (const dark of [false, true]) {
  const mode = dark ? 'dark' : 'light';
  test(`Liquid Glass, ${mode}: the first show has no fill, as after an update`, () => {
    assert.deepEqual(fills(undefined, dark), { shown: 'transparent', updated: 'transparent' });
  });
  test(`Liquid Glass, ${mode}: a skin's barTintColor never fills the bar, first show or after an update`, () => {
    assert.deepEqual(fills('#166534', dark), { shown: 'transparent', updated: 'transparent' });
    assert.deepEqual(fills('#0B1D4A', dark), { shown: 'transparent', updated: 'transparent' });
  });
}
