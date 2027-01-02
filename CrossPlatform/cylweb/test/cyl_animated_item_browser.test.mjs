// [EN] Measures the element in a real browser: headless Edge or Chrome over the DevTools protocol, no dependencies. Skipped
//      when neither is installed (set CYL_BROWSER to another Chromium binary).
// [CN] 在真实浏览器中测量元素：通过 DevTools 协议驱动无界面 Edge / Chrome，无依赖。都未安装时跳过（可用 CYL_BROWSER 指定其他 Chromium）。
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { cylOpenBrowser, cylBrowserPath } from './cyl_browser.mjs';

const skip = cylBrowserPath() ? false : 'no Chromium browser found';
let page;

const items = `
  <cyl-animated-item id="glass" title="Get started" item-background-style="liquidGlass" style="width:200px"></cyl-animated-item>
  <cyl-animated-item id="flat" title="Flat" item-background-color="#ff0000" style="width:200px"></cyl-animated-item>
  <cyl-animated-item id="off" title="Off" item-background-style="liquidGlass" enabled="false" style="width:200px"></cyl-animated-item>
  <cyl-animated-item id="wide" title="Wide" item-background-style="liquidGlass" style="width:600px"></cyl-animated-item>`;

before(async () => {
  if (skip) return;
  page = await cylOpenBrowser(items);
});
after(async () => { await page?.close(); });

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const rect = (id) => page.run(`(() => { const r = document.getElementById('${id}').getBoundingClientRect(); return { x: r.x, y: r.y, w: r.width, h: r.height }; })()`);
const centre = (r) => ({ x: r.x + r.w / 2, y: r.y + r.h / 2 });
const layer = (id, name, property) => page.run(`getComputedStyle(document.getElementById('${id}').shadowRoot.querySelector('.${name}')).${property}`);

// [EN] Frames come late on a busy machine: wait for the state, up to 5 s, then assert it. [CN] 机器繁忙时帧会延后：等待状态出现（最多 5 秒）后再断言。
async function until(check) {
  // [EN] A spring passes through its target on the way to the overshoot: the state must still hold 300 ms later. [CN] 弹簧过冲途中会经过目标值：300 毫秒后仍须成立。
  for (let i = 0; i < 20; i++) {
    if (await check()) {
      await wait(300);
      if (await check()) return;
    }
    await wait(50);
  }
}

async function press(id, hold = 900) {
  const rest = await rect(id);
  const at = centre(rest);
  await page.mouse('mouseMoved', at.x, at.y);
  await wait(500);
  await page.mouse('mousePressed', at.x, at.y);
  await wait(hold);
  return { rest, at };
}

async function release(at) {
  await page.mouse('mouseReleased', at.x, at.y);
  await page.mouse('mouseMoved', 0, 700);
  await wait(1500);
}

test('glass at rest: capsule, default tint, blur, rim, 44 high, inset 14 more than flat', { skip }, async () => {
  assert.equal((await rect('glass')).h, 44);
  assert.equal(await layer('glass', 'cyl-background', 'backgroundColor'), 'rgba(225, 222, 220, 0.1)');
  assert.equal(await layer('glass', 'cyl-background', 'backdropFilter'), 'blur(16px) saturate(1.6) brightness(1.05)');
  assert.equal(await layer('glass', 'cyl-background', 'borderTopWidth'), '1px');
  assert.equal(await layer('glass', 'cyl-background', 'borderRadius'), '1000px');
  assert.equal(await page.run(`getComputedStyle(document.getElementById('glass')).paddingLeft`), '18px');
  assert.equal(await page.run(`getComputedStyle(document.getElementById('flat')).paddingLeft`), '4px');
  assert.equal(await layer('flat', 'cyl-background', 'backdropFilter'), 'none');
});

