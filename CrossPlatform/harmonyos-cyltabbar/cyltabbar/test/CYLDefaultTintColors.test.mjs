// [EN] Unit tests of the library default tab colors (CYLDefaultTintColors.ts, Android `defaultTintColors`) and of their use by the controller: unset `tintColor` /
//      `unselectedColor` (the empty-string default) resolve per bar style and color mode, an explicit value wins, and every title, icon and badge reader goes through the two
//      resolver methods. The contrast numbers are measured on the opaque bar colors #1C1C1E and #F8F8F8 / #F9F9F9, not on the translucent glass fill.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLDefaultTintColors.test.mjs
// [CN] 库默认 Tab 颜色（CYLDefaultTintColors.ts，对应 Android `defaultTintColors`）及其在控制器中的使用的单元测试：未设置的 `tintColor` / `unselectedColor`（默认为空字符串）
//      按 TabBar 样式与颜色模式解析，明确设置的值优先，所有标题、图标与角标的读取都经过这两个解析方法。对比度数值按不透明的 TabBar 颜色 #1C1C1E 与 #F8F8F8 / #F9F9F9 测得，
//      不是半透明的玻璃填充。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLDefaultTintColors.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import './cyl-ts-import.mjs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const { cylDefaultTintColors } = await import('../src/main/ets/CYLDefaultTintColors.ts');
const read = (p) => cylSourceCode(readFileSync(new URL(`../${p}`, import.meta.url), 'utf8').replaceAll('\r\n', '\n'));
// [EN] The style values are read from the enum itself. [CN] 样式的值直接取自枚举。
const enumSource = read('src/main/ets/CYLFlatDesignTabBar.ets');
const styleValue = (name) => Number(new RegExp(`\\b${name} = (\\d+)`).exec(enumSource.slice(enumSource.indexOf('enum CYLTabBarStyleType')))[1]);
const DEFAULT = styleValue('Default'), FLAT = styleValue('FlatDesign'), GLASS = styleValue('LiquidGlass');

test('the style values are the enum values', () => {
  assert.deepEqual([DEFAULT, FLAT, GLASS], [0, 2, 3]);
});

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

test('an unselected default reads at 4.5:1 on the opaque dark bar #1C1C1E, and Liquid Glass on opaque #F8F8F8', () => {
  assert.ok(contrast(cylDefaultTintColors(DEFAULT, true).unselected, '#1C1C1E') >= 4.5);
  assert.ok(contrast(cylDefaultTintColors(FLAT, true).unselected, '#1C1C1E') >= 4.5);
  assert.ok(contrast(cylDefaultTintColors(GLASS, true).unselected, '#1C1C1E') >= 4.5);
  assert.ok(contrast(cylDefaultTintColors(GLASS, false).unselected, '#F8F8F8') >= 4.5);
});

test('light Classic and FlatDesign: the Android value #8E8E93 is 3.07:1 and 3.10:1, the old #808080 was 3.72:1; the test asserts 3:1', () => {
  const unselected = cylDefaultTintColors(DEFAULT, false).unselected;
  assert.equal(contrast(unselected, '#F8F8F8').toFixed(2), '3.07');
  assert.equal(contrast(unselected, '#F9F9F9').toFixed(2), '3.10');
  assert.equal(contrast('#808080', '#F8F8F8').toFixed(2), '3.72');
  assert.ok(contrast(unselected, '#F8F8F8') >= 3);
  assert.ok(contrast(cylDefaultTintColors(FLAT, false).unselected, '#F9F9F9') >= 3);
});

const controller = read('src/main/ets/CYLTabBarController.ets');
const methodBody = (name) => {
  const start = controller.indexOf(`private ${name}(`);
  assert.ok(start > 0, `${name} exists`);
  return controller.slice(start, controller.indexOf('\n  }\n', start));
};

test('the public props default to the empty string, which means the library chooses', () => {
  assert.match(controller, /@Prop tintColor: ResourceColor = '';/);
  assert.match(controller, /@Prop unselectedColor: ResourceColor = '';/);
});

test('cylBarTintColor and cylBarUnselectedColor return the explicit value unless it is empty, else the helper value', () => {
  assert.match(methodBody('cylBarTintColor'), /return this\.tintColor !== '' \? this\.tintColor : cylDefaultTintColors\(this\.tabBarStyleType, this\.cylIsDarkBar\(\)\)\.selected;/);
  assert.match(methodBody('cylBarUnselectedColor'), /return this\.unselectedColor !== '' \? this\.unselectedColor : cylDefaultTintColors\(this\.tabBarStyleType, this\.cylIsDarkBar\(\)\)\.unselected;/);
});

test('no title, icon or badge reader uses the raw props: only the two resolver methods read them', () => {
  const outside = controller.replace(methodBody('cylBarTintColor'), '').replace(methodBody('cylBarUnselectedColor'), '');
  assert.doesNotMatch(outside, /this\.(tintColor|unselectedColor)\b/);
});
