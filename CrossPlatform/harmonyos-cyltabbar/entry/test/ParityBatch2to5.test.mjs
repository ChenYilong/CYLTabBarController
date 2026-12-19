// [EN] Static check of the parity batches 2 to 5 demo page: it is registered, reachable from Index, and uses every member it is meant to
//      exercise, each control with an id. It does not run the page (that needs the emulator).
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/ParityBatch2to5.test.mjs
// [CN] 对等批次 2 至 5 演示页的静态检查：页面已注册、可从 Index 进入，并使用它要演示的每个成员，每个控件都有 id。不运行页面（需要模拟器）。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const read = (p) => readFile(new URL(p, import.meta.url), 'utf8');
const page = await read('../src/main/ets/pages/ParityBatch2to5.ets');
const index = await read('../src/main/ets/pages/Index.ets');
const pages = JSON.parse(await read('../src/main/resources/base/profile/main_pages.json'));

test('the page is registered and reachable', () => {
  assert.ok(pages.src.includes('pages/ParityBatch2to5'));
  assert.ok(index.includes("this.push('pages/ParityBatch2to5'"));
});

test('the page uses every member of batches 2 to 5', () => {
  const members = [
    'animationReady', 'animationFailed', 'animationRestartCount', 'countdownState', 'countdownRemainingSeconds',
    'alignment: CYLAnimatedItemAlignment.Leading', 'contentInsetTop', 'contentInsetLeft', 'accessoryWidth', 'accessoryHeight',
    'iconHidden: true', 'dragMovesView: true', 'shouldBeginDrag', 'onItemDragEndWithCancel', 'stopAnimation()', 'showAnimationLastFrame()',
  ];
  for (const m of members) assert.ok(page.includes(m), `uses ${m}`);
});

const PAGE_IDS = ['cyl-all-p2-readout-item', 'cyl-all-p2-read', 'cyl-all-p2-restart', 'cyl-all-p2-readout', 'cyl-all-p2-countdown', 'cyl-all-p2-cd-start',
  'cyl-all-p2-cd-read', 'cyl-all-p2-cd-reset', 'cyl-all-p2-cd-readout', 'cyl-all-p3-align-center', 'cyl-all-p3-align-leading', 'cyl-all-p3-inset-0',
  'cyl-all-p3-inset-8-16', 'cyl-all-p3-accessory-18', 'cyl-all-p3-accessory-28', 'cyl-all-p3-icon-shown', 'cyl-all-p3-icon-hidden', 'cyl-all-p4-drag-item',
  'cyl-all-p4-veto', 'cyl-all-p4-drag-log', 'cyl-all-p5-hold-item', 'cyl-all-p5-stop', 'cyl-all-p5-last', 'cyl-all-p5-restart'];

test('the page has exactly the expected ids, each with the cyl-all-pN- prefix', () => {
  const own = [...page.matchAll(/\.id\('(cyl-[^']+)'\)/g)].map((m) => m[1]).filter((id) => id !== 'cyl-back');
  for (const id of own) assert.match(id, /^cyl-all-p[2-5]-/, `${id} has the prefix`);
  assert.deepEqual([...own].sort(), [...PAGE_IDS].sort());
});

// [EN] The ids of this page all start with `cyl-all-pN-`, except `cyl-back`, which the test skips, so none of them equals an id of the per-batch Content pages that the ohosTest
//      suites look up (`cyl-p2-restart`, `cyl-p3-icon-hidden`, ...).
// [CN] 本页的 id 全部以 `cyl-all-pN-` 开头（`cyl-back` 除外，测试跳过它），因此与 ohosTest 用例查找的各批次 Content 页面的 id（`cyl-p2-restart`、`cyl-p3-icon-hidden` 等）都不相同。
test('no id of the page is used by a per-batch Content page', async () => {
  const own = [...page.matchAll(/\.id\('([^']+)'\)/g)].map((m) => m[1]).filter((id) => id !== 'cyl-back');
  assert.ok(own.length >= 24, `found ${own.length} ids`);
  for (const id of own) assert.ok(id.startsWith('cyl-all-p'), `${id} starts with cyl-all-p`);
  for (const n of [2, 3, 4, 5]) {
    const content = await read(`../src/main/ets/demo/ParityBatch${n}Content.ets`);
    for (const id of own) assert.ok(!content.includes(`'${id}'`), `${id} is not in ParityBatch${n}Content`);
  }
});
