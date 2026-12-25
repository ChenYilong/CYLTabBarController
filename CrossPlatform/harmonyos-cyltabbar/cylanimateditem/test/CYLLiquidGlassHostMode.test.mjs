// [EN] Runs the real code of CYLLiquidGlass.ets (types stripped, ArkUI globals faked) to check the host color mode follow: no context writes and registers nothing, a second call does not register a
//      second listener, and the library's key 'cyl_systemColorMode' follows the host configuration also while the app sets `cyl_colorMode` ('dark' / 'light'), so the system mode is there as soon as the app unsets it.
//      'colorMode' belongs to the app and to ArkUI: the library reads it only until the host mode is known, and never writes it.
//      Measured on the Windows x86_64 emulator (OpenHarmony API 21) for the device behavior; this test checks the logic only.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/CYLLiquidGlassHostMode.test.mjs
// [CN] 运行 CYLLiquidGlass.ets 的真实代码（去掉类型，伪造 ArkUI 全局对象），检查宿主颜色模式的跟随：不传 context 时不写入也不登记，第二次调用不会登记第二个监听器，
//      应用设置了 `cyl_colorMode`（'dark' / 'light'）时，库自己的键 'cyl_systemColorMode' 仍跟随宿主配置，因此应用取消设置后系统模式立即可用。
//      'colorMode' 属于应用与 ArkUI：库只在得知宿主模式之前读取它，从不写入。
//      设备上的行为在 Windows x86_64 模拟器（OpenHarmony API 21）上测得；本测试只检查逻辑。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/CYLLiquidGlassHostMode.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import vm from 'node:vm';

const text = readFileSync(new URL('../src/main/ets/CYLLiquidGlass.ets', import.meta.url), 'utf8').replaceAll('\r\n', '\n');
const code = stripTypeScriptTypes(text.replace(/^import .*$/m, '').replace('export class CYLLiquidGlass', 'class CYLLiquidGlass'), { mode: 'strip' });

// [EN] A fresh module instance with fake ArkUI globals; `registrations` counts `on('environment', ...)` calls. [CN] 带伪造 ArkUI 全局对象的全新模块实例；`registrations` 统计 `on('environment', ...)` 的调用次数。
function load(systemMode = 0, preset = []) {
  const store = new Map(preset);
  const env = { envCalls: 0 };
  const sandbox = {
    ColorMode: { LIGHT: 0, DARK: 1 },
    AppStorage: {
      get: (k) => store.get(k),
      setOrCreate: (k, v) => { store.set(k, v); },
    },
    Environment: { envProp: (key) => { env.envCalls += 1; return !store.has(key); } },
  };
  const registrations = [];
  const context = {
    config: { colorMode: systemMode },
    getApplicationContext: () => ({ on: (kind, callback) => { registrations.push({ kind, callback }); return registrations.length; } }),
  };
  const lib = vm.runInNewContext(`${code}\n;CYLLiquidGlass`, sandbox);
  return { lib, store, env, registrations, context };
}

test('without a context nothing is written and no listener is registered (the old behavior)', () => {
  const { lib, store, env, registrations } = load(0);
  assert.equal(env.envCalls, 1, 'the module-level call registers envProp before any explicit call');
  assert.equal(lib.trackSystemColorMode(), true);
  assert.equal(lib.trackSystemColorMode(undefined), true);
  assert.equal(store.has('cyl_systemColorMode'), false);
  assert.equal(store.has('colorMode'), false);
  assert.equal(registrations.length, 0);
  assert.equal(env.envCalls, 1, 'envProp once, at module load');
});

test('a context writes the host mode on every call and registers one listener, however often it is passed', () => {
  const { lib, store, registrations, context } = load(0);
  lib.trackSystemColorMode(context);
  assert.equal(store.get('cyl_systemColorMode'), 1, 'host config 0 (dark) is the ArkUI ColorMode DARK');
  assert.equal(registrations.length, 1);
  context.config.colorMode = 1;
  lib.trackSystemColorMode(context);
  assert.equal(store.get('cyl_systemColorMode'), 0, 'the second call writes the new light mode (not only the first call)');
  context.config.colorMode = 0;
  lib.trackSystemColorMode(context);
  assert.equal(store.get('cyl_systemColorMode'), 1, 'and the dark mode again');
  assert.equal(registrations.length, 1);
  assert.equal(registrations[0].kind, 'environment');
});

test('a second controller or item with a second context object still registers once', () => {
  const { lib, registrations, context } = load(1);
  const other = { config: { colorMode: 1 }, getApplicationContext: context.getApplicationContext };
  lib.trackSystemColorMode(context);
  lib.trackSystemColorMode(other);
  assert.equal(registrations.length, 1);
});

test('a failed registration is retried by the next call, a success never repeats', () => {
  const { lib, context } = load(1);
  let calls = 0;
  const flaky = { config: { colorMode: 1 }, getApplicationContext: () => ({ on: () => { calls += 1; if (calls === 1) { throw new Error('no'); } return 1; } }) };
  lib.trackSystemColorMode(flaky);
  lib.trackSystemColorMode(flaky);
  lib.trackSystemColorMode(flaky);
  assert.equal(calls, 2);
  lib.trackSystemColorMode(context);
});

