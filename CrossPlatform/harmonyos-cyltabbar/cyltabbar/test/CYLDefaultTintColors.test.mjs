// [EN] Unit tests of the library default tab colors (CYLDefaultTintColors.ets, Android `defaultTintColors`): unset `tintColor` / `unselectedColor` resolve per bar style and
//      color mode, and every unselected default reads on its bar. Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLDefaultTintColors.test.mjs
// [CN] 库默认 Tab 颜色（CYLDefaultTintColors.ets，对应 Android `defaultTintColors`）的单元测试：未设置的 `tintColor` / `unselectedColor` 按 TabBar 样式与颜色模式解析，
//      且每个未选中默认色在其 TabBar 上都清晰可读。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { cylDefaultTintColors } = await import('../src/main/ets/CYLDefaultTintColors.ts');
const DEFAULT = 0, FLAT = 2, GLASS = 3;

test('Classic and FlatDesign: systemBlue selected, systemGray unselected, in both modes', () => {
  for (const style of [DEFAULT, FLAT]) {
    for (const dark of [false, true]) {
      assert.deepEqual(cylDefaultTintColors(style, dark), { selected: '#007AFF', unselected: '#8E8E93' });
    }
  }
});

test('Liquid Glass: blue per mode, label color light on dark glass and dark on light glass', () => {
  assert.deepEqual(cylDefaultTintColors(GLASS, true), { selected: '#0091FF', unselected: '#EBEBF5' });
  assert.deepEqual(cylDefaultTintColors(GLASS, false), { selected: '#0088FF', unselected: '#1C1C1E' });
});

function luminance(hex) {
  const c = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255)
    .map((v) => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
  return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
}
function contrast(a, b) {
  const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (hi + 0.05) / (lo + 0.05);
}

test('an unselected default reads on its bar: 4.5:1 on dark bars and on glass, 3:1 on the light classic bar', () => {
  assert.ok(contrast(cylDefaultTintColors(DEFAULT, true).unselected, '#1C1C1E') >= 4.5);
  assert.ok(contrast(cylDefaultTintColors(FLAT, true).unselected, '#1C1C1E') >= 4.5);
  assert.ok(contrast(cylDefaultTintColors(GLASS, true).unselected, '#1C1C1E') >= 4.5);
  assert.ok(contrast(cylDefaultTintColors(GLASS, false).unselected, '#F8F8F8') >= 4.5);
  assert.ok(contrast(cylDefaultTintColors(DEFAULT, false).unselected, '#F8F8F8') >= 3);
});
