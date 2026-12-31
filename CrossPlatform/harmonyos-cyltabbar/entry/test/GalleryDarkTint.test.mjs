// [EN] Guards the dark-mode legibility of the gallery tab icons (pages/GalleryScene.ets): the PNG icons of the scenes are dark ink, so on the dark classic bar
//      '#1C1C1E' (the library's unset bar color in dark mode) an icon drawn as it is falls below 3:1. The test decodes every normal icon the gallery lists, measures
//      its ink against the dark bar with the WCAG formula of `cylAnimatedItemContrast` (CYLAnimatedItemColors.ts), and requires that every icon below 3:1 is drawn as a
//      template (the controller gets `iconRenderingMode: 'template'`) or has a dark image. It also requires an `unselectedColor` for FlatDesign and Liquid Glass.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/GalleryDarkTint.test.mjs
// [CN] 守护场景展示 Tab 图标（pages/GalleryScene.ets）在深色模式下的可辨识度：场景中的 PNG 图标是深色墨迹，在深色经典 TabBar '#1C1C1E'（库在深色模式下未设置背景时的颜色）上
//      按原样绘制会低于 3:1。本测试解码场景展示列出的每个普通图标，按 `cylAnimatedItemContrast`（CYLAnimatedItemColors.ts）的 WCAG 公式测量墨迹相对深色 TabBar 的对比度，
//      并要求每个低于 3:1 的图标被作为模板绘制（控制器收到 `iconRenderingMode: 'template'`）或有深色图片。同时要求扁平样式与液态玻璃有 `unselectedColor`。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/entry/test/GalleryDarkTint.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';
import { inflateSync } from 'node:zlib';
import { cylSourceCode } from './cyl-source-text.mjs';

const entry = (p) => new URL(`../${p}`, import.meta.url);
const source = cylSourceCode(readFileSync(entry('src/main/ets/pages/GalleryScene.ets'), 'utf8'));
const DARK_BAR = [0x1C, 0x1C, 0x1E];

// [EN] Decodes an 8-bit PNG (gray, gray+alpha, RGB, RGBA, palette) to RGBA. [CN] 把 8 位 PNG（灰度、灰度+透明度、RGB、RGBA、调色板）解码为 RGBA。
function decodePng(buffer) {
  assert.equal(buffer.subarray(1, 4).toString('latin1'), 'PNG');
  let offset = 8;
  let header;
  let palette = Buffer.alloc(0);
  let transparency = Buffer.alloc(0);
  const parts = [];
  while (offset < buffer.length) {
    const length = buffer.readUInt32BE(offset);
    const type = buffer.subarray(offset + 4, offset + 8).toString('latin1');
    const data = buffer.subarray(offset + 8, offset + 8 + length);
    if (type === 'IHDR') header = { width: data.readUInt32BE(0), height: data.readUInt32BE(4), depth: data[8], color: data[9], interlace: data[12] };
    if (type === 'PLTE') palette = data;
    if (type === 'tRNS') transparency = data;
    if (type === 'IDAT') parts.push(data);
    offset += 12 + length;
  }
  assert.equal(header.depth, 8, 'only 8-bit PNG files are supported');
  assert.equal(header.interlace, 0, 'interlaced PNG files are not supported');
  const channels = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[header.color];
  const stride = header.width * channels;
  const raw = inflateSync(Buffer.concat(parts));
  const pixels = Buffer.alloc(stride * header.height);
  for (let y = 0; y < header.height; y++) {
    const filter = raw[y * (stride + 1)];
    for (let x = 0; x < stride; x++) {
      const value = raw[y * (stride + 1) + 1 + x];
      const left = x >= channels ? pixels[y * stride + x - channels] : 0;
      const up = y > 0 ? pixels[(y - 1) * stride + x] : 0;
      const upLeft = x >= channels && y > 0 ? pixels[(y - 1) * stride + x - channels] : 0;
      let predictor = 0;
      if (filter === 1) predictor = left;
      else if (filter === 2) predictor = up;
      else if (filter === 3) predictor = (left + up) >> 1;
      else if (filter === 4) {
        const p = left + up - upLeft;
        const pa = Math.abs(p - left);
        const pb = Math.abs(p - up);
        const pc = Math.abs(p - upLeft);
        predictor = pa <= pb && pa <= pc ? left : pb <= pc ? up : upLeft;
      }
      pixels[y * stride + x] = (value + predictor) & 0xFF;
    }
  }
  const rgba = [];
  for (let i = 0; i < header.width * header.height; i++) {
    const p = i * channels;
    if (header.color === 6) rgba.push([pixels[p], pixels[p + 1], pixels[p + 2], pixels[p + 3]]);
    else if (header.color === 2) rgba.push([pixels[p], pixels[p + 1], pixels[p + 2], 255]);
    else if (header.color === 0) rgba.push([pixels[p], pixels[p], pixels[p], 255]);
    else if (header.color === 4) rgba.push([pixels[p], pixels[p], pixels[p], pixels[p + 1]]);
    else rgba.push([palette[pixels[p] * 3], palette[pixels[p] * 3 + 1], palette[pixels[p] * 3 + 2], pixels[p] < transparency.length ? transparency[pixels[p]] : 255]);
  }
  return rgba;
}

