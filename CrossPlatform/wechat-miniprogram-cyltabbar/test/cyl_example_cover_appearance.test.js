// [EN] The example's Home cover has a light and a dark image, as the iOS example (docs/instructions/examples.md).
// [CN] 示例首页封面与 iOS 示例一样有浅色与深色两张图（docs/instructions/examples.md）。
const test = require('node:test');
const assert = require('node:assert');
const fs = require('fs');
const path = require('path');
const { cylCoverImage } = require('../example/miniprogram/utils/cyl_demo_skins.js');

const objc = path.join(__dirname, '..', 'example', 'miniprogram', 'shared', 'objc');
const iosSets = path.join(__dirname, '..', '..', '..', 'Example', 'Images.xcassets', 'TabBarIcon');

test('dark mode shows the dark cover, light mode and a cover without a dark image show the light one', () => {
  const cover = { image: '/light.png', darkImage: '/dark.png' };
  assert.strictEqual(cylCoverImage(cover, 'dark'), '/dark.png');
  assert.strictEqual(cylCoverImage(cover, 'light'), '/light.png');
  assert.strictEqual(cylCoverImage({ image: '/light.png' }, 'dark'), '/light.png');
  assert.strictEqual(cylCoverImage(null, 'dark'), undefined);
});

test('the dark cover is the iOS dark image', () => {
  const dark = fs.readFileSync(path.join(objc, 'home_select_cover_dark.png'));
  assert.ok(dark.equals(fs.readFileSync(path.join(iosSets, 'home_select_cover_dark.imageset', 'home_select_cover_ios_dark@3x.png'))));
});
