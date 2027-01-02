// [EN] Unit tests of the pure part of the HarmonyOS Remote Config skin demo (entry/src/main/ets/demo/remoteconfig/CYLRemoteConfigSkinLogic.ts),
//      the same cases as the Android demo's FakeRemoteConfigTest. Node 22.18+ (type stripping):
//      node --test CrossPlatform/harmonyos-cyltabbar/entry/test/*.test.mjs
// [CN] 鸿蒙 Remote Config 皮肤演示纯逻辑部分的单元测试，用例与 Android 演示的 FakeRemoteConfigTest 相同。Node 22.18+（类型剥离）：
//      node --test CrossPlatform/harmonyos-cyltabbar/entry/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const logic = await import('../src/main/ets/demo/remoteconfig/CYLRemoteConfigSkinLogic.ts');
const template = readFileSync(new URL('../src/main/resources/rawfile/RemoteConfigDemo/template.json', import.meta.url), 'utf8');

test('the bundled template publishes campaign, its colors, and the two badges', () => {
  assert.equal(logic.cylPublishedValue(template, logic.CYL_SKIN_KEY), 'campaign');
  assert.equal(logic.cylPublishedBadge(template, 'message'), 'NEW');
  assert.equal(logic.cylPublishedBadge(template, 'me'), 'dot');
  const colors = logic.cylRemoteSkinColors(logic.cylPublishedValue(template, logic.CYL_THEMES_KEY), 'campaign');
  assert.deepEqual(colors, { tint: '#FFFFFF', bar: '#004D40', normal: '#B2DFDB' });
});

test('a publish changes the skin (and follow system) only', () => {
  const next = logic.cylWithPublished(template, 'Christmas', true);
  assert.equal(logic.cylPublishedValue(next, logic.CYL_SKIN_KEY), 'Christmas');
  assert.equal(logic.cylPublishedValue(next, logic.CYL_FOLLOWS_SYSTEM_KEY), 'true');
  assert.equal(logic.cylPublishedValue(next, logic.CYL_ITEMS_KEY), logic.cylPublishedValue(template, logic.CYL_ITEMS_KEY));
  assert.equal(logic.cylPublishedValue(logic.cylWithPublished(template, 'Space'), logic.CYL_FOLLOWS_SYSTEM_KEY), undefined);
});

test('a badge publish changes one tab only; "" clears it', () => {
  const twelve = logic.cylWithBadge(template, 'message', '12');
  assert.equal(logic.cylPublishedBadge(twelve, 'message'), '12');
  assert.equal(logic.cylPublishedBadge(twelve, 'me'), 'dot');
  assert.equal(logic.cylPublishedValue(twelve, logic.CYL_SKIN_KEY), 'campaign');
  assert.equal(logic.cylPublishedBadge(logic.cylWithBadge(twelve, 'message', ''), 'message'), '');
});

test('the overlay keeps the skin keys and the badge keys by identifier, and survives JSON', () => {
  const overlay = logic.cylOverlayOf(logic.cylValuesFromTemplate(logic.cylWithPublished(template, 'Ocean', false)), 3);
  assert.equal(overlay.skin, 'Ocean');
  assert.equal(overlay.follows, false);
  assert.equal(overlay.version, 3);
  assert.deepEqual(overlay.badges, { message: { CYLTabBarItemBadgeValue: 'NEW' }, me: { CYLTabBarItemBadgeValue: 'dot' } });
  assert.deepEqual(logic.cylOverlayFromJSON(JSON.stringify(overlay)), overlay);
  assert.equal(logic.cylOverlayFromJSON('{broken'), undefined);
  assert.deepEqual(logic.cylBadgesOf(undefined), {});
});

test('the chosen skin: unknown is Default, follow system picks Dark in dark mode', () => {
  const names = ['Default', 'Dark', 'Ocean', 'campaign'];
  assert.equal(logic.cylChosenSkin('Ocean', names, false, true), 'Ocean');
  assert.equal(logic.cylChosenSkin('Ocean', names, true, true), 'Dark');
  assert.equal(logic.cylChosenSkin('Ocean', names, true, false), 'Ocean');
  assert.equal(logic.cylChosenSkin('Nope', names, false, false), 'Default');
  assert.equal(logic.cylChosenSkin(undefined, names, false, false), 'Default');
});

test('the throttle refuses a button fetch within 3 s, never a real-time one', () => {
  assert.equal(logic.cylIsThrottled(10_000, 8_000, false), true);
  assert.equal(logic.cylIsThrottled(10_000, 8_000, true), false);
  assert.equal(logic.cylIsThrottled(10_000, 6_000, false), false);
  assert.equal(logic.cylIsThrottled(10_000, 0, false), false, 'the first fetch');
});

test('the result and badge lines read as on Android', () => {
  assert.equal(logic.cylStatusLine('FakeServer', true, 'campaign', 2, 'live', undefined),
    'source=FakeServer remote=true skin=campaign version=2 applied=live error=null');
  assert.equal(logic.cylBadgesLine(['home', 'message', 'me'], [null, 'NEW', '']), 'badges=message:NEW me:dot');
  assert.equal(logic.cylBadgesLine(['home'], [null]), 'badges=none');
});

test('the plate goes from the bar toward the tint, and the text reads on it', () => {
  assert.deepEqual(logic.cylPlateColors(undefined, undefined), ['#A6FFE8', '#AFDCD9', '#B8B8C9']);
  const plate = logic.cylPlateColors('#000000', '#FFFFFF');
  assert.equal(plate[0], '#000000');
  assert.equal(plate[2], '#CCCCCC');
  assert.equal(logic.cylTextOn(['#000000', '#101010']), '#FFFFFF');
  assert.equal(logic.cylTextOn(['#FFFFFF']), '#1C1C1E');
});

test('a skin without a bar color gets the dark plate in dark mode, with white text on it', () => {
  const dark = logic.cylPlateColors(undefined, undefined, true);
  assert.deepEqual(dark, ['#00033F', '#002F55', '#005B6B']);
  assert.equal(logic.cylTextOn(dark), '#FFFFFF');
  assert.deepEqual(logic.cylPlateColors('#000000', '#FFFFFF', true), logic.cylPlateColors('#000000', '#FFFFFF'), 'a skin with colors keeps them');
});
