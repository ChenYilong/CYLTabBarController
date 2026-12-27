// [EN] A pressed glass button stays still, as on iOS (CYLAnimatedItemView.swift): no swell, no light, no pull. A press changes only
//      the pressed colour (`itemHighlightedBackgroundColor`) and a countdown's dim.
// [CN] 玻璃按钮按下时保持不动，与 iOS（CYLAnimatedItemView.swift）相同：无鼓起、无光、无拉动。按下只改变按下颜色
//      （`itemHighlightedBackgroundColor`）与倒计时的变淡。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

test('a pressed glass button stays still, as iOS: scale 1.0, no light, no pull offset', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  assert.doesNotMatch(view, /\.scale\(\{[^}]*cylGlass/);
  assert.doesNotMatch(view, /\.translate\(\{[^}]*cylGlass/);
  assert.doesNotMatch(view, /cylGlassLightLayer|CYLAnimatedItemGlassPress/);
});
