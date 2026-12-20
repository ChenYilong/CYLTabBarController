// [EN] Guards the image and color resources of the code files `src/main/ets/pages/*.ets` and `src/main/ets/demo/*.ets` (not the ohosTest fixtures): every `$r('app.media.<name>')` in them (code only, comments removed, single-quoted form) must have a file
//      `<name>.<ext>` in a media folder of the entry module (`src/main/resources/base/media`, `src/main/resources/dark/media`), of the shared folder (`src/shared/resources/base/media`) or of the app (`AppScope/resources/base/media`);
//      every `$r('app.color.<name>')` in them must be defined in `src/main/resources/base/element/color.json` and in `src/main/resources/dark/element/color.json`;
//      and the gallery scene must have eight tab titles and eight different entries in each of `ICONS` and `SELECTED`, the two lists must differ, and entry i of `ICONS` is `<n>_normal` while entry i of `SELECTED` is `<n>_highlight` of the same `<n>`.
//      CI never builds `entry`, so no CI job reports a missing image or color of `entry`, and this test is the only CI check of them.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/PageMediaResources.test.mjs
// [CN] 守护代码文件 `src/main/ets/pages/*.ets` 与 `src/main/ets/demo/*.ets`（不含 ohosTest 的夹具）的图片与颜色资源：其中（只看代码，去掉注释，单引号写法）每个 `$r('app.media.<name>')` 都必须在 entry 模块的 media 目录
//      （`src/main/resources/base/media`、`src/main/resources/dark/media`）、共享目录（`src/shared/resources/base/media`）或应用的 `AppScope/resources/base/media` 中有文件 `<name>.<ext>`；
//      其中每个 `$r('app.color.<name>')` 都必须同时在 `src/main/resources/base/element/color.json` 与 `src/main/resources/dark/element/color.json` 中定义；
//      并且画廊场景必须有八个 Tab 标题，`ICONS` 与 `SELECTED` 各有八个互不相同的项，两个列表不相同，且 `ICONS` 的第 i 项是 `<n>_normal`、`SELECTED` 的第 i 项是同一个 `<n>` 的 `<n>_highlight`。
//      CI 从不构建 `entry`，所以没有任何 CI 任务会报告 `entry` 缺少的图片或颜色，该测试是 CI 中对它们的唯一检查。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/entry/test/PageMediaResources.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { cylSourceCode } from './cyl-source-text.mjs';

const path = (p) => fileURLToPath(new URL(`../${p}`, import.meta.url));
const mediaDirs = ['src/main/resources/base/media', 'src/main/resources/dark/media', 'src/shared/resources/base/media', '../AppScope/resources/base/media'].map(path);
const mediaNames = new Set(mediaDirs.filter((d) => existsSync(d)).flatMap((d) => readdirSync(d).map((f) => f.replace(/\.[^.]+$/, ''))));
const pagesDir = path('src/main/ets/pages');
const pages = readdirSync(pagesDir).filter((f) => f.endsWith('.ets'));
const demoDir = path('src/main/ets/demo');
const demos = readdirSync(demoDir).filter((f) => f.endsWith('.ets'));
const codeFiles = [...pages.map((f) => `${pagesDir}/${f}`), ...demos.map((f) => `${demoDir}/${f}`)];
const colorNames = (folder) => new Set(JSON.parse(readFileSync(path(`src/main/resources/${folder}/element/color.json`), 'utf8')).color.map((c) => c.name));

test('every app.media resource used in the pages and the demo content exists as a file', () => {
  assert.ok(pages.length > 10 && demos.length > 3 && mediaNames.size > 20, 'the pages, the demo content and the media folders are found');
  const missing = [];
  for (const file of codeFiles) {
    const code = cylSourceCode(readFileSync(file, 'utf8'));
    for (const m of code.matchAll(/\$r\(\s*'app\.media\.([A-Za-z0-9_]+)'\s*\)/g)) {
      if (!mediaNames.has(m[1])) missing.push(`${file.split('/').pop()}: app.media.${m[1]}`);
    }
  }
  assert.deepEqual(missing, []);
});

test('every app.color resource used in the pages and the demo content is defined in the base and in the dark color.json', () => {
  const base = colorNames('base');
  const dark = colorNames('dark');
  assert.ok(base.size > 5 && dark.size > 5, 'both color files are found');
  const missing = [];
  let used = 0;
  for (const file of codeFiles) {
    const code = cylSourceCode(readFileSync(file, 'utf8'));
    for (const m of code.matchAll(/\$r\(\s*'app\.color\.([A-Za-z0-9_]+)'\s*\)/g)) {
      used += 1;
      if (!base.has(m[1])) missing.push(`${file.split('/').pop()}: app.color.${m[1]} is not in base/element/color.json`);
      if (!dark.has(m[1])) missing.push(`${file.split('/').pop()}: app.color.${m[1]} is not in dark/element/color.json`);
    }
  }
  assert.ok(used > 5, 'the app.color uses are found');
  assert.deepEqual(missing, []);
});

test('GalleryScene: eight titles, eight different normal icons and eight different selected icons, entry i of both lists is the same icon', () => {
  const code = cylSourceCode(readFileSync(`${pagesDir}/GalleryScene.ets`, 'utf8'));
  const list = (name) => {
    const body = code.match(new RegExp(`const ${name}: Resource\\[\\] = \\[([^\\]]*)\\]`))?.[1] ?? '';
    return [...body.matchAll(/app\.media\.([A-Za-z0-9_]+)/g)].map((m) => m[1]);
  };
  const titles = code.match(/const TITLES: string\[\] = \[([^\]]*)\]/)?.[1].match(/cyl_localizationKey\(/g) ?? [];
  const normal = list('ICONS');
  const selected = list('SELECTED');
  assert.equal(titles.length, 8);
  assert.equal(normal.length, 8, `normal icons: ${normal}`);
  assert.equal(selected.length, 8, `selected icons: ${selected}`);
  assert.equal(new Set(normal).size, 8, `normal icons: ${normal}`);
  assert.equal(new Set(selected).size, 8, `selected icons: ${selected}`);
  assert.notDeepEqual(normal, selected);
  normal.forEach((icon, i) => {
    const n = icon.replace(/_normal$/, '');
    assert.ok(icon.endsWith('_normal') && selected[i] === `${n}_highlight`, `entry ${i}: ${icon} / ${selected[i]}`);
  });
});
