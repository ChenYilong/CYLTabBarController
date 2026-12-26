/**
 * [EN] The tab selected at launch shows its last frame instead of playing (iOS #389); source test.
 * [CN] 启动时选中的 Tab 显示最后一帧而不是播放（iOS #389）；源码测试。
 */
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const source = readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8');
const method = (name) => {
  const start = source.indexOf(`  ${name}(): void {`);
  return source.slice(start, source.indexOf('\n  }\n', start));
};

test('the launch tab rests on its last frame until the first selection change, as iOS', () => {
  assert.match(source, /@Link @Watch\('cylOnSelectedIndexChange'\) selectedIndex: number;/);
  assert.match(source, /@State private cylLaunchIndex: number = -1;/);
  // [EN] Not in FlatDesign: iOS plays the launch tab there. [CN] 扁平样式除外：iOS 在该样式下播放启动时选中的 Tab。
  assert.match(method('aboutToAppear'), /this\.cylLaunchIndex = this\.tabBarStyleType === CYLTabBarStyleType\.FlatDesign \? -1 : this\.selectedIndex;/);
  assert.match(method('cylOnSelectedIndexChange'), /this\.cylLaunchIndex = -1;/);
  // [EN] Lottie and SVGA tabs, then Rive tabs through the builder item. [CN] Lottie 与 SVGA Tab，以及经由 builder 条目的 Rive Tab。
  assert.equal(source.match(/showsLastFrameWhenSelected: this\.cylLaunchIndex === index,/g)?.length, 2);
  assert.match(source, /registerHold: \(hold: \(progress: number\) => void\) => \{\s*if \(this\.cylLaunchIndex === index\) \{\s*hold\(1\);/);
});
