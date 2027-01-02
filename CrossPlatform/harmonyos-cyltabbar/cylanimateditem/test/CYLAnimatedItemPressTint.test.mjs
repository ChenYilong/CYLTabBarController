// [EN] A pressed non-countdown HarmonyOS glass item draws its highlight above the glass backdrop effect, so that effect's saturation step does not act on it.
// [CN] 按下的非倒计时鸿蒙玻璃条目把高亮绘制在玻璃背景效果之上，使该效果的饱和度步骤不作用于它。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

test('the non-countdown pressed glass tint is drawn above the glass backdrop effect', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  assert.match(view, /@Builder\s+private cylPressedTintLayer\(\)/);
  assert.match(view, /if \(this\.cylPressedTintDrawn\(\)\) \{\s*this\.cylPressedTintLayer\(\)/);
  const layer = view.slice(view.indexOf('private cylPressedTintLayer()'), view.indexOf('private cylPlacement()'));
  assert.match(layer, /\.backgroundColor\(CYLAnimatedItemBackgroundModifier\.glassTint\(this\.itemHighlightedBackgroundColor as ResourceColor, this\.itemGlassTintAlpha\)\)/);
});

test('a pressed non-countdown glass item replaces its rest tint on the overlay layer', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  const background = view.slice(view.indexOf('private cylItemBackgroundColor()'), view.indexOf('private cylPressedTintDrawn()'));
  assert.match(background, /if \(this\.cylItemGlassDrawn\(\) && !this\.cylIsCountdown\(\)\)\s*\{\s*return Color\.Transparent;/);
});

test('a pressed glass countdown keeps its pressed tint on the glass and does not use the overlay layer', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  const background = view.slice(view.indexOf('private cylItemBackgroundColor()'), view.indexOf('private cylPressedTintDrawn()'));
  assert.match(background, /if \(this\.cylItemGlassDrawn\(\)\)\s*\{\s*return CYLAnimatedItemBackgroundModifier\.glassTint\(this\.itemHighlightedBackgroundColor as ResourceColor, this\.itemGlassTintAlpha\);/);
  const backgroundColor = view.slice(view.indexOf('private cylBackgroundColor()'), view.indexOf('private cylPressedTintDrawn()'));
  assert.match(backgroundColor, /this\.cylPressed && this\.cylEnabled\(\) && this\.cylItemGlassDrawn\(\) &&\s*CYLAnimatedItemColorResolver\.isSet\(this\.itemHighlightedBackgroundColor\)\)\s*\{\s*return this\.cylItemBackgroundColor\(\);\s*\}\s*return CYL_COUNTDOWN_FILL;/);
  assert.match(view, /\.backgroundColor\(this\.cylBackgroundColor\(\)\)/);
  const overlay = view.slice(view.indexOf('private cylPressedTintDrawn()'), view.indexOf('private cylPressedTintMargin()'));
  assert.match(overlay, /this\.cylItemGlassDrawn\(\) && !this\.cylIsCountdown\(\)/);
});

test('numeric padding is negated on every edge of the pressed tint margin', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  const start = view.indexOf('private cylPressedTintMargin()');
  const margin = view.slice(start, view.indexOf('private cylPressedTintLayer()', start));
  assert.match(margin, /if \(typeof padding === 'number'\) \{\s*return \{ top: -padding, bottom: -padding, left: -padding, right: -padding \};\s*\}/);
});

test('the decorative press layer is hidden from accessibility', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  const layer = view.slice(view.indexOf('private cylPressedTintLayer()'), view.indexOf('private cylPlacement()'));
  assert.match(layer, /\.accessibilityLevel\('no'\)/);
});
