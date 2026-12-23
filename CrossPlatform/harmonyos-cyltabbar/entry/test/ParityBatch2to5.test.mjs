// [EN] Static check of the parity batches 2 to 5 demo page: it is registered, reachable from Index, and uses every member it is meant to
//      exercise, each control with an id. The member, id and literal assertions read the page source with its comments removed, and a member counts only
//      when the code uses it (a call, a property read or a prop of the item), not when a displayed text names it.
//      It does not run the page (that needs the emulator).
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/ParityBatch2to5.test.mjs
// [CN] 对等批次 2 至 5 演示页的静态检查：页面已注册、可从 Index 进入，并使用它要演示的每个成员，每个控件都有 id。成员、id 与字面量断言读取去掉注释后的页面源码，
//      成员只有在代码中被使用（调用、属性读取或条目的属性）才算数，显示文字中提到不算。不运行页面（需要模拟器）。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { cylSourceCode } from './cyl-source-text.mjs';

const read = (p) => readFile(new URL(p, import.meta.url), 'utf8');
const rawPage = await read('../src/main/ets/pages/ParityBatch2to5.ets');
const page = cylSourceCode(rawPage); // [EN] comments removed, string literals kept (ids) [CN] 去掉注释，保留字符串字面量（id）
const pageCode = cylSourceCode(rawPage, { blankStrings: true }); // [EN] comments and the text of string literals removed [CN] 去掉注释与字符串字面量的文本
const index = cylSourceCode(await read('../src/main/ets/pages/Index.ets'));
const pages = JSON.parse(await read('../src/main/resources/base/profile/main_pages.json'));

test('the page is registered and reachable', () => {
  assert.ok(pages.src.includes('pages/ParityBatch2to5'));
  assert.ok(index.includes("this.push('pages/ParityBatch2to5'"));
});

// [EN] One entry per member: the pattern matches the usage in the page code (a property read, a prop of the item, a call or a callback prop).
// [CN] 每个成员一条：正则匹配页面代码中的使用方式（属性读取、条目的属性、调用或回调属性）。
const MEMBERS = {
  animationReady: /\.animationReady\b/,
  animationFailed: /\.animationFailed\b/,
  animationRestartCount: /\.animationRestartCount\b/,
  countdownState: /\.countdownState\b/,
  countdownRemainingSeconds: /\.countdownRemainingSeconds\b/,
  'alignment: Leading': /\balignment:\s*CYLAnimatedItemAlignment\.Leading\b/,
  contentInsetTop: /\bcontentInsetTop:\s*8\b/,
  contentInsetLeft: /\bcontentInsetLeft:\s*16\b/,
  accessoryWidth: /\baccessoryWidth:\s*28\b/,
  accessoryHeight: /\baccessoryHeight:\s*28\b/,
  'iconHidden: true': /\biconHidden:\s*true\b/,
  'dragMovesView: true': /\bdragMovesView:\s*true\b/,
  shouldBeginDrag: /\bshouldBeginDrag:\s*\(\)\s*=>/,
  onItemDragEndWithCancel: /\bonItemDragEndWithCancel:\s*\(/,
  'stopAnimation()': /\.stopAnimation\(\)/,
  'showAnimationLastFrame()': /\.showAnimationLastFrame\(\)/,
};

test('the page code uses every member of batches 2 to 5', () => {
  for (const [name, usage] of Object.entries(MEMBERS)) assert.match(pageCode, usage, `the code uses ${name}`);
});

const PAGE_IDS = ['cyl-all-p2-readout-item', 'cyl-all-p2-read', 'cyl-all-p2-restart', 'cyl-all-p2-readout', 'cyl-all-p2-countdown', 'cyl-all-p2-cd-start',
  'cyl-all-p2-cd-read', 'cyl-all-p2-cd-reset', 'cyl-all-p2-cd-readout', 'cyl-all-p3-align-center', 'cyl-all-p3-align-leading', 'cyl-all-p3-inset-0',
  'cyl-all-p3-inset-8-16', 'cyl-all-p3-accessory-18', 'cyl-all-p3-accessory-28', 'cyl-all-p3-icon-shown', 'cyl-all-p3-icon-hidden', 'cyl-all-p4-drag-item',
  'cyl-all-p4-veto', 'cyl-all-p4-drag-log', 'cyl-all-p5-hold-item', 'cyl-all-p5-stop', 'cyl-all-p5-last', 'cyl-all-p5-restart'];

const idCalls = (source) => [...source.matchAll(/\.id\('([^']+)'\)/g)].map((m) => m[1]);

test('the page sets exactly the expected ids with .id(), each once, and cyl-all-back separately', () => {
  const calls = idCalls(page);
  assert.equal(calls.filter((id) => id === 'cyl-all-back').length, 1, 'cyl-all-back is set once');
  const own = calls.filter((id) => id !== 'cyl-all-back');
  assert.deepEqual([...own].sort(), [...PAGE_IDS].sort());
  for (const id of PAGE_IDS) assert.equal(own.filter((x) => x === id).length, 1, `${id} is set once`);
});

test('no string literal (any quote kind) with the cyl-all-pN- prefix in the code is outside the .id() calls', () => {
  const literals = [...page.matchAll(/(['"`])(cyl-all-p[^'"`]*)\1/g)].map((m) => m[2]);
  assert.deepEqual([...literals].sort(), [...PAGE_IDS].sort());
});

// [EN] The ids of this page all start with `cyl-all-pN-`, except `cyl-all-back`, so none of them equals an id of the per-batch Content pages that the
//      ohosTest suites look up (`cyl-p2-restart`, `cyl-p3-icon-hidden`, ...). The Content sources are read with their comments removed.
// [CN] 本页的 id 全部以 `cyl-all-pN-` 开头（`cyl-all-back` 除外），因此与 ohosTest 用例查找的各批次 Content 页面的 id（`cyl-p2-restart`、`cyl-p3-icon-hidden` 等）都不相同。
//      Content 源码按去掉注释后读取。
test('no id of the page is used by a per-batch Content page', async () => {
  for (const n of [2, 3, 4, 5]) {
    const content = cylSourceCode(await read(`../src/main/ets/demo/ParityBatch${n}Content.ets`));
    for (const id of PAGE_IDS) assert.ok(!['\'', '"', '`'].some((q) => content.includes(`${q}${id}${q}`)), `${id} is not in ParityBatch${n}Content`);
  }
});