test('dark: white 4% tint and the fainter rim', { skip }, async () => {
  await page.media({ 'prefers-color-scheme': 'dark' });
  // [EN] The change event comes with the next rendered frame, late on a busy machine. [CN] change 事件随下一帧到达，机器繁忙时会延后。
  for (let i = 0; i < 60 && await layer('glass', 'cyl-background', 'backgroundColor') !== 'rgba(255, 255, 255, 0.04)'; i++) await wait(50);
  assert.equal(await layer('glass', 'cyl-background', 'backgroundColor'), 'rgba(255, 255, 255, 0.04)');
  assert.equal(await layer('glass', 'cyl-background', 'borderTopColor'), 'rgba(255, 255, 255, 0.22)');
  await page.media({ 'prefers-color-scheme': 'light' });
});

test('hover swells the glass to 1.04 and lets go when the pointer leaves', { skip }, async () => {
  const rest = await rect('glass');
  await page.mouse('mouseMoved', centre(rest).x, centre(rest).y);
  await until(async () => Math.abs((await rect('glass')).w / rest.w - 1.04) < 0.003);
  assert.ok(Math.abs((await rect('glass')).w / rest.w - 1.04) < 0.003, 'hover');
  await page.mouse('mouseMoved', 0, 700);
  await until(async () => Math.abs((await rect('glass')).w - 200) < 0.1);
  assert.ok(Math.abs((await rect('glass')).w - 200) < 0.1);
});

test('a wide item hovers to no more than 6 px a side', { skip }, async () => {
  const at = centre(await rect('wide'));
  await page.mouse('mouseMoved', at.x, at.y);
  await until(async () => Math.abs((await rect('wide')).w - 612) < 0.5);
  assert.ok(Math.abs((await rect('wide')).w - 612) < 0.5);
  await page.mouse('mouseMoved', 0, 700);
});

test('a pressed glass button stays still, as iOS: no swell past the hover, no light, no pull', { skip }, async () => {
  const at = centre(await rect('glass'));
  await page.mouse('mouseMoved', at.x, at.y);
  await until(async () => Math.abs((await rect('glass')).w / 200 - 1.04) < 0.003);
  const hovered = await rect('glass');
  await page.mouse('mousePressed', at.x, at.y);
  await wait(900);
  const held = await rect('glass');
  // [EN] 1 px tolerance: the hover spring may still sit a fraction of a pixel off 1.04; a press swell is 4 px or more. [CN] 容差 1 像素：悬停弹簧可能仍差零点几像素；按下放大至少 4 像素。
  assert.ok(Math.abs(held.w - hovered.w) < 1, 'the width does not grow with the press');
  assert.ok(Math.abs(centre(held).x - centre(hovered).x) < 0.5, 'the glass is not pulled on press');
  assert.equal(await page.run(`!!document.getElementById('glass').shadowRoot.querySelector('.cyl-light')`), false, 'no light layer');
  // [EN] Drag the held pointer past the glass edge: a pull would move the centre. [CN] 按住指针拖出玻璃边缘：若有拉动，中心会移动。
  await page.mouse('mouseMoved', at.x + 300, at.y);
  await wait(900);
  assert.ok(Math.abs(centre(await rect('glass')).x - centre(held).x) < 0.5, 'the glass is not pulled by a held pointer');
  await release(at);
});

test('a flat item and a disabled item do not move', { skip }, async () => {
  for (const id of ['flat', 'off']) {
    const { rest, at } = await press(id, 400);
    assert.equal((await rect(id)).w, rest.w, id);
    await release(at);
  }
});

test('with reduced motion nothing moves, hover or press', { skip }, async () => {
  await page.media({ 'prefers-reduced-motion': 'reduce' });
  const { rest, at } = await press('glass', 300);
  await wait(400);
  assert.equal((await rect('glass')).w, rest.w);
  await release(at);
  await page.media({ 'prefers-reduced-motion': 'no-preference' });
});

