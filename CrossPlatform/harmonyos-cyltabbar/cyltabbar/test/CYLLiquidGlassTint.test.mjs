// [EN] Unit tests of CYLLiquidGlassTint.ts (the Liquid Glass capsule tint). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLLiquidGlassTint.ts（液态玻璃胶囊的着色）的单元测试。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import './cyl-ts-import.mjs';

const { cylGlassCapsuleTint } = await import('../src/main/ets/CYLLiquidGlassTint.ts');

// [EN] The two defaults are read from the modifier source, so "unchanged" rests on the real values. [CN] 两个默认值取自修饰器源码，「不变」以真实数值为依据。
const modifier = readFileSync(new URL('../src/main/ets/CYLLiquidGlass.ets', import.meta.url), 'utf8');
const defaults = /this\.barTintColor \?\? \(this\.dark \? '(#[0-9A-F]{8})' : '(#[0-9A-F]{8})'\)/.exec(modifier);
test('the modifier source holds the two default colours the tint is measured against', () => {
  assert.ok(defaults, 'default colour expression not found in CYLLiquidGlass.ets');
});
const BASE_DARK = defaults?.[1];
const BASE_LIGHT = defaults?.[2];
const alpha = (c) => parseInt(c.slice(1, 3), 16);

test('the default mode keeps the modifier default, light and dark: no tint is chosen', () => {
  assert.equal(cylGlassCapsuleTint(false, false, false), undefined);
  assert.equal(cylGlassCapsuleTint(true, false, false), undefined);
});

test('with the option a light capsule is clearer than the default colour, with the same hue', () => {
  const tint = cylGlassCapsuleTint(false, true, false);
  assert.match(tint, /^#[0-9A-F]{8}$/);
  assert.ok(alpha(tint) < alpha(BASE_LIGHT), tint);
  assert.equal(tint.slice(3), BASE_LIGHT.slice(3));
  assert.notEqual(tint, BASE_LIGHT);
});

test('the light option alpha stays in a band: clearer than the default, never near-transparent', () => {
  const a = alpha(cylGlassCapsuleTint(false, true, false));
  assert.ok(a >= 0xC0 && a <= 0xD0, `alpha ${a.toString(16)} outside 0xC0..0xD0`);
});

test('with the option a dark capsule keeps the modifier default (no tint is chosen)', () => {
  assert.equal(cylGlassCapsuleTint(true, true, false), undefined);
  assert.match(BASE_DARK, /^#[0-9A-F]{8}$/);
});

test('an app tint wins everywhere: no tint is chosen in either mode, with or without the option', () => {
  for (const dark of [false, true]) {
    for (const under of [false, true]) {
      assert.equal(cylGlassCapsuleTint(dark, under, true), undefined);
    }
  }
});

test('the option follows the light and dark input: the two colours differ only by mode', () => {
  assert.notEqual(cylGlassCapsuleTint(false, true, false), cylGlassCapsuleTint(true, true, false));
});
