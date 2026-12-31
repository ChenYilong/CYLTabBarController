import { test } from 'node:test';
import assert from 'node:assert/strict';
import { sourceLines } from './cyl-source.mjs';

// [EN] ArkUI drags an `Image` by default: a long press on the icon then takes the touch, and the tab gets no click. The device checks it in LiquidGlassSwitch.test.ets; here every image is pinned.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] ArkUI 默认允许拖动 `Image`：长按图标时触摸会被拖动占用，Tab 收不到点击。设备上由 LiquidGlassSwitch.test.ets 检查；此处钉住每一张图片。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
const files = [
  ['CYLTabBarController.ets', 7],
  ['../../../../cylanimateditem/src/main/ets/CYLAnimatedItemView.ets', 3],
  ['../../../../cylanimateditem/src/main/ets/CYLAnimatedItemGIF.ets', 2],
];

for (const [file, count] of files) {
  test(`the system drags no image of ${file.split('/').pop()}`, () => {
    const text = sourceLines(file).map((line) => line.trim()).filter((line) => line !== '').join('\n');
    const images = text.split(/^(?=Image\()/m).slice(1);
    assert.equal(images.length, count);
    for (const image of images) {
      // [EN] The attributes of this image end at the first line that belongs to something else. [CN] 该图片的属性在第一行不属于它的代码处结束。
      assert.match(image, /^Image\((?:[^\n]|\n(?=[?.]))*\n\.draggable\(false\)\n/, image.slice(0, 120));
    }
  });
}
