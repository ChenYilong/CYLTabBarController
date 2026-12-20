// [EN] Runs the real code of CYLLiquidGlass.ets (types stripped, ArkUI globals faked) to check the host color mode follow: no context writes and registers nothing, a second call does not register a
//      second listener, a set `cyl_colorMode` ('dark' / 'light') keeps 'colorMode' as it was (also in the listener, read at the moment of each write), and unset again the next write stores the system mode.
//      Measured on the Windows x86_64 emulator (OpenHarmony API 21) for the device behavior; this test checks the logic only.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/CYLLiquidGlassHostMode.test.mjs
// [CN] 运行 CYLLiquidGlass.ets 的真实代码（去掉类型，伪造 ArkUI 全局对象），检查宿主颜色模式的跟随：不传 context 时不写入也不登记，第二次调用不会登记第二个监听器，
//      已设置的 `cyl_colorMode`（'dark' / 'light'）使 'colorMode' 保持原值（监听器中也是，每次写入时读取），取消设置后下一次写入存入系统模式。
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
  assert.equal(store.has('colorMode'), false);
  assert.equal(registrations.length, 0);
  assert.equal(env.envCalls, 1, 'envProp once, at module load');
});

test('a context writes the host mode on every call and registers one listener, however often it is passed', () => {
  const { lib, store, registrations, context } = load(0);
  lib.trackSystemColorMode(context);
  assert.equal(store.get('colorMode'), 1, 'host config 0 (dark) is the ArkUI ColorMode DARK');
  assert.equal(registrations.length, 1);
  context.config.colorMode = 1;
  lib.trackSystemColorMode(context);
  assert.equal(store.get('colorMode'), 0, 'the second call writes the new light mode (not only the first call)');
  context.config.colorMode = 0;
  lib.trackSystemColorMode(context);
  assert.equal(store.get('colorMode'), 1, 'and the dark mode again');
  assert.equal(registrations.length, 1);
  assert.equal(registrations[0].kind, 'environment');
  // [EN] A call after the host mode was unset again writes; while it is set, it does not. [CN] 宿主模式再次取消设置后的调用会写入；设置期间不写入。
  store.set('cyl_colorMode', 'light');
  context.config.colorMode = 1;
  lib.trackSystemColorMode(context);
  assert.equal(store.get('colorMode'), 1, 'host mode set: untouched');
  store.set('cyl_colorMode', '');
  lib.trackSystemColorMode(context);
  assert.equal(store.get('colorMode'), 0, 'host mode unset: the call writes the light config');
  assert.equal(registrations.length, 1);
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

test('a set cyl_colorMode keeps colorMode as it was, on a call and in the listener; unset again, the next write stores the system mode', () => {
  const { lib, store, registrations, context } = load(0);
  store.set('colorMode', 0);
  store.set('cyl_colorMode', 'light');
  lib.trackSystemColorMode(context);
  assert.equal(store.get('colorMode'), 0, 'dark system, host light: untouched');
  registrations[0].callback.onConfigurationUpdated({ colorMode: 0 });
  assert.equal(store.get('colorMode'), 0, 'the listener reads the key at that moment');
  store.set('colorMode', 1);
  store.set('cyl_colorMode', 'dark');
  registrations[0].callback.onConfigurationUpdated({ colorMode: 1 });
  assert.equal(store.get('colorMode'), 1, 'host dark in a light system: the stored DARK stays (a guard without its dark half would write LIGHT)');
  store.set('colorMode', 0);
  store.set('cyl_colorMode', '');
  registrations[0].callback.onConfigurationUpdated({ colorMode: 0 });
  assert.equal(store.get('colorMode'), 1, 'unset again: the update writes DARK');
  store.delete('cyl_colorMode');
  registrations[0].callback.onConfigurationUpdated({ colorMode: 1 });
  assert.equal(store.get('colorMode'), 0, 'undefined counts as unset');
  registrations[0].callback.onConfigurationUpdated({ colorMode: -1 });
  registrations[0].callback.onConfigurationUpdated({ colorMode: undefined });
  assert.equal(store.get('colorMode'), 0, 'other values change nothing (LIGHT stays)');
  store.set('colorMode', 1);
  for (const other of [-1, undefined, 2, null]) {
    registrations[0].callback.onConfigurationUpdated({ colorMode: other });
    assert.equal(store.get('colorMode'), 1, `config ${other} leaves DARK as it was`);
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
