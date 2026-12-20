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
