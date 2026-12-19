// [EN] Guards the shared resource folder of the entry module. `green_lottie_tab_home.json` lives once in `src/shared/resources/rawfile/lottie/`, and every
//      target of `build-profile.json5` that lists resource directories must list `./src/shared/resources`: a target that lists directories replaces its
//      default, and CI never builds `entry`, so a dropped folder would only show as a missing animation on the emulator. Drop or rewrite these tests if the
//      fixture moves back into the resources of the app and of the ohosTest HAP.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/BuildProfileResources.test.mjs
// [CN] 守护 entry 模块的共享资源目录。`green_lottie_tab_home.json` 只在 `src/shared/resources/rawfile/lottie/` 中保存一份，`build-profile.json5` 中每个列出资源目录的
//      target 都必须列出 `./src/shared/resources`：列出目录的 target 会替换其默认目录，而 CI 从不构建 `entry`，目录被删掉后只会表现为模拟器上缺少动画。
//      如果该测试资源搬回应用与 ohosTest HAP 各自的资源目录，请删除或改写这些测试。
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
