// [EN] Static check of the GIF and SVGA probes of the parity batch 5 demo content: the engines are registered, the sample files are under a
//      resource directory of the ohosTest target and equal to the app's, and the two ohosTest cases exist. It does not run the page
//      (that needs the emulator).
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/ParityBatch5Players.test.mjs
// [CN] 对等批次 5 演示内容中 GIF 与 SVGA 探测条目的静态检查：引擎已注册、示例文件位于 ohosTest target 的资源目录中且与应用的文件一致、
//      两个 ohosTest 用例存在。不运行页面（需要模拟器）。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { cylSourceCode } from './cyl-source-text.mjs';

const read = (p) => readFileSync(new URL(p, import.meta.url), 'utf8');
const content = cylSourceCode(read('../src/main/ets/demo/ParityBatch5Content.ets'));
const suite = cylSourceCode(read('../src/ohosTest/ets/test/ParityBatch5.test.ets'));
const profile = JSON.parse(cylSourceCode(read('../build-profile.json5')).replace(/,(\s*[\]}])/g, '$1'));
const ohosTestDirs = profile.targets.find((target) => target.name === 'ohosTest').resource.directories;

const ITEMS = [
  { kind: 'gif', engine: 'CYLAnimatedItemGIF', file: 'gif/cyl_tab_sample_animated.gif', title: 'a GIF item shows its last frame and stops on 0', resting: 0 },
  { kind: 'svga', engine: 'CYLAnimatedItemSVGA', file: 'svga/tab_home.svga', title: 'a SVGA item shows its last frame and stops on its resting progress 0.5', resting: 0.5 },
];

for (const { kind, engine, file, title, resting } of ITEMS) {
  test(`the ${kind} probe: engine registered, the ohosTest target has the same sample, and its case`, () => {
    assert.match(content, new RegExp(`\\b${engine}\\.register\\(\\);`));
    assert.ok(content.includes(`url: '${file}'`), `plays ${file}`);
    const main = new URL(`../src/main/resources/rawfile/${file}`, import.meta.url);
    const copy = ohosTestDirs.map((dir) => new URL(`../${dir}/rawfile/${file}`, import.meta.url)).find((url) => existsSync(url));
    assert.ok(copy !== undefined, `${file} is under a resource directory of the ohosTest target`);
    assert.ok(readFileSync(copy).equals(readFileSync(main)), `the ohosTest copy of ${file} is the same file`);
    assert.ok(suite.includes(`it('${title}'`), 'the case title');
    assert.ok(suite.includes(`cylLastFrameThenStop(driver, '${kind}', ${resting})`), 'the case runs the shared steps');
  });
}

test('the GIF probe asks for a resting progress of 0.5, which a GIF ignores, as iOS', () => {
  assert.ok(content.includes("CYLP5Probe({ kind: 'gif', url: 'gif/cyl_tab_sample_animated.gif', resting: 0.5 })"));
});
