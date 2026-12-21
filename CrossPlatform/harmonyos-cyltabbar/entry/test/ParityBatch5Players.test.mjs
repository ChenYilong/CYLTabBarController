// [EN] Static check of the GIF and SVGA items of the parity batch 5 demo content: the engines are registered, the sample files exist, each
//      button calls its controller method, the strings are in scripts/harmonyos-l10n.json and the two ohosTest cases exist. It does not run
//      the page (that needs the emulator). UNVERIFIED on a device (static, 2026-12-21).
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/ParityBatch5Players.test.mjs
// [CN] 对等批次 5 演示内容中 GIF 与 SVGA 条目的静态检查：引擎已注册、示例文件存在、每个按钮调用对应的控制器方法、文字在
//      scripts/harmonyos-l10n.json 中，且两个 ohosTest 用例存在。不运行页面（需要模拟器）。未在设备上验证（静态编写，2026-12-21）。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/entry/test/ParityBatch5Players.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync } from 'node:fs';
import { readFile } from 'node:fs/promises';
import { cylSourceCode } from './cyl-source-text.mjs';

const read = (p) => readFile(new URL(p, import.meta.url), 'utf8');
const content = cylSourceCode(await read('../src/main/ets/demo/ParityBatch5Content.ets'));
const suite = cylSourceCode(await read('../src/ohosTest/ets/test/ParityBatch5.test.ets'));
const strings = JSON.parse(await read('../../../../scripts/harmonyos-l10n.json'));

const ITEMS = [
  { kind: 'gif', engine: 'CYLAnimatedItemGIF', file: 'gif/cyl_tab_sample_animated.gif' },
  { kind: 'svga', engine: 'CYLAnimatedItemSVGA', file: 'svga/tab_home.svga' },
];

for (const { kind, engine, file } of ITEMS) {
  test(`the ${kind} item: engine registered, sample present, labels and buttons with ids`, () => {
    assert.match(content, new RegExp(`\\b${engine}\\.register\\(\\);`));
    assert.ok(content.includes(`animationUrl: '${file}'`), `plays ${file}`);
    assert.ok(existsSync(new URL(`../src/main/resources/rawfile/${file}`, import.meta.url)), `${file} exists`);
    for (const part of ['item', 'progress', 'playing', 'stop', 'last']) {
      assert.equal(content.split(`.id('cyl-p5-${kind}-${part}')`).length - 1, 1, `cyl-p5-${kind}-${part} is set once`);
    }
    for (const [part, call] of [['stop', 'stopAnimation'], ['last', 'showAnimationLastFrame']]) {
      assert.match(content, new RegExp(`\\.id\\('cyl-p5-${kind}-${part}'\\)\\.onClick\\(\\(\\) => \\{\\s*this\\.${kind}Controller\\.${call}\\(\\);`));
    }
  });

  test(`the ${kind} item has its ohosTest case`, () => {
    assert.ok(suite.includes(`it('a ${kind.toUpperCase()} item shows its last frame and stops on 0`), 'the case title');
    assert.ok(suite.includes(`cylLastFrameThenStop(driver, '${kind}')`), 'the case runs the shared steps');
  });
}

test('the new strings are in the three HarmonyOS tables', () => {
  for (const key of ['a GIF item and an SVGA item, selected and looping', 'GIF item', 'SVGA item']) {
    assert.ok(content.includes(`CYLLocalizedString('${key}')`), `the page uses ${key}`);
    for (const lang of ['en', 'zh-Hans', 'zh-Hant']) assert.ok(strings[lang][key], `${lang}: ${key}`);
  }
});
