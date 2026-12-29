// [EN] A pressed HarmonyOS glass item draws its highlight above the glass backdrop effect, so that effect's saturation step does not act on it.
// [CN] 按下的鸿蒙玻璃条目把高亮绘制在玻璃背景效果之上，使该效果的饱和度步骤不作用于它。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

test('the pressed glass tint is drawn above the glass backdrop effect, not on the node that carries the effect', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  assert.match(view, /@Builder\s+private cylPressedTintLayer\(\)/);
  assert.match(view, /if \(this\.cylPressedTintDrawn\(\)\) \{\s*this\.cylPressedTintLayer\(\)/);
  const background = view.slice(view.indexOf('private cylItemBackgroundColor()'), view.indexOf('private cylPlacement()'));
  assert.doesNotMatch(background, /glassTint\(pressed/);
});

test('a pressed glass item replaces its rest tint, as iOS and Android: the node is transparent and the layer draws the highlight', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  const background = view.slice(view.indexOf('private cylItemBackgroundColor()'), view.indexOf('private cylPressedTintDrawn()'));
  assert.match(background, /cylItemGlassDrawn\(\)\)\s*\{\s*return Color\.Transparent;/);
});

test('the decorative press layer is hidden from accessibility', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  const layer = view.slice(view.indexOf('private cylPressedTintLayer()'), view.indexOf('private cylPlacement()'));
  assert.match(layer, /\.accessibilityLevel\('no'\)/);
});
