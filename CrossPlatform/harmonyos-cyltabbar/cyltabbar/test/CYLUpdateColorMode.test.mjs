// [EN] Guards `cyl_updateColorMode` (CYLTabBarController.ets): 0 records 'dark', 1 records 'light', every other value (undefined, COLOR_MODE_NOT_SET = -1) records '' so the
//      system mode decides; a wrong value must not pin a light bar on a dark system. The function runs against a stand-in AppStorage, cut from the source.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLUpdateColorMode.test.mjs
// [CN] 守护 `cyl_updateColorMode`（CYLTabBarController.ets）：0 记为 'dark'，1 记为 'light'，其他值（undefined、COLOR_MODE_NOT_SET = -1）记为 ''，由系统模式决定；
//      错误的值不得让深色系统上固定为浅色 TabBar。函数在从源码截取的 AppStorage 替身上运行。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLUpdateColorMode.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const source = cylSourceCode(readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8').replaceAll('\r\n', '\n'));
const start = source.indexOf('export function cyl_updateColorMode(');
assert.ok(start > 0, 'cyl_updateColorMode exists');
const text = source.slice(start, source.indexOf('\n}\n', start) + 3)
  .replace('export function cyl_updateColorMode(colorMode: number | undefined): void', 'function cyl_updateColorMode(colorMode)')
  .replace(/<string>/g, '');
const stored = new Map();
const AppStorage = { setOrCreate: (key, value) => stored.set(key, value) };
const CYLColorModeStorageKey = 'cyl_colorMode';
const update = new Function('AppStorage', 'CYLColorModeStorageKey', `${text}; return cyl_updateColorMode;`)(AppStorage, CYLColorModeStorageKey);

test('0 is dark and 1 is light', () => {
  update(0);
  assert.equal(stored.get('cyl_colorMode'), 'dark');
  update(1);
  assert.equal(stored.get('cyl_colorMode'), 'light');
});

test('undefined and COLOR_MODE_NOT_SET (-1) leave the host mode unset, so the system decides', () => {
  update(0);
  update(undefined);
  assert.equal(stored.get('cyl_colorMode'), '');
  update(0);
  update(-1);
  assert.equal(stored.get('cyl_colorMode'), '');
});
