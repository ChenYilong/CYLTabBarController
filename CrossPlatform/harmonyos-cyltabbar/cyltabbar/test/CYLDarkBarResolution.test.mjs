// [EN] Guards how the tab bar decides dark or light (`cylIsDarkBar` in CYLTabBarController.ets): the skin style first, then the color mode the host set
//      (`cyl_colorMode`), else the system mode through `CYLLiquidGlass.resolveDark`, the resolver cylanimateditem uses. The component cannot run in Node,
//      so the test reads its source. Unset must stay unset: the `@StorageProp('cyl_colorMode')` default must be empty, or the controller itself writes 'light'
//      into AppStorage and hides the system mode.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLDarkBarResolution.test.mjs
// [CN] 守护 TabBar 判断深色或浅色的方式（CYLTabBarController.ets 的 `cylIsDarkBar`）：先看皮肤样式，再看宿主设置的颜色模式（`cyl_colorMode`），
//      否则经 `CYLLiquidGlass.resolveDark`（cylanimateditem 使用的同一解析器）取系统模式。组件不能在 Node 中运行，因此测试读取其源码。
//      未设置必须保持未设置：`@StorageProp('cyl_colorMode')` 的默认值必须为空，否则控制器自己会向 AppStorage 写入 'light'，遮住系统模式。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const source = cylSourceCode(readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8'));
const start = source.indexOf('private cylIsDarkBar(');
assert.ok(start > 0, 'cylIsDarkBar exists');
const body = source.slice(start, source.indexOf('\n  }\n', start));

test('an unset host color mode is empty, not light, so the system mode can decide', () => {
  assert.match(source, /@StorageProp\('cyl_colorMode'\) private colorMode: string = '';/);
});

test('cylIsDarkBar resolves through CYLLiquidGlass.resolveDark with the system mode', () => {
  assert.match(body, /CYLLiquidGlass\.resolveDark\(/);
  assert.match(body, /CYLLiquidGlass\.trackSystemColorMode\(\)/);
  assert.match(source, /@StorageProp\('colorMode'\) private cylSystemColorMode: number = /);
});

test('the skin style still decides first', () => {
  assert.match(body, /style === 'dark'/);
  assert.match(body, /style === 'light'/);
});
