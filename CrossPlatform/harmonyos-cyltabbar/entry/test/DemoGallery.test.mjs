// [EN] The gallery pages are ArkUI and do not run on Node, so these read their sources and the string files.
//      Run with: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/*.test.mjs
// [CN] 画廊页面是 ArkUI，不能在 Node 上运行，因此这些用例读取其源代码与字符串文件。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync, readdirSync } from 'node:fs';

const root = new URL('../../../../', import.meta.url);
const read = (path) => readFileSync(new URL(path, root), 'utf8');
const ets = 'CrossPlatform/harmonyos-cyltabbar/entry/src/main/ets/';
const scenes = read(ets + 'demo/DemoGalleryScenes.ets');
const extra = JSON.parse(read('scripts/harmonyos-l10n.json'));

test('every section title and scene text is a key with English, Chinese and Arabic text', () => {
  assert.doesNotMatch(scenes, /\b(title|subtitle|unavailable): ['"]/, 'a text that is not marked stays English');
  const keys = [...scenes.matchAll(/\b(?:title|subtitle|unavailable): cyl_localizationKey\('((?:[^'\\]|\\.)*)'\)/g)]
    .map((match) => match[1].replace(/\\'/g, "'"));
  assert.ok(keys.length > 60, `${keys.length} keys`);
  const bundle = (language, key) => read(`CYLTabBarController/Resources/CYLTabBarController.bundle/${language}.lproj/CYLTabBarController.strings`)
    .includes(`"${key.replace(/"/g, '\\"')}" =`);
  for (const language of ['en', 'zh-Hans', 'zh-Hant', 'ar']) {
    assert.deepEqual(keys.filter((key) => extra[language][key] === undefined && !bundle(language, key)), [], language);
  }
});

test('the gallery pages show the texts in the app language', () => {
  const list = read(ets + 'pages/Gallery.ets');
  assert.doesNotMatch(list, /Text\((title|scene\.title)\)|message: scene\.unavailable \}|accessibilityText\(scene\.title\)/);
  assert.match(read(ets + 'pages/GalleryScene.ets'), /Text\(CYLLocalizedString\(this\.scene\.title\)\)/);
  assert.equal(list.match(/CYLLocalizedString\(scene\.title\)/g)?.length, 2, 'title: text and screen reader');
  assert.equal(list.match(/CYLLocalizedString\(scene\.unavailable \?\? scene\.subtitle\)/g)?.length, 2, 'subtitle: text and screen reader');
});

test('the label Reading has a text in every language of the app', () => {
  const bundle = new URL('CYLTabBarController/Resources/CYLTabBarController.bundle/', root);
  const languages = readdirSync(bundle).filter((name) => !name.startsWith('.') && name.endsWith('.lproj')
    && existsSync(new URL(`${name}/CYLTabBarController.strings`, bundle)));
  assert.ok(languages.length > 30, `${languages.length} languages`);
  assert.deepEqual(languages.map((name) => name.slice(0, -6)).filter((language) => !extra[language]?.Reading), []);
});

test('the headers of the gallery pages have no physical left or right edge', () => {
  for (const page of ['pages/Gallery.ets', 'pages/GalleryScene.ets']) {
    for (const [call, body] of read(ets + page).matchAll(/\.(?:padding|margin)\(\{([^}]*)\}\)/g)) {
      const edge = (name) => new RegExp(`\\b${name}: ([^,}]+)`).exec(body)?.[1]?.trim();
      assert.equal(edge('left'), edge('right'), `${page}: ${call}`);
    }
  }
});

test('the scene with badges draws the badge 1 blue, as iOS, and the others in the default color', () => {
  const scene = /\{ id: 'liquid-badges',.*\},/.exec(read(ets + 'demo/DemoGalleryScenes.ets'))[0];
  assert.match(scene, /badges: \['new', '100', '1', '', undefined\], badgeColors: \[undefined, undefined, '#0000FF'\] \}/);
  const page = read(ets + 'pages/GalleryScene.ets');
  assert.match(page, /const color: string \| undefined = scene\.badgeColors\?\.\[i\] \?\? scene\.badgeColor;/);
  assert.match(page, /this\.badges\[i\]\.backgroundColor = color;/);
});
