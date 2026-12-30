// [EN] Unit tests of CYLConfigurationBadges.ts (the badge keys of a configuration; docs/Configuration-File.md, "Badges in a configuration").
//      The same cases as Android's CYLConfigurationBadgesTest. Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLConfigurationBadges.ts（配置中的角标键；docs/Configuration-File.md，“配置中的角标”）的单元测试，与 Android 的 CYLConfigurationBadgesTest
//      用例相同。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { cylBadgeText, cylBadgeStyle, cylThemeBadgeStyle, cylBadgeAnimationIndexOfName, cylMergedBadgeStyle } =
  await import('../src/main/ets/CYLConfigurationBadges.ts');

test('a number becomes its text, a whole number without a fraction', () => {
  assert.equal(cylBadgeText(5), '5');
  assert.equal(cylBadgeText(5.0), '5');
  assert.equal(cylBadgeText(2.5), '2.5');
  assert.equal(cylBadgeText('12'), '12');
  assert.equal(cylBadgeText(undefined), '');
  assert.equal(cylBadgeText(true), '');
});

test('the value wins over the value inside the attributes and keeps the style', () => {
  const style = cylBadgeStyle({ CYLTabBarItemBadgeValue: 3, CYLTabBarItemBadgeAttributes: { value: 'old', color: '#00FF00' } });
  assert.deepEqual(style, { value: '3', color: '#00FF00' });
  assert.deepEqual(cylBadgeStyle({ CYLTabBarItemBadgeAttributes: { value: 7 } }), { value: '7' }, 'attributes alone');
  assert.deepEqual(cylBadgeStyle({ CYLTabBarItemBadgeValue: 'dot' }), { value: 'dot' });
  assert.deepEqual(cylBadgeStyle({ CYLTabBarItemBadgeValue: '' }), { value: '' }, '"" is kept: no badge');
  assert.equal(cylBadgeStyle({ CYLTabBarItemTitle: 'A' }), undefined, 'no badge key: no style');
  assert.equal(cylBadgeStyle({ CYLTabBarItemBadgeAttributes: [1, 2] }), undefined, 'a list is not a style');
});

test('the skin badge color key colors no badge; the offset key applies, the skin first, then the top level', () => {
  assert.deepEqual(cylThemeBadgeStyle({ CYLTabBarItemBadgeBackgroundColor: '#FF9500', CYLTabBarItemBadgePositionAdjustment: '{2, -2}' },
    { CYLTabBarItemBadgeBackgroundColor: '#123456', CYLTabBarItemBadgePositionAdjustment: '{1, 1}' }), { centerOffset: '{2, -2}' });
  assert.deepEqual(cylThemeBadgeStyle(undefined, { CYLTabBarItemBadgeBackgroundColor: '#123456', CYLTabBarItemBadgePositionAdjustment: '{1, 1}' }),
    { centerOffset: '{1, 1}' });
  assert.deepEqual(cylThemeBadgeStyle(undefined, {}), {});
});

test('the color of a tab\'s own badge style stays', () => {
  const skin = cylThemeBadgeStyle({ CYLTabBarItemBadgeBackgroundColor: '#FF9500' }, {});
  assert.deepEqual(cylMergedBadgeStyle(skin, { value: '1', color: '#0000FF' }), { value: '1', color: '#0000FF' });
  assert.deepEqual(cylMergedBadgeStyle(skin, { value: '1' }), { value: '1' });
});

test('the tab style goes over the skin look', () => {
  assert.deepEqual(cylMergedBadgeStyle({ color: '#FF9500', centerOffset: '{2, -2}' }, { value: '1', color: '#0000FF' }),
    { color: '#0000FF', centerOffset: '{2, -2}', value: '1' });
});

test('the top-level animation: a name in any case or its number; unknown is undefined', () => {
  assert.equal(cylBadgeAnimationIndexOfName('Scale'), 1);
  assert.equal(cylBadgeAnimationIndexOfName('none'), 0);
  assert.equal(cylBadgeAnimationIndexOfName('ScaleOnce'), 9);
  assert.equal(cylBadgeAnimationIndexOfName(3), 3);
  assert.equal(cylBadgeAnimationIndexOfName('wobble'), undefined);
  assert.equal(cylBadgeAnimationIndexOfName(12), undefined);
  assert.equal(cylBadgeAnimationIndexOfName(undefined), undefined);
});

