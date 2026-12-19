// [EN] Guards the image resources of the page files `src/main/ets/pages/*.ets` (not `src/main/ets/demo/` and not the ohosTest fixtures): every `$r('app.media.<name>')` in them (code only, comments removed, single-quoted form) must have a file
//      `<name>.<ext>` in a media folder of the entry module (`src/main/resources/base/media`, `src/main/resources/dark/media`) or of the app (`AppScope/resources/base/media`),
//      and the gallery scene must have eight tab titles and eight different entries in each of `ICONS` and `SELECTED`, and the two lists must differ. CI never builds `entry`, so no CI job reports a missing image of `entry`, and this test is the only CI check of the images.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/PageMediaResources.test.mjs
// [CN] 守护页面文件 `src/main/ets/pages/*.ets`（不含 `src/main/ets/demo/` 与 ohosTest 的夹具）的图片资源：其中（只看代码，去掉注释，单引号写法）每个 `$r('app.media.<name>')` 都必须在 entry 模块的 media 目录
//      （`src/main/resources/base/media`、`src/main/resources/dark/media`）或应用的 `AppScope/resources/base/media` 中有文件 `<name>.<ext>`，
//      并且画廊场景必须有八个 Tab 标题，`ICONS` 与 `SELECTED` 各有八个互不相同的项，且两个列表不相同。CI 从不构建 `entry`，所以没有任何 CI 任务会报告 `entry` 缺少的图片，该测试是 CI 中对图片的唯一检查。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/entry/test/PageMediaResources.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { cylSourceCode } from './cyl-source-text.mjs';

const path = (p) => fileURLToPath(new URL(`../${p}`, import.meta.url));
const mediaDirs = ['src/main/resources/base/media', 'src/main/resources/dark/media', '../AppScope/resources/base/media'].map(path);
const mediaNames = new Set(mediaDirs.filter((d) => existsSync(d)).flatMap((d) => readdirSync(d).map((f) => f.replace(/\.[^.]+$/, ''))));
const pagesDir = path('src/main/ets/pages');
const pages = readdirSync(pagesDir).filter((f) => f.endsWith('.ets'));

test('every app.media resource used in the pages exists as a file', () => {
  assert.ok(pages.length > 10 && mediaNames.size > 20, 'the pages and the media folders are found');
  const missing = [];
  for (const page of pages) {
    const code = cylSourceCode(readFileSync(`${pagesDir}/${page}`, 'utf8'));
    for (const m of code.matchAll(/\$r\(\s*'app\.media\.([A-Za-z0-9_]+)'\s*\)/g)) {
      if (!mediaNames.has(m[1])) missing.push(`${page}: app.media.${m[1]}`);
    }
  }
  assert.deepEqual(missing, []);
});

test('GalleryScene: eight titles, eight different normal icons and eight different selected icons', () => {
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
});
