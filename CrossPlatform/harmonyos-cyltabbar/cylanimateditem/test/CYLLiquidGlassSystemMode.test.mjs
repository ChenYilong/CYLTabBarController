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

// [EN] The no-argument call keeps its old meaning: true on every call after the first, whatever `Environment.envProp` answered (it answers false when another module created the key first). The
//      behavior is checked by running the code in CYLLiquidGlassHostMode.test.mjs; this guard pins the source: the return is the flag the class sets itself, and no second flag exists.
// [CN] 不带参数的调用保持旧含义：首次之后每次都返回 true，无论 `Environment.envProp` 回答什么（别的模块先创建了该键时它回答 false）。行为由 CYLLiquidGlassHostMode.test.mjs 运行代码来检查；
//      本守护固定源码：返回的是类自己设置的标志，不存在第二个标志。
test('trackSystemColorMode returns the flag the class sets itself, not what envProp answered', () => {
  const start = source.indexOf('static trackSystemColorMode(');
  const body = source.slice(start, source.indexOf('\n  }\n', start));
  assert.match(body, /return CYLLiquidGlass\.systemModeTracked;/);
  assert.doesNotMatch(source, /systemModeBound/);
});

// [EN] Emulator, system dark at launch: AppStorage 'colorMode' was LIGHT although `Environment.envProp` reported the key bound, and the host configuration said dark. The library therefore writes the
//      mode of the host configuration itself, from the first component that appears and on every configuration update. [CN] 模拟器、启动时系统为深色：尽管 `Environment.envProp` 报告键已绑定、
//      宿主配置显示为深色，AppStorage 的 'colorMode' 仍为 LIGHT。因此库自己写入宿主配置的模式，从第一个出现的组件开始，并在每次配置更新时写入。
test('CYLLiquidGlass writes the host configuration mode into AppStorage and listens for updates', () => {
  assert.match(source, /static trackSystemColorMode\(context\?: Context\): boolean/);
  assert.match(source, /AppStorage\.setOrCreate<number>\('colorMode', ColorMode\.DARK\)/);
  assert.match(source, /AppStorage\.setOrCreate<number>\('colorMode', ColorMode\.LIGHT\)/);
  assert.match(source, /onConfigurationUpdated\(config: Configuration\): void \{\s*cylStoreSystemColorMode\(config\.colorMode\);/);
});

// [EN] No new exported name: the follow and store steps are module-private functions, and nothing of the class besides trackSystemColorMode(context?) is new. [CN] 没有新的导出名称：
//      跟随与写入两步是模块私有函数，类中除 trackSystemColorMode(context?) 外没有新增成员。
test('the class has exactly these static members, so no new one (the follow and store steps are module-private functions)', () => {
  const classStart = source.indexOf('export class CYLLiquidGlass');
  const classBody = source.slice(classStart, source.indexOf('\n}\n', classStart));
  const statics = [...classBody.matchAll(/^ {2}(?:private |public )?static (?:readonly )?(\w+)/gm)].map((m) => m[1]);
  assert.deepEqual(statics, ['BLUR_RADIUS', 'GLASS_TINT_ALPHA', 'BLUR_SATURATION', 'LIGHT_BRIGHTNESS', 'DARK_BRIGHTNESS', 'RIM_WIDTH', 'trackSystemColorMode', 'systemModeTracked', 'resolveDark', 'isDark', 'rimEdgeColors', 'sheenColors', 'activeOverride', 'isActive']);
  assert.match(source, /^function cylFollowHostColorMode\(context: Context\): void/m);
  assert.match(source, /^function cylStoreSystemColorMode\(mode: number \| undefined\): void/m);
  assert.doesNotMatch(source, /^export (function|const|let)/m);
});

// [EN] A host-set cyl_colorMode wins: the write reads the key at the moment of each write (the listener too), never once. [CN] 宿主设置的 cyl_colorMode 优先：每次写入的当下读取该键（监听器也是），不是只读一次。
test('the write is skipped while cyl_colorMode is dark or light, read at the moment of the write', () => {
  const start = source.indexOf('function cylStoreSystemColorMode');
  const body = source.slice(start, source.indexOf('\n}\n', start));
  assert.match(body, /const host: string \| undefined = AppStorage\.get<string>\('cyl_colorMode'\);/);
  assert.match(body, /if \(host === 'dark' \|\| host === 'light'\) \{\s*return;\s*\}/);
  assert.ok(body.indexOf("AppStorage.get<string>('cyl_colorMode')") < body.indexOf('AppStorage.setOrCreate'), 'read before write');
  const listener = source.slice(source.indexOf('const CYL_COLOR_MODE_LISTENER'));
  assert.doesNotMatch(listener, /cyl_colorMode/, 'the listener goes through the one writer');
});

test('the environment listener is registered once, only after the registration succeeded', () => {
  const start = source.indexOf('function cylFollowHostColorMode');
  const body = source.slice(start, source.indexOf('\n}\n', start));
  assert.equal(body.split("on('environment'").length - 1, 1);
  assert.match(body, /if \(!cylHostColorModeListening\) \{\s*context\.getApplicationContext\(\)\.on\('environment', CYL_COLOR_MODE_LISTENER\);\s*cylHostColorModeListening = true;/);
  const raw = readFileSync(new URL('../src/main/ets/CYLLiquidGlass.ets', import.meta.url), 'utf8');
  assert.match(raw, /lives for the\s+\*\s+whole app \(it is never removed\)/);
  assert.match(raw, /从不移除/);
  assert.doesNotMatch(source, /\.off\('environment'/);
});

test('the doc says where it was measured', () => {
  const raw = readFileSync(new URL('../src/main/ets/CYLLiquidGlass.ets', import.meta.url), 'utf8');
  assert.match(raw, /Windows x86_64 emulator \(OpenHarmony API 21, not on a real device\)/);
  assert.match(raw, /Windows x86_64 模拟器（OpenHarmony API 21，未在真机上）/);
});

test('the tab bar and the animated item pass their host context to trackSystemColorMode in aboutToAppear, once', () => {
  for (const file of ['../../cyltabbar/src/main/ets/CYLTabBarController.ets', '../src/main/ets/CYLAnimatedItemView.ets']) {
    const text = cylSourceCode(readFileSync(new URL(file, import.meta.url), 'utf8').replaceAll('\r\n', '\n'));
    const start = text.indexOf('aboutToAppear(): void {');
    assert.ok(start > 0, `${file} has aboutToAppear`);
    const body = text.slice(start, text.indexOf('\n  }\n', start));
    assert.equal(body.split('CYLLiquidGlass.trackSystemColorMode(').length - 1 <= 1, true, `${file}: one call`);
    assert.match(body, /CYLLiquidGlass\.trackSystemColorMode\(this\.getUIContext\(\)\.getHostContext\(\)\);/, file);
    assert.doesNotMatch(text, /followHostColorMode/, file);
  }
});
