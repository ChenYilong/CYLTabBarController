// [EN] Guards when the system color mode is registered in AppStorage (CYLLiquidGlass.ets). `Environment.envProp('colorMode', ...)` changes nothing when the key already exists, and a
//      `@StorageProp('colorMode')` with its own default creates the key; so the registration must run when the library module is loaded, before any component of any page is
//      built (emulator, system dark: with the registration inside a render, AppStorage 'colorMode' stayed at LIGHT). The component cannot run in Node, so the test reads its source.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/CYLLiquidGlassSystemMode.test.mjs
// [CN] 守护系统颜色模式何时登记到 AppStorage（CYLLiquidGlass.ets）。键已存在时 `Environment.envProp('colorMode', ...)` 什么也不改变，而带自己默认值的 `@StorageProp('colorMode')`
//      会创建该键；因此登记必须在库模块加载时执行，早于任何页面的任何组件构建（模拟器、系统深色：登记放在渲染中时，AppStorage 的 'colorMode' 停留在 LIGHT）。
//      组件不能在 Node 中运行，因此测试读取其源码。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/CYLLiquidGlassSystemMode.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const source = cylSourceCode(readFileSync(new URL('../src/main/ets/CYLLiquidGlass.ets', import.meta.url), 'utf8').replaceAll('\r\n', '\n'));

test('the registration also runs once when the module is loaded, after the class', () => {
  const end = source.indexOf('\n}\n', source.indexOf('export class CYLLiquidGlass'));
  assert.ok(end > 0, 'the class ends');
  assert.match(source.slice(end + 3), /^\s*CYLLiquidGlass\.trackSystemColorMode\(\);\s*$/m);
});

test('trackSystemColorMode returns whether envProp bound the key, not a flag it set itself', () => {
  const start = source.indexOf('static trackSystemColorMode()');
  const body = source.slice(start, source.indexOf('\n  }\n', start));
  assert.match(body, /const bound: boolean = Environment\.envProp<ColorMode>\('colorMode', ColorMode\.LIGHT\);/);
  assert.match(body, /return CYLLiquidGlass\.systemModeBound;/);
});

// [EN] Emulator, system dark at launch: AppStorage 'colorMode' was LIGHT although `Environment.envProp` reported the key bound, and the host configuration said dark. The library therefore writes the
//      mode of the host configuration itself, from the first component that appears and on every configuration update. [CN] 模拟器、启动时系统为深色：尽管 `Environment.envProp` 报告键已绑定、
//      宿主配置显示为深色，AppStorage 的 'colorMode' 仍为 LIGHT。因此库自己写入宿主配置的模式，从第一个出现的组件开始，并在每次配置更新时写入。
test('CYLLiquidGlass writes the host configuration mode into AppStorage and listens for updates', () => {
  assert.match(source, /static followHostColorMode\(context: Context \| undefined\): void/);
  assert.match(source, /AppStorage\.setOrCreate<number>\('colorMode', ColorMode\.DARK\)/);
  assert.match(source, /AppStorage\.setOrCreate<number>\('colorMode', ColorMode\.LIGHT\)/);
  assert.match(source, /onConfigurationUpdated\(config: Configuration\): void \{\s*CYLLiquidGlass\.storeSystemColorMode\(config\.colorMode\);/);
});

test('the tab bar and the animated item call followHostColorMode when they appear', () => {
  for (const file of ['../../cyltabbar/src/main/ets/CYLTabBarController.ets', '../src/main/ets/CYLAnimatedItemView.ets']) {
    const text = cylSourceCode(readFileSync(new URL(file, import.meta.url), 'utf8').replaceAll('\r\n', '\n'));
    const start = text.indexOf('aboutToAppear(): void {');
    assert.ok(start > 0, `${file} has aboutToAppear`);
    assert.match(text.slice(start, start + 1200), /CYLLiquidGlass\.followHostColorMode\(this\.getUIContext\(\)\.getHostContext\(\)\);/, file);
  }
});
