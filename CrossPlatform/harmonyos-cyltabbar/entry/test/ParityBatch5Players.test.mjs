// [EN] Static check of the GIF and SVGA items of the parity batch 5 demo content: the engines are registered, the sample files exist, each
//      button calls its controller method, the strings are in scripts/harmonyos-l10n.json and the two ohosTest cases exist. It does not run
//      the page (that needs the emulator). UNVERIFIED on a device (static, 2026-12-21).
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/ParityBatch5Players.test.mjs
// [CN] 对等批次 5 演示内容中 GIF 与 SVGA 条目的静态检查：引擎已注册、示例文件存在、每个按钮调用对应的控制器方法、文字在
//      scripts/harmonyos-l10n.json 中，且两个 ohosTest 用例存在。不运行页面（需要模拟器）。未在设备上验证（静态编写，2026-12-21）。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/entry/test/ParityBatch5Players.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { readFile } from 'node:fs/promises';
import { cylSourceCode } from './cyl-source-text.mjs';

const read = (p) => readFile(new URL(p, import.meta.url), 'utf8');
const content = cylSourceCode(await read('../src/main/ets/demo/ParityBatch5Content.ets'));
const suite = cylSourceCode(await read('../src/ohosTest/ets/test/ParityBatch5.test.ets'));
// [EN] The resource directories of the ohosTest target (relative to entry/): the test HAP has only the files under them.
// [CN] ohosTest target 的资源目录（相对 entry/）：测试 HAP 只包含这些目录下的文件。
const profile = JSON.parse(cylSourceCode(await read('../build-profile.json5')).replace(/,(\s*[\]}])/g, '$1'));
const ohosTestDirs = profile.targets.find((target) => target.name === 'ohosTest').resource.directories;
const strings = JSON.parse(await read('../../../../scripts/harmonyos-l10n.json'));

const ITEMS = [
  { kind: 'gif', engine: 'CYLAnimatedItemGIF', file: 'gif/cyl_tab_sample_animated.gif' },
  { kind: 'svga', engine: 'CYLAnimatedItemSVGA', file: 'svga/tab_home.svga' },
];

for (const { kind, engine, file } of ITEMS) {
  test(`the ${kind} item: engine registered, sample present, labels and buttons with ids`, () => {
    assert.match(content, new RegExp(`\\b${engine}\\.register\\(\\);`));
    assert.ok(content.includes(`animationUrl: '${file}'`), `plays ${file}`);
    const main = new URL(`../src/main/resources/rawfile/${file}`, import.meta.url);
    assert.ok(existsSync(main), `${file} exists`);
    const copy = ohosTestDirs.map((dir) => new URL(`../${dir}/rawfile/${file}`, import.meta.url)).find((url) => existsSync(url));
    assert.ok(copy !== undefined, `${file} is under a resource directory of the ohosTest target`);
    assert.ok(readFileSync(copy).equals(readFileSync(main)), `the ohosTest copy of ${file} is the same file`);
    for (const part of ['item', 'progress', 'playing', 'stop', 'last', 'restart']) {
      assert.equal(content.split(`.id('cyl-p5-${kind}-${part}')`).length - 1, 1, `cyl-p5-${kind}-${part} is set once`);
    }
    for (const [part, call] of [['stop', 'stopAnimation'], ['last', 'showAnimationLastFrame'], ['restart', 'restartAnimation']]) {
      assert.match(content, new RegExp(`\\.id\\('cyl-p5-${kind}-${part}'\\)\\.onClick\\(\\(\\) => \\{\\s*this\\.${kind}Controller\\.${call}\\(\\);`));
    }
  });

  test(`the ${kind} item has its ohosTest case`, () => {
    assert.ok(suite.includes(`it('a ${kind.toUpperCase()} item shows its last frame and stops on 0`), 'the case title');
    assert.ok(suite.includes(`cylLastFrameThenStop(driver, '${kind}')`), 'the case runs the shared steps');
  });
}

// [EN] A player without frames reads like a stopped one, so the cases must see the item play after Restart, before Last frame.
// [CN] 没有帧的播放器读起来与已停止的一样，所以用例必须在“最后一帧”之前看到条目在“重新开始”后播放。
test('the shared steps require playing and a moving progress after Restart, before Last frame', () => {
  const start = suite.indexOf('async function cylLastFrameThenStop(');
  const steps = suite.slice(start, suite.indexOf('export default function', start));
  const order = ['-restart`)', "playing === 'true'", 'cylReadMoved(driver, `cyl-p5-${kind}-progress`, first,', 'moved !== first', '-last`)'];
  const at = order.map((text) => steps.indexOf(text));
  assert.ok(at.every((index) => index >= 0), `all steps are there: ${at}`);
  assert.deepEqual(at, [...at].sort((a, b) => a - b), 'in this order');
});

test('the new strings are in the three HarmonyOS tables', () => {
  for (const key of ['a GIF item and an SVGA item, selected and looping', 'GIF item', 'SVGA item']) {
    assert.ok(content.includes(`CYLLocalizedString('${key}')`), `the page uses ${key}`);
    for (const lang of ['en', 'zh-Hans', 'zh-Hant']) assert.ok(strings[lang][key], `${lang}: ${key}`);
  }
});