test('click fires on release inside, not outside, not when disabled; Enter and Space click', { skip }, async () => {
  await page.run(`window.clicks = 0; for (const id of ['glass', 'off']) document.getElementById(id).addEventListener('click', () => window.clicks++)`);
  const clicks = () => page.run('window.clicks');
  let { at } = await press('glass', 100);
  await release(at);
  assert.equal(await clicks(), 1);
  ({ at } = await press('glass', 100));
  await page.mouse('mouseMoved', at.x + 500, at.y, 1);
  await release({ x: at.x + 500, y: at.y });
  assert.equal(await clicks(), 1);
  ({ at } = await press('off', 100));
  await release(at);
  await page.run(`document.getElementById('off').click()`);
  assert.equal(await clicks(), 1);
  await page.run(`document.getElementById('glass').focus()`);
  await page.key('Enter');
  await page.key(' ');
  assert.equal(await clicks(), 3);
});

test('accessibility: a button named by its title, disabled and current states', { skip }, async () => {
  const attribute = (id, name) => page.run(`document.getElementById('${id}').getAttribute('${name}')`);
  assert.equal(await attribute('glass', 'role'), 'button');
  assert.equal(await attribute('glass', 'tabindex'), '0');
  assert.equal(await attribute('glass', 'aria-label'), 'Get started');
  assert.equal(await attribute('off', 'aria-disabled'), 'true');
  await page.run(`document.getElementById('glass').selected = true`);
  assert.equal(await attribute('glass', 'aria-current'), 'true');
});

test('icon to title spacing is 4 px, horizontal and vertical, as iOS', { skip }, async () => {
  const gaps = await page.run(`['horizontal', 'vertical'].map((axis) => {
    const item = document.getElementById('glass');
    item.image = 'data:image/svg+xml,<svg xmlns="http://www.w3.org/2000/svg"/>';
    item.axis = axis;
    const image = item.shadowRoot.querySelector('img').getBoundingClientRect();
    const title = item.shadowRoot.querySelector('.cyl-title').getBoundingClientRect();
    return Math.round(axis === 'vertical' ? title.top - image.bottom : title.left - image.right);
  })`);
  assert.deepEqual(gaps, [4, 4]);
});

test('the highlighted colour replaces the background while pressed, 0.75 on glass, as iOS', { skip }, async () => {
  const color = (id) => layer(id, 'cyl-background', 'backgroundColor');
  for (const id of ['glass', 'flat']) await page.run(`document.getElementById('${id}').itemHighlightedBackgroundColor = '#0000ff'`);
  for (const [id, pressed] of [['glass', 'color(srgb 0 0 1 / 0.75)'], ['flat', 'rgb(0, 0, 255)']]) {
    const rest = await color(id);
    const { at } = await press(id, 100);
    assert.equal(await color(id), pressed);
    await release(at);
    assert.equal(await color(id), rest);
  }
});

test('Space clicks a flat item', { skip }, async () => {
  await page.run(`window.spaces = 0; document.getElementById('flat').addEventListener('click', () => window.spaces++); document.getElementById('flat').focus()`);
  await page.key(' ');
  assert.equal(await page.run('window.spaces'), 1);
});

test('title 15 px, label colour, blue while selected, as iOS; a page colour wins', { skip }, async () => {
  const look = () => page.run(`(() => { const s = getComputedStyle(document.getElementById('wide').shadowRoot.querySelector('.cyl-title')); return [s.fontSize, s.color]; })()`);
  assert.deepEqual(await look(), ['15px', 'rgb(0, 0, 0)']);
  await page.run(`document.getElementById('wide').selected = true`);
  assert.deepEqual(await look(), ['15px', 'rgb(0, 136, 255)']);
  await page.run(`document.getElementById('wide').style.color = 'rgb(1, 2, 3)'`);
  assert.deepEqual(await look(), ['15px', 'rgb(1, 2, 3)']);
  await page.run(`const w = document.getElementById('wide'); w.style.color = ''; w.selected = false`);
});
