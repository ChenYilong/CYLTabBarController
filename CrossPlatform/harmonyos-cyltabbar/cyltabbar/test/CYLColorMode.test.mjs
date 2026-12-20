// [EN] Guards how the iOS color getters (CYLColor.ets) decide dark or light: the same resolver as the bar (`CYLLiquidGlass.isDark()`: the host color mode, else the
//      system mode), not the host key alone, so a host that never sets a mode gets dark values in a dark system. CYLColor is an ArkTS file, so the test reads its source.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLColorMode.test.mjs
// [CN] 守护 iOS 颜色获取器（CYLColor.ets）判断深色或浅色的方式：与 TabBar 相同的解析器（`CYLLiquidGlass.isDark()`：宿主颜色模式，否则系统模式），而不是只看宿主键，
//      因此从不设置模式的宿主在深色系统中得到深色的值。CYLColor 是 ArkTS 文件，测试读取其源码。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLColorMode.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const source = cylSourceCode(readFileSync(new URL('../src/main/ets/CYLColor.ets', import.meta.url), 'utf8').replaceAll('\r\n', '\n'));
const start = source.indexOf('function cylIsDark()');
assert.ok(start >= 0, 'cylIsDark exists');
const body = source.slice(start, source.indexOf('\n}\n', start));

test('cylIsDark is the return statement of CYLLiquidGlass.isDark() (host mode, else system mode)', () => {
  const inner = body.slice(body.indexOf('{') + 1).trim();
  assert.equal(inner, 'return CYLLiquidGlass.isDark();');
});

test('every getter and method of CYLColor decides through cylPick or cylIsDark, none reads a storage key', () => {
  const cls = source.slice(source.indexOf('export class CYLColor'));
  assert.doesNotMatch(cls, /AppStorage|cyl_colorMode|colorMode/);
  const getters = [...cls.matchAll(/static get (cyl_\w+)\(\): string \{([^}]*)\}/g)].filter((m) => m[1] !== 'cyl_randomColor');
  assert.ok(getters.length > 20, 'the color getters are found');
  for (const [, name, inner] of getters) {
    assert.match(inner, /cylPick\(|return '#[0-9A-F]{6,8}';/, `${name} picks through cylPick or is a fixed color`);
  }
  assert.match(cls, /cyl_colorWithLightColorDarkColor\(light: ResourceColor, dark: ResourceColor\): ResourceColor \{\s*return cylIsDark\(\) \? dark : light;/);
  const pick = source.slice(source.indexOf('function cylPick('), source.indexOf('export class CYLColor'));
  assert.match(pick, /return cylIsDark\(\) \? dark : light;/);
});

test('cylIsDark does not read the host key alone', () => {
  assert.doesNotMatch(body, /AppStorage\.get<string>\('cyl_colorMode'\) === 'dark'/);
});