// [EN] The WCAG relative luminance, the same formula as cylAnimatedItemContrast. [CN] WCAG 相对亮度，与 cylAnimatedItemContrast 的公式相同。
function luminance([r, g, b]) {
  const linear = (v) => { const c = v / 255; return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); };
  return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b);
}

function contrast(first, second) {
  const a = luminance(first);
  const b = luminance(second);
  return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
}

// [EN] The ink of an icon: the mean color of its pixels with alpha of at least 128, weighted by alpha. [CN] 图标的墨迹：透明度至少 128 的像素的平均颜色，按透明度加权。
function ink(pixels) {
  let weight = 0;
  const sum = [0, 0, 0];
  for (const [r, g, b, a] of pixels) {
    if (a >= 128) { sum[0] += r * a; sum[1] += g * a; sum[2] += b * a; weight += a; }
  }
  assert.ok(weight > 0, 'an icon without opaque pixels');
  return sum.map((v) => v / weight);
}

// [EN] The `$r('app.media.<name>')` names of the `const ICONS` list of the gallery page, in order. [CN] 场景展示页面 `const ICONS` 列表中的 `$r('app.media.<name>')` 名称，按顺序。
const listed = /const ICONS: Resource\[\] = \[([\s\S]*?)\];/.exec(source);
assert.ok(listed, 'GalleryScene.ets lists const ICONS');
const names = [...new Set([...listed[1].matchAll(/app\.media\.(\w+)/g)].map((m) => m[1]))];

test('the gallery lists its normal icons and every file exists', () => {
  assert.ok(names.length >= 8, `${names.length} icons listed`);
  for (const name of names) assert.ok(existsSync(entry(`src/main/resources/base/media/${name}.png`)), `${name}.png exists`);
});

test('every gallery icon below 3:1 on the dark bar is drawn as a template or has a dark image', () => {
  const drawnAsTemplate = /iconRenderingMode:\s*[^,\n]*'template'/.test(source);
  const hasDarkImage = /darkImage\s*:/.test(source);
  for (const name of names) {
    const ratio = contrast(ink(decodePng(readFileSync(entry(`src/main/resources/base/media/${name}.png`)))), DARK_BAR);
    if (ratio < 3) {
      assert.ok(drawnAsTemplate || hasDarkImage, `${name}.png is ${ratio.toFixed(2)}:1 on #1C1C1E and GalleryScene.ets passes neither iconRenderingMode 'template' nor a darkImage`);
    }
  }
});

test('the gallery passes an unselectedColor for FlatDesign and Liquid Glass', () => {
  assert.match(source, /unselectedColor:[^]*?CYLFlatDesignUnselectedColor[^]*?CYLLiquidGlassUnselectedColor/);
});
