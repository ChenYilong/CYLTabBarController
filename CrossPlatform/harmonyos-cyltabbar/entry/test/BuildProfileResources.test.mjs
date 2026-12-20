// [EN] Guards the shared resource folder of the entry module, which holds two files: `rawfile/lottie/green_lottie_tab_home.json` (the Lottie file of the pages and demo content; without it those Lottie items have no animation file)
//      and `base/media/startIcon.png` (`$r('app.media.startIcon')` of the demo content and of the ohosTest page Index.ets, and the icon of `src/ohosTest/module.json5`; without it those references point at no file of this repository).
//      Every target of `build-profile.json5` that lists resource directories must list `./src/shared/resources`: a target that lists directories replaces its default,
//      and CI never builds `entry`, so a dropped folder would only show at run time. The ohosTest target does not list `src/main/resources`, which is why `startIcon.png` is in `shared`.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/BuildProfileResources.test.mjs
// [CN] 守护 entry 模块的共享资源目录，其中有两个文件：`rawfile/lottie/green_lottie_tab_home.json`（页面与演示内容使用的 Lottie 文件；缺少它，这些 Lottie 项没有动画文件）
//      和 `base/media/startIcon.png`（演示内容与 ohosTest 页面 Index.ets 中的 `$r('app.media.startIcon')`，以及 `src/ohosTest/module.json5` 的图标；缺少它，这些引用在本仓库中没有对应的文件）。
//      `build-profile.json5` 中每个列出资源目录的 target 都必须列出 `./src/shared/resources`：列出目录的 target 会替换其默认目录，
//      而 CI 从不构建 `entry`，目录被删掉后只会在运行时才表现出来。ohosTest target 不列出 `src/main/resources`，所以 `startIcon.png` 放在 `shared` 中。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/entry/test/BuildProfileResources.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join } from 'node:path';
import { cylSourceCode } from './cyl-source-text.mjs';

const entry = (p) => new URL(`../${p}`, import.meta.url);
const profile = JSON.parse(cylSourceCode(readFileSync(entry('build-profile.json5'), 'utf8')).replace(/,(\s*[\]}])/g, '$1'));

test('every target that lists resource directories lists ./src/shared/resources', () => {
  const withDirectories = profile.targets.filter((t) => t.resource?.directories !== undefined);
  for (const name of ['default', 'ohosTest', 'emulator']) assert.ok(withDirectories.some((t) => t.name === name), `target ${name} lists resource directories`);
  for (const target of withDirectories) {
    assert.ok(target.resource.directories.includes('./src/shared/resources'), `target ${target.name} lists ./src/shared/resources`);
  }
});

test('green_lottie_tab_home.json exists once, under src/shared/resources, and is JSON', () => {
  const shared = entry('src/shared/resources/rawfile/lottie/green_lottie_tab_home.json');
  assert.ok(statSync(shared).isFile());
  assert.doesNotThrow(() => JSON.parse(readFileSync(shared, 'utf8')));
  const found = [];
  const walk = (dir) => {
    for (const e of readdirSync(dir, { withFileTypes: true })) {
      if (e.isDirectory()) walk(join(dir, e.name));
      else if (e.name === 'green_lottie_tab_home.json') found.push(join(dir, e.name));
    }
  };
  walk(fileURLToPath(entry('src')));
  assert.equal(found.length, 1, `copies under entry/src: ${found.join(', ')}`);
  assert.equal(found[0], fileURLToPath(shared));
});

test('startIcon.png exists under src/shared/resources/base/media and starts with the PNG signature', () => {
  const icon = readFileSync(entry('src/shared/resources/base/media/startIcon.png'));
  assert.equal(icon.subarray(0, 8).toString('hex'), '89504e470d0a1a0a');
});
