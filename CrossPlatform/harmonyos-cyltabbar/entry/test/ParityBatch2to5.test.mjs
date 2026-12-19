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
    'alignment: CYLAnimatedItemAlignment.Leading', 'contentInsetTop', 'contentInsetLeading', 'accessoryWidth', 'accessoryHeight',
    'iconHidden: true', 'dragMovesView: true', 'shouldBeginDrag', 'onItemDragEndWithCancel', 'stopAnimation()', 'showAnimationLastFrame()',
  ];
  for (const m of members) assert.ok(page.includes(m), `uses ${m}`);
});

test('every control has an id for the emulator check', () => {
  const ids = ['cyl-p2-read', 'cyl-p2-readout', 'cyl-p2-cd-start', 'cyl-p2-cd-readout', 'cyl-p3-align-leading', 'cyl-p3-inset-8-16',
    'cyl-p3-accessory-28', 'cyl-p3-icon-hidden', 'cyl-p4-drag-item', 'cyl-p4-veto', 'cyl-p4-drag-log', 'cyl-p5-stop', 'cyl-p5-last', 'cyl-p5-restart'];
  for (const id of ids) assert.ok(page.includes(`'${id}'`), `has ${id}`);
});