// [EN] Edge cases (step 12): an invalid style never throws; the badge parser of :cylbadge drops what it cannot read, so the default look stays.
// [CN] 边界情况（第 12 步）：无效样式不会抛出异常；:cylbadge 的角标解析器丢弃无法读取的值，因此保留默认外观。
test('invalid styles: attributes that are not a dictionary are ignored, unreadable values keep the default', async () => {
  const { cylParseBadgeAttributes } = await import('../../cylbadge/src/main/ets/CYLBadgeAttributeParser.ts');
  assert.deepEqual(cylBadgeStyle({ CYLTabBarItemBadgeValue: '2', CYLTabBarItemBadgeAttributes: 'red' }), { value: '2' });
  assert.deepEqual(cylBadgeStyle({ CYLTabBarItemBadgeValue: [1, 2] }), { value: '' }, 'neither text nor a number: no badge');
  const style = cylBadgeStyle({ CYLTabBarItemBadgeValue: '3', CYLTabBarItemBadgeAttributes: { color: 'not a color', radius: 'big', animation: 'wiggle', unknownKey: 1 } });
  assert.equal(style.value, '3');
  const parsed = cylParseBadgeAttributes(style);
  const plain = cylParseBadgeAttributes({ value: '3' });
  assert.equal(parsed.color, plain.color, 'an unreadable color is the default');
  assert.equal(parsed.radius, plain.radius, 'an unreadable radius is the default');
  assert.equal(cylBadgeAnimationIndexOfName('wiggle'), undefined);
});

// [EN] The shared sample (Example-Shared/Configurations, copied to rawfile/configurations): the badges the example shows.
// [CN] 共用示例（Example-Shared/Configurations，复制到 rawfile/configurations）：示例显示的角标。
test('the sample configuration carries the badges of every format', async () => {
  const { readFileSync } = await import('node:fs');
  const url = new URL('../../entry/src/main/resources/rawfile/configurations/cyl_tabbar_configuration.json', import.meta.url);
  const configuration = JSON.parse(readFileSync(url, 'utf8'));
  const styles = Object.fromEntries(configuration.CYLTabBarControllerTabBarItemsAttributes.map((item) => [item.CYLTabBarItemIdentifier, cylBadgeStyle(item)]));
  assert.deepEqual(styles, { home: undefined, message: { value: '99+' }, discover: { color: '#FF9500', value: 'NEW' }, me: { value: 'dot' } });
  assert.equal(cylBadgeAnimationIndexOfName(configuration.CYLTabBarControllerBadgeAnimationType), 9, 'scaleOnce');
  assert.deepEqual(cylThemeBadgeStyle(configuration.CYLTabBarControllerThemes.dark, configuration), {}, 'the dark skin\'s badge color colors nothing');
  const shared = new URL('../../../../Example-Shared/Configurations/cyl_tabbar_configuration.json', import.meta.url);
  assert.deepEqual(configuration, JSON.parse(readFileSync(shared, 'utf8')), 'the copy is the shared file');
});

// [EN] "@name" in badge attributes: the HarmonyOS configuration reader resolves no "@name" (only the manifest's images do).
// [CN] 角标属性中的 "@name"：HarmonyOS 配置读取器不解析 "@name"（只有清单的图片解析）。
test('badge attributes "@name" is not resolved: no key of a skin map reaches the badge', () => {
  const style = cylBadgeStyle({ CYLTabBarItemBadgeValue: '1', CYLTabBarItemBadgeAttributes: '@look' });
  assert.deepEqual(style, { value: '1' });
  const skin = cylThemeBadgeStyle({ look: { color: '#800080', textColor: '#000000', borderColor: '#000000', radius: '3' } }, {});
  assert.deepEqual(cylMergedBadgeStyle(skin, style), { value: '1' });
});

test('an inline badge attributes map keeps its colors', () => {
  const inline = { color: '#800080', textColor: '#112233', borderColor: '#445566' };
  assert.deepEqual(cylBadgeStyle({ CYLTabBarItemBadgeValue: '1', CYLTabBarItemBadgeAttributes: inline }), { ...inline, value: '1' });
});

test('"@name" inside an inline badge attributes map is not resolved', async () => {
  const { cylParseBadgeAttributes } = await import('../../cylbadge/src/main/ets/CYLBadgeAttributeParser.ts');
  const inline = { color: '@accent', textColor: '@accent', borderColor: '@accent' };
  const skin = cylThemeBadgeStyle({ accent: '#00FF00' }, {});
  const style = cylMergedBadgeStyle(skin, cylBadgeStyle({ CYLTabBarItemBadgeValue: '1', CYLTabBarItemBadgeAttributes: inline }));
  assert.deepEqual(style, { ...inline, value: '1' }, 'the names stay as written');
  const parsed = cylParseBadgeAttributes(style);
  const plain = cylParseBadgeAttributes({ value: '1' });
  assert.equal(parsed.color, plain.color);
  assert.equal(parsed.textColor, plain.textColor);
  assert.equal(parsed.borderColor, plain.borderColor);
});
