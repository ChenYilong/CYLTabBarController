// [EN] The example page, opened from disk as a native host opens it: no server, no network.
// [CN] 从磁盘打开示例页（与原生宿主一致）：无服务器、无网络。
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { cylOpenBrowser, cylBrowserPath } from './cyl_browser.mjs';

const skip = cylBrowserPath() ? false : 'no Chromium browser found';
const example = new URL('../example/index.html', import.meta.url);
let page;

before(async () => { if (!skip) page = await cylOpenBrowser(''); });
after(async () => { await page?.close(); });

const open = (query = '') => page.navigate(example.href + query);
const tabs = (expression) => page.run(`[...document.querySelectorAll('nav cyl-animated-item')].map((item) => ${expression})`);

test('the page loads nothing from the network or an absolute path', async () => {
  const html = await readFile(example, 'utf8');
  assert.doesNotMatch(html.replaceAll('http://www.w3.org/2000/svg', ''), /https?:|(src|href)="\//);
  assert.doesNotMatch(html, /type="module"/);
});

test('from disk: four glass tabs, the first selected', { skip }, async () => {
  await open();
  assert.deepEqual(await tabs('item.drawsLiquidGlass'), [true, true, true, true]);
  assert.deepEqual(await tabs('item.selected'), [true, false, false, false]);
});

test('URL parameters choose the tab, the theme and the style', { skip }, async () => {
  await open('?selected=2&theme=dark&style=flat&gradient=off');
  assert.deepEqual(await tabs('item.selected'), [false, false, true, false]);
  assert.deepEqual(await tabs('item.drawsLiquidGlass'), [false, false, false, false]);
  assert.equal(await page.run(`getComputedStyle(document.documentElement).colorScheme`), 'dark');
  assert.equal(await page.run(`getComputedStyle(document.body).animationName`), 'none');
  await open('?theme=dark');
  assert.equal((await tabs(`getComputedStyle(item.shadowRoot.querySelector('.cyl-background')).backgroundColor`))[0], 'rgba(255, 255, 255, 0.04)');
  await page.media({ 'prefers-color-scheme': 'dark' });
  await open('?theme=light');
  assert.equal((await tabs(`getComputedStyle(item.shadowRoot.querySelector('.cyl-background')).backgroundColor`))[0], 'rgba(225, 222, 220, 0.1)');
  await page.media({ 'prefers-color-scheme': 'light' });
});

test('a click selects the tab, and the switch changes glass to flat', { skip }, async () => {
  await open();
  await page.run(`document.querySelectorAll('nav cyl-animated-item')[1].click()`);
  assert.deepEqual(await tabs('item.selected'), [false, true, false, false]);
  await page.run(`document.getElementById('style').click()`);
  assert.deepEqual(await tabs('item.drawsLiquidGlass'), [false, false, false, false]);
});
