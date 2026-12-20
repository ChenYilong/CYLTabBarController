// [EN] Unit tests of the image a tab shows (CYLTabImagePick.ts), the rule of Android (night mode, per state:
//      the dark image replaces the image, the selected dark image replaces the selected image, a missing selected image is the image): every state takes its own dark image
//      on a dark bar; a state without a dark image keeps its light image; a tab without a selected image shows its (dark) image when selected.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLTabImagePick.test.mjs
// [CN] 单元测试：Tab 显示哪张图片（CYLTabImagePick.ts），规则同 Android（夜间模式，按状态：深色图替换图片，选中深色图替换选中图，缺少选中图时取图片）：
//      深色 TabBar 上每个状态取自己的深色图；没有深色图的状态保持浅色图；没有选中图的 Tab 选中时显示（深色的）图片。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLTabImagePick.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import './cyl-ts-import.mjs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const { cylPickTabImage } = await import('../src/main/ets/CYLTabImagePick.ts');

test('a light bar always shows the light images', () => {
  assert.equal(cylPickTabImage(false, false, 'n', 's', 'dn', 'ds'), 'n');
  assert.equal(cylPickTabImage(false, true, 'n', 's', 'dn', 'ds'), 's');
});

test('a dark bar shows the dark image of each state', () => {
  assert.equal(cylPickTabImage(true, false, 'n', 's', 'dn', 'ds'), 'dn');
  assert.equal(cylPickTabImage(true, true, 'n', 's', 'dn', 'ds'), 'ds');
});

test('only a dark image is set: the selected tab keeps its own light selected image', () => {
  assert.equal(cylPickTabImage(true, true, 'n', 's', 'dn', undefined), 's');
});

test('only a dark image is set and there is no selected image: the selected tab shows the dark image', () => {
  assert.equal(cylPickTabImage(true, true, 'n', undefined, 'dn', undefined), 'dn');
});

test('only a selected dark image is set: the unselected tab keeps its light image', () => {
  assert.equal(cylPickTabImage(true, false, 'n', 's', undefined, 'ds'), 'n');
});

test('without any dark image a dark bar shows the light images', () => {
  assert.equal(cylPickTabImage(true, true, 'n', undefined, undefined, undefined), 'n');
  assert.equal(cylPickTabImage(true, false, 'n', 's', undefined, undefined), 'n');
});

test('a dark bar, selected, no light selected image: the selected dark image alone is used', () => {
  assert.equal(cylPickTabImage(true, true, 'n', undefined, 'dn', 'ds'), 'ds');
});

// [EN] An empty dark image is unset (iOS and Android keep the light image); a name that only looks odd is not special. [CN] 空的深色图视为未设置（iOS、Android 保持浅色图）；只是看起来怪的名称没有特殊处理。
test('an empty dark image is unset in both states', () => {
  assert.equal(cylPickTabImage(true, false, 'n', 's', '', ''), 'n');
  assert.equal(cylPickTabImage(true, true, 'n', 's', '', ''), 's');
  assert.equal(cylPickTabImage(true, true, 'n', undefined, '', ''), 'n');
  assert.equal(cylPickTabImage(true, true, 'n', 's', 'dn', ''), 's');
  assert.equal(cylPickTabImage(true, false, 'n', 's', '', 'ds'), 'n');
  assert.equal(cylPickTabImage(true, false, 'n', 's', ' ', ' '), ' ');
});

test('cylIcon picks the static image through cylPickTabImage', () => {
  const source = cylSourceCode(readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8'));
  assert.match(source, /cylPickTabImage\(this\.cylIsDarkBar\(\), selected, item\.image, item\.selectedImage, item\.darkImage, item\.darkSelectedImage\)/);
});
