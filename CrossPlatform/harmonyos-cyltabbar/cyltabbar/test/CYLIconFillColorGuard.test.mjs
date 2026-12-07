// [EN] Guard for the HarmonyOS icon tint regressions of 53372bce. Image.fillColor filled the fill="none" inside of outline SVGs
//      (a tinted magnifier became a solid disc), and `.fillColor(undefined)` painted untinted SVGs with the theme foreground color
//      (black in light mode, white in dark). Tinted icons are painted over their alpha (BlendMode.SRC_IN) instead.
//      This reads the source only; the proof is on the device. Run: node --test (in the harmonyos-cyltabbar folder).
// [CN] 防止 53372bce 引入的鸿蒙图标着色回归：Image.fillColor 会填实线条 SVG 的 fill="none" 内部（着色后的放大镜变成实心圆），
//      `.fillColor(undefined)` 则用主题前景色（浅色黑、深色白）绘制未着色的 SVG。着色图标改为在其透明度之上绘制（BlendMode.SRC_IN）。
//      本测试只读源码；实际效果需在设备上验证。运行：在 harmonyos-cyltabbar 目录执行 node --test。
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const files = [
  '../src/main/ets/CYLTabBarController.ets',
  '../../cylanimateditem/src/main/ets/CYLAnimatedItemView.ets',
];

for (const file of files) {
  test(`${file.split('/').pop()}: icons are not tinted with Image.fillColor`, () => {
    const lines = readFileSync(new URL(file, import.meta.url), 'utf8').split(/\r?\n/);
    assert.deepEqual(lines.map((line) => line.trim()).filter((line) => line.startsWith('.fillColor(')), []);
    assert.ok(lines.some((line) => line.includes('.blendMode(BlendMode.SRC_IN)')), 'the tint is painted over the alpha');
  });
}
