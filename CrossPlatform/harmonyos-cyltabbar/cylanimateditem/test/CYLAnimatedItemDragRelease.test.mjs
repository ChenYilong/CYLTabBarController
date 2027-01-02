// [EN] A released drag springs back as fast as on iOS (CYLAnimatedItemView.swift). [CN] 松手后的拖动回弹时长与 iOS 相同。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

test('a released drag springs back in 200 ms, as iOS', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  assert.match(view, /private cylSpringBack\(\): void \{[^}]*duration: 200, curve: Curve\.EaseInOut/);
});

test('a pressed countdown item dims its still icon and its title to 0.5, as iOS', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  assert.match(view, /return this\.cylPressed && this\.cylIsCountdown\(\) \? 0\.5 : 1;/);
  assert.equal([...view.matchAll(/\.opacity\(this\.cylAnimationShows\(\) \? 0 : this\.cylPressedContentOpacity\(\)\)/g)].length, 3);
  assert.match(view, /Text\(this\.cylTitleText\(\)\)[\s\S]{0,400}\.opacity\(this\.cylPressedContentOpacity\(\)\)/);
  assert.match(view, /if \(!CYLAnimatedItemColorResolver\.isSet\(this\.itemHighlightedBackgroundColor\) && !this\.cylIsCountdown\(\)\)/);
});

test('on glass the title contrast is judged against the pressed tint, as iOS', async () => {
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  assert.match(view, /private cylGlassContrastTint\(\): ResourceColor \| undefined \{\s*if \(this\.cylPressed && this\.cylEnabled\(\) && CYLAnimatedItemColorResolver\.isSet\(this\.itemHighlightedBackgroundColor\)\)/);
  assert.equal([...view.matchAll(/this\.cylGlassContrastTint\(\), this\.itemGlassTintAlpha|input\.glassTint = this\.cylGlassContrastTint\(\);/g)].length, 3);
});
