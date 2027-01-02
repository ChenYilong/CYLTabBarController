// [EN] The static tint under 'alwaysOriginal': the animation rendering mode does not change it (as iOS), so a static image and a
//      placeholder take the explicit icon color. The methods are run from the view's own source with their types stripped; ArkUI's
//      `$r` is a stand-in, so what a real Resource looks like is not covered. Node: node --test test/*.test.mjs
// [CN] 'alwaysOriginal' 下的静态着色：动画渲染方式不改变它（与 iOS 一致），因此静态图片与占位图取显式图标颜色。方法取自视图源码并去掉类型后执行；
//      ArkUI 的 `$r` 用替身代替，因此不覆盖真实 Resource 的结构。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { stripTypeScriptTypes } from 'node:module';

const C = await import('../src/main/ets/CYLAnimatedItemColors.ts');
const K = await import('../src/main/ets/CYLAnimatedItemColorCount.ts');
const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');

// [EN] One method of the view: from its name at two spaces of indentation to the closing brace at the same indentation.
// [CN] 视图的一个方法：从两个空格缩进处的方法名到同一缩进的右花括号。
function method(name) {
  const found = view.match(new RegExp(`\\n  (?:private )?${name}\\([^]*?\\n  \\}`));
  return found ? found[0] : '';
}

const $r = (name) => ({ id: -1, type: 0, params: [name], bundleName: 'b', moduleName: 'm' });
const names = ['cylStaticTintColor', 'cylShowsBuiltInPlaceholder', 'cylStaticImageKey', 'cylStaticImage', 'cylRestingImage', 'cylFallbackImage', 'cylIsEmpty'];
assert.ok(method('cylStaticTintColor') && method('cylFallbackImage'), 'the methods under test');
const source = stripTypeScriptTypes(`class View {${names.map(method).join('\n')}\n}`);
const scope = {
  $r,
  cylAnimatedItemEffectiveRenderingMode: C.cylAnimatedItemEffectiveRenderingMode,
  CYL_RENDERING_MODE_ORIGINAL: C.CYL_RENDERING_MODE_ORIGINAL,
  cylAnimatedItemStaticImageTints: K.cylAnimatedItemStaticImageTints,
  CYL_COLOR_COUNT_UNKNOWN: K.CYL_COLOR_COUNT_UNKNOWN,
  CYL_ANIMATED_ITEM_COLOR_COUNT_CACHE: new Map(),
  cylIsSymbolResource: () => false,
};
const View = new Function(...Object.keys(scope), `${source}; return View;`)(...Object.values(scope));

function tint(fields, explicit = '#FF0000') {
  const item = Object.assign(new View(), {
    animationRenderingMode: C.CYL_RENDERING_MODE_ORIGINAL, stackAnimationRenderingMode: '', tintsStaticImageAutomatically: true,
    image: '', selectedImage: '', countdownImage: '', animationUrl: 'a.pag', isItemSelected: false,
    placeholderImage: $r('app.media.cyl_animated_item_placeholder'), cylStaticKindRevision: 0,
    cylIsRunning: () => false, cylAnimationShows: () => false, cylExplicitIconColor: () => explicit, cylEffectiveIconColor: () => explicit,
    ...fields,
  });
  return item.cylStaticTintColor();
}

test('alwaysOriginal: the built-in placeholder takes the explicit icon color', () => {
  assert.equal(tint({}), '#FF0000');
  assert.equal(tint({ tintsStaticImageAutomatically: false }), '#FF0000');
});

test('alwaysOriginal: a static image takes the explicit icon color, also beside an animation that does not show', () => {
  assert.equal(tint({ image: 'a.png' }), '#FF0000');
  assert.equal(tint({ image: $r('app.media.tab') }), '#FF0000');
});

test('alwaysOriginal: a host placeholder and a showing animation take the explicit icon color', () => {
  assert.equal(tint({ placeholderImage: $r('app.media.own_placeholder') }), '#FF0000');
  assert.equal(tint({ placeholderImage: 'own.png' }), '#FF0000');
  assert.equal(tint({ cylAnimationShows: () => true }), '#FF0000');
});

test('alwaysOriginal: without an explicit icon color the placeholder stays untinted', () => {
  assert.equal(tint({}, ''), '');
});
