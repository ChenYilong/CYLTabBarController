// [EN] Unit tests of CYLLiquidGlassTint.ts (the Liquid Glass capsule tint). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLLiquidGlassTint.ts（液态玻璃胶囊的着色）的单元测试。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { cylGlassCapsuleTint } = await import('../src/main/ets/CYLLiquidGlassTint.ts');

// [EN] The two colours the modifier paints at 823866d76 (`this.barTintColor ?? (this.dark ? '#C21C1C1E' : '#DBFAFAFC')`): the default mode keeps them. [CN] 修饰器在 823866d76 绘制的两个颜色：默认模式保持不变。
const BASE_LIGHT = '#DBFAFAFC';
const BASE_DARK = '#C21C1C1E';

test('the default mode keeps the modifier default, light and dark: no tint is chosen', () => {
  assert.equal(cylGlassCapsuleTint(false, false, false), undefined);
  assert.equal(cylGlassCapsuleTint(true, false, false), undefined);
});

test('with the option a light capsule is clearer than the default colour, and the same hue', () => {
  const tint = cylGlassCapsuleTint(false, true, false);
  assert.match(tint, /^#[0-9A-F]{8}$/);
  assert.ok(parseInt(tint.slice(1, 3), 16) < parseInt(BASE_LIGHT.slice(1, 3), 16), tint);
  assert.equal(tint.slice(3), '#FAFAFC'.slice(1));
  assert.notEqual(tint, BASE_LIGHT);
});

test('with the option a dark capsule is exactly the default dark colour (dark mode is unchanged)', () => {
  assert.equal(cylGlassCapsuleTint(true, true, false), BASE_DARK);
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
