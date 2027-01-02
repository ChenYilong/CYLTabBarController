// [EN] CYLPlusImageAlignment.ts: a titled plus image is top aligned only when it is taller than its row, and the component passes the row's
//      height (42 vp minimized Liquid Glass, the bar's height otherwise). Node 22.18+: node --test <this folder>/*.test.mjs
// [CN] CYLPlusImageAlignment.ts：带标题的加号图片只有高于所在行时才靠顶对齐；组件传入的行高为缩小的液态玻璃 42 vp，否则为 TabBar 高度。Node 22.18+。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import './cyl-ts-import.mjs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const { cylPlusImageAlignsTop } = await import('../src/main/ets/CYLPlusImageAlignment.ts');

test('a titled image taller than its row is top aligned', () => {
  assert.equal(cylPlusImageAlignsTop(true, 66, 56), true); // 66 vp in the 56 vp bar
  assert.equal(cylPlusImageAlignsTop(true, 54, 42), true); // the default 54 vp image in the minimized Liquid Glass row (42 vp)
});

test('an image that fits its row keeps the centred layout', () => {
  assert.equal(cylPlusImageAlignsTop(true, 52, 56), false);
  assert.equal(cylPlusImageAlignsTop(true, 56, 56), false);
  assert.equal(cylPlusImageAlignsTop(true, 54, 56), false);
});

test('without an aligned title the image stays centred', () => {
  assert.equal(cylPlusImageAlignsTop(false, 66, 56), false);
});

test('the component passes the row height of its bar style, not only the bar height', () => {
  const source = cylSourceCode(readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8')).replace(/\r/g, '');
  assert.match(
    source,
    /\.alignContent\(cylPlusImageAlignsTop\(this\.cylPlusAlignsTitle\(\), this\.plusButton\?\.imageSize \?\? 54,\s*this\.tabBarStyleType === CYLTabBarStyleType\.LiquidGlass \? this\.cylGlassRowHeight\(\) : this\.tabBarHeight\)/,
  );
  assert.doesNotMatch(source, /\(this\.plusButton\?\.imageSize \?\? 54\) > this\.tabBarHeight/);
});
