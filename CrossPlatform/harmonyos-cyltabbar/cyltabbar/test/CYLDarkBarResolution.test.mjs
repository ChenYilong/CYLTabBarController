// [EN] Guards how the tab bar decides dark or light (`cylIsDarkBar` in CYLTabBarController.ets): the skin style first, then the color mode the host set
//      (`cyl_colorMode`), else the system mode through `CYLLiquidGlass.resolveDark`, the resolver cylanimateditem uses: the mode of the host configuration, or 'colorMode' until it is known. The component cannot run in Node,
//      so the test reads its source. Unset must stay unset: the `@StorageProp('cyl_colorMode')` default must be empty, or the controller itself writes 'light'
//      into AppStorage and hides the system mode.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLDarkBarResolution.test.mjs
// [CN] 守护 TabBar 判断深色或浅色的方式（CYLTabBarController.ets 的 `cylIsDarkBar`）：先看皮肤样式，再看宿主设置的颜色模式（`cyl_colorMode`），
//      否则经 `CYLLiquidGlass.resolveDark`（cylanimateditem 使用的同一解析器）取系统模式：宿主配置的模式，得知之前取 'colorMode'。组件不能在 Node 中运行，因此测试读取其源码。
//      未设置必须保持未设置：`@StorageProp('cyl_colorMode')` 的默认值必须为空，否则控制器自己会向 AppStorage 写入 'light'，遮住系统模式。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLDarkBarResolution.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const source = cylSourceCode(readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8').replaceAll('\r\n', '\n'));
const start = source.indexOf('private cylIsDarkBar(');
assert.ok(start > 0, 'cylIsDarkBar exists');
const body = source.slice(start, source.indexOf('\n  }\n', start));

test('an unset host color mode is empty, not light, so the system mode can decide', () => {
  assert.match(source, /@StorageProp\('cyl_colorMode'\) private colorMode: string = '';/);
});

test('cylIsDarkBar is exactly: skin dark, skin light, then the resolver as the return statement', () => {
  const code = body.replace(/\/\/[^\n]*/g, '').replace(/\s+/g, ' ').trim();
  assert.equal(code, "private cylIsDarkBar(): boolean { const style = this.cylSkinStyle(); if (style === 'dark') { return true; } if (style === 'light') { return false; } return CYLLiquidGlass.resolveDark(this.colorMode, this.cylHostColorMode >= 0 ? this.cylHostColorMode : this.cylSystemColorMode);");
});

test('cylIsDarkBar resolves through CYLLiquidGlass.resolveDark(host mode, system mode), in that order', () => {
  assert.match(body, /CYLLiquidGlass\.resolveDark\(this\.colorMode, this\.cylHostColorMode >= 0 \? this\.cylHostColorMode : this\.cylSystemColorMode\)/);
  assert.match(source, /@StorageProp\('cyl_systemColorMode'\) private cylHostColorMode: number = -1;/, '-1: not known yet');
  assert.match(source, /@StorageProp\('colorMode'\) private cylSystemColorMode: number = /);
});

test('the system mode is read through the reactive field, so a system switch repaints the bar', () => {
  assert.doesNotMatch(body, /AppStorage\.get/);
  assert.match(body, /this\.cylHostColorMode/);
});

test('the system mode is registered before the controller creates its own colorMode binding', () => {
  const track = source.indexOf('CYLLiquidGlass.trackSystemColorMode()');
  const binding = source.indexOf("@StorageProp('colorMode')");
  assert.ok(track > 0 && binding > 0, 'both exist');
  assert.ok(track < binding, 'the registration comes first: a binding created first would pin the key to light');
  assert.match(source.slice(Math.max(0, track - 80), track), /private cylSystemModeTracked: boolean = $/);
});

test('the skin style is checked before the color mode, dark and light', () => {
  const dark = body.indexOf("style === 'dark'");
  const light = body.indexOf("style === 'light'");
  const resolve = body.indexOf('CYLLiquidGlass.resolveDark(');
  assert.ok(dark >= 0 && light > dark && resolve > light);
});