test('the system mode follows the host configuration while the app sets its own mode, and it decides as soon as the app unsets it', () => {
  const { lib, store, registrations, context } = load(0);
  store.set('cyl_colorMode', 'light');
  lib.trackSystemColorMode(context);
  assert.equal(store.get('cyl_systemColorMode'), 1, 'dark system, app light: the call stores DARK');
  assert.equal(lib.isDark(), false, 'the mode of the app wins');
  store.set('cyl_colorMode', '');
  assert.equal(lib.isDark(), true, 'unset: dark at once, without another call or update');
  store.set('cyl_colorMode', 'dark');
  registrations[0].callback.onConfigurationUpdated({ colorMode: 1 });
  assert.equal(store.get('cyl_systemColorMode'), 0, 'the system switches while the app is dark: the listener stores LIGHT');
  assert.equal(lib.isDark(), true, 'the mode of the app wins');
  store.delete('cyl_colorMode');
  assert.equal(lib.isDark(), false, 'undefined counts as unset');
  registrations[0].callback.onConfigurationUpdated({ colorMode: -1 });
  registrations[0].callback.onConfigurationUpdated({ colorMode: undefined });
  assert.equal(store.get('cyl_systemColorMode'), 0, 'other values change nothing (LIGHT stays)');
  store.set('cyl_systemColorMode', 1);
  for (const other of [-1, undefined, 2, null]) {
    registrations[0].callback.onConfigurationUpdated({ colorMode: other });
    assert.equal(store.get('cyl_systemColorMode'), 1, `config ${other} leaves DARK as it was`);
  }
});

// [EN] `Environment.envProp` answers false when the key already exists (another module created 'colorMode' first). The no-argument call still returns true on every call, as before the context parameter;
//      the call with a context returns true as well (the same flag). [CN] 键已存在（别的模块先创建了 'colorMode'）时 `Environment.envProp` 回答 false。不带参数的调用仍每次返回 true，与加入 context 参数之前一致；
//      带 context 的调用同样返回 true（同一个标志）。
test('trackSystemColorMode() returns true on every call even when envProp answered false because the key existed', () => {
  const { lib, env, context } = load(0, [['colorMode', 0]]);
  assert.equal(env.envCalls, 1);
  assert.equal(lib.trackSystemColorMode(), true);
  assert.equal(lib.trackSystemColorMode(), true);
  assert.equal(lib.trackSystemColorMode(undefined), true);
  assert.equal(lib.trackSystemColorMode(context), true);
  assert.equal(env.envCalls, 1, 'envProp is called once only');
});

test("a 'colorMode' of the app stays as it is, whatever the host configuration says, and does not decide once the host mode is known", () => {
  for (const preset of [0, 1, 2, 'dark']) {
    const { lib, store, registrations, context } = load(0, [['colorMode', preset]]);
    lib.trackSystemColorMode(context);
    assert.equal(store.get('colorMode'), preset);
    assert.equal(lib.isDark(), true, 'the host configuration is dark');
    registrations[0].callback.onConfigurationUpdated({ colorMode: 1 });
    assert.equal(store.get('colorMode'), preset, 'after an update');
    assert.equal(lib.isDark(), false, 'the host configuration is light');
  }
});

test("the order of the reader: cyl_colorMode, then the host mode, then 'colorMode' until the host mode is known", () => {
  const { lib, store } = load(0, [['colorMode', 1]]);
  assert.equal(lib.isDark(), true, "only 'colorMode': dark, as before");
  store.set('cyl_systemColorMode', -1);
  assert.equal(lib.isDark(), true, 'the default of the bindings, -1, is not a mode');
  store.set('cyl_systemColorMode', 0);
  assert.equal(lib.isDark(), false, 'the host mode is light');
  store.set('cyl_colorMode', 'dark');
  assert.equal(lib.isDark(), true, 'the app says dark');
});

test('the animated item reads in the same order: the host mode, then colorMode', () => {
  const view = readFileSync(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  assert.match(view, /const host: number = AppStorage\.get<number>\('cyl_systemColorMode'\) \?\? this\.cylHostColorMode;\s*const live: number \| undefined = host >= 0 \? host : AppStorage\.get<number>\('colorMode'\);/);
});

// [EN] The key is no public name, so it is written as text in both packages; a difference would split the bar from the items in it. [CN] 该键不是公开名称，因此在两个包中都以文本写出；若两处不同，TabBar 与其中的条目会不一致。
test('the tab bar and the animated item bind the key that the library writes', () => {
  const read = (path) => readFileSync(new URL(path, import.meta.url), 'utf8');
  const written = [...text.matchAll(/setOrCreate<number>\('(\w+)'/g)].map((match) => match[1]);
  assert.deepEqual(written, ['cyl_systemColorMode', 'cyl_systemColorMode']);
  for (const path of ['../../cyltabbar/src/main/ets/CYLTabBarController.ets', '../src/main/ets/CYLAnimatedItemView.ets']) {
    const bound = [...read(path).matchAll(/@StorageProp\('(\w+)'\)[^\n]*private cylHostColorMode: number = -1;/g)].map((match) => match[1]);
    assert.deepEqual(bound, ['cyl_systemColorMode'], path);
    assert.doesNotMatch(read(path), /setOrCreate(<\w+>)?\('colorMode'/, path);
  }
});
