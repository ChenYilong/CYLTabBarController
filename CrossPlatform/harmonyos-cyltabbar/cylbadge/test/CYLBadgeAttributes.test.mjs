// [EN] The pure badge style parser of cylbadge (docs/Animated-Item-Badge-CrossPlatform.md, HarmonyOS phase 2): the iOS key names, the ten animation names, strings
//      and native values read, null and unknown types ignored, never a throw. Run by `node --test`; the ArkUI part (`CYLBadgeView`) is not covered.
// [CN] cylbadge 的纯角标样式解析器（docs/Animated-Item-Badge-CrossPlatform.md，鸿蒙阶段 2）：iOS 的键名、十个动画名、字符串与原生值被读取，
//      null 与未知类型被忽略，不会抛出异常。由 `node --test` 运行；ArkUI 部分（`CYLBadgeView`）不在覆盖范围内。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';

const P = await import('../src/main/ets/CYLBadgeAttributeParser.ts');

test('the keys are the iOS strings', () => {
  const K = P.CYLBadgeAttributeKey;
  assert.deepEqual(
    [K.value, K.color, K.animation, K.radius, K.centerOffset, K.textColor, K.font, K.borderColor, K.borderWidth, K.maximumNumber, K.respectsReduceMotion],
    ['value', 'color', 'animation', 'radius', 'centerOffset', 'textColor', 'font', 'borderColor', 'borderWidth', 'maximumNumber', 'respectsReduceMotion'],
  );
});

test('the animation: the ten names in any letter case, numbers 0 to 9, anything else is none', () => {
  const index = (value) => P.cylBadgeAnimationIndex({ animation: value });
  assert.equal(index('Scale'), 1);
  assert.equal(index('leftrightonce'), 5);
  assert.equal(index('SCALEONCE'), 9);
  assert.equal(index(9), 9);
  assert.equal(index(10), 0);
  assert.equal(index('spin'), 0);
  assert.equal(index({}), 0);
  assert.equal(P.cylBadgeAnimationIndex(undefined), 0);
});

test('strings and native values are read', () => {
  const parsed = P.cylParseBadgeAttributes({
    color: '#FF3B30', textColor: '#ffffff80', borderColor: ' #000000 ', centerOffset: '{4, -2}', radius: '5', font: 12, borderWidth: 2,
    maximumNumber: '9', respectsReduceMotion: false, animation: 'Shake',
  });
  assert.equal(parsed.color, '#FF3B30');
  assert.equal(parsed.textColor, '#ffffff80');
  assert.equal(parsed.borderColor, '#000000');
  assert.equal(parsed.centerOffsetX, 4);
  assert.equal(parsed.centerOffsetY, -2);
  assert.equal(parsed.radius, 5);
  assert.equal(parsed.fontSize, 12);
  assert.equal(parsed.borderWidth, 2);
  assert.equal(parsed.maximumNumber, 9);
  assert.equal(parsed.respectsReduceMotion, false);
  assert.equal(parsed.animationIndex, 2);
});

test('null, unknown keys and unknown types are ignored', () => {
  const parsed = P.cylParseBadgeAttributes({ color: 5, radius: {}, centerOffset: 'x', font: -3, maximumNumber: null, extra: 1, respectsReduceMotion: 'yes' });
  assert.equal(parsed.color, undefined);
  assert.equal(parsed.radius, undefined);
  assert.equal(parsed.centerOffsetX, undefined);
  assert.equal(parsed.fontSize, undefined);
  assert.equal(parsed.maximumNumber, undefined);
  assert.equal(parsed.respectsReduceMotion, undefined);
  assert.equal(parsed.animationIndex, 0);
  assert.deepEqual({ ...P.cylParseBadgeAttributes(undefined) }, { animationIndex: 0 });
});

test('minimumSize, contentInsets and accessibilityDescription: exact number lists or {…} strings', () => {
  const K = P.CYLBadgeAttributeKey;
  assert.deepEqual([K.minimumSize, K.contentInsets, K.accessibilityDescription], ['minimumSize', 'contentInsets', 'accessibilityDescription']);
  for (const form of [[30, 20], '{30, 20}']) {
    assert.deepEqual(P.cylParseBadgeAttributes({ minimumSize: form }).minimumSize, { width: 30, height: 20 });
  }
  assert.deepEqual(P.cylParseBadgeAttributes({ contentInsets: '{1, 2, 3, 4}' }).contentInsets, { top: 1, left: 2, bottom: 3, right: 4 });
  assert.equal(P.cylParseBadgeAttributes({ accessibilityDescription: '' }).accessibilityDescription, '');
  for (const bad of [[1], [1, 2, 3], ['1', '2'], '1,2', '{a, 2}', 5, {}]) {
    assert.equal(P.cylParseBadgeAttributes({ minimumSize: bad }).minimumSize, undefined, JSON.stringify(bad));
  }
  assert.equal(P.cylParseBadgeAttributes({ accessibilityDescription: 3 }).accessibilityDescription, undefined);
});

test('the text badge box: unset keeps the old size', () => {
  assert.deepEqual(P.cylBadgeTextBox(20, 12, 8, 0), { width: 28, height: 20, paddingLeft: 4, paddingRight: 4, paddingTop: 0, paddingBottom: 0 });
  assert.equal(P.cylBadgeTextBox(5.2, 12, 8, 1).width, 20);
});

test('the text badge box: insets replace the margin, the minimum size is a floor, the width is at least the height', () => {
  const zero = { top: 0, left: 0, bottom: 0, right: 0 };
  assert.deepEqual(P.cylBadgeTextBox(20, 12, 8, 0, zero), { width: 20, height: 12, paddingLeft: 0, paddingRight: 0, paddingTop: 0, paddingBottom: 0 });
  assert.deepEqual(P.cylBadgeTextBox(20, 12, 8, 0, { top: 2, left: 10, bottom: 0, right: 4 }),
    { width: 34, height: 14, paddingLeft: 10, paddingRight: 4, paddingTop: 2, paddingBottom: 0 });
  assert.deepEqual(P.cylBadgeTextBox(5, 12, 8, 0, { top: -1, left: NaN, bottom: 0, right: 0 }),
    { width: 12, height: 12, paddingLeft: 0, paddingRight: 0, paddingTop: 0, paddingBottom: 0 });
  assert.equal(P.cylBadgeTextBox(20, 12, 8, 0, undefined, { width: 60, height: 40 }).width, 60);
  assert.equal(P.cylBadgeTextBox(20, 12, 8, 0, undefined, { width: 0, height: 50 }).width, 50);
  assert.equal(P.cylBadgeTextBox(200, 12, 8, 0, undefined, { width: 60, height: 40 }).width, 208);
});

test('removed keys: those applied before that the new record lacks or sets to null', () => {
  assert.deepEqual(P.cylRemovedBadgeKeys(['color', 'radius', 'font'], { color: '#000000', radius: null }), ['radius', 'font']);
  assert.deepEqual(P.cylRemovedBadgeKeys(['color'], undefined), ['color']);
  assert.deepEqual(P.cylPresentBadgeKeys({ color: '#000000', radius: null }), ['color']);
});
