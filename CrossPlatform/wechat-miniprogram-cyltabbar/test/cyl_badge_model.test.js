'use strict'

// [EN] The cyl-badge model and its use by cyl-animated-item: the iOS value semantics, the one attributes parser, the accessibility text.
// [CN] cyl-badge 模型及其在 cyl-animated-item 中的使用：iOS 的取值语义、唯一的属性解析函数、无障碍文字。
const test = require('node:test')
const assert = require('node:assert/strict')
const { CYL_BADGE_ANIMATION_NAMES, cylBadgeAnimationName, cylBadgeParseAttributes, cylBadgeText, cylBadgeViewModel } = require('../src/cyl-badge/cyl_badge_model')
const { cylAnimatedItemModel: model } = require('../src/cyl-animated-item/cyl_animated_item_model')

test('value: null none, empty string a dot, numbers above the maximum show 99+, zero and below show nothing', () => {
  assert.equal(cylBadgeText(null), null)
  assert.equal(cylBadgeText(undefined), null)
  assert.equal(cylBadgeText(''), '')
  assert.equal(cylBadgeText('3'), '3')
  assert.equal(cylBadgeText(120), '99+')
  assert.equal(cylBadgeText('120', 50), '50+')
  assert.equal(cylBadgeText(0), null)
  assert.equal(cylBadgeText('new'), 'new')
})

test('animation names: the ten iOS names in any letter case, numbers 0 to 9, nothing else', () => {
  assert.equal(cylBadgeAnimationName('Scale'), 'scale')
  assert.equal(cylBadgeAnimationName('leftrightonce'), 'leftRightOnce')
  assert.equal(cylBadgeAnimationName(9), 'scaleOnce')
  assert.equal(cylBadgeAnimationName('spin'), '')
  assert.equal(cylBadgeAnimationName(10), '')
  assert.equal(cylBadgeAnimationName({}), '')
})

test('the parser reads strings and native values and ignores null and unknown types', () => {
  const parsed = cylBadgeParseAttributes({ color: '#FF3B30', textColor: '#ffffff80', centerOffset: '{4, -2}', radius: '5', font: 12, maximumNumber: null, borderWidth: {}, animation: 'Shake', respectsReduceMotion: false, extra: 1 })
  assert.equal(parsed.color, '#FF3B30')
  assert.equal(parsed.textColor, 'rgba(255,255,255,0.502)')
  assert.deepEqual(parsed.centerOffset, { x: 4, y: -2 })
  assert.equal(parsed.radius, 5)
  assert.equal(parsed.fontSize, 12)
  assert.equal(parsed.maximumNumber, undefined)
  assert.equal(parsed.borderWidth, undefined)
  assert.equal(parsed.animation, 'shake')
  assert.equal(parsed.respectsReduceMotion, false)
  assert.deepEqual(cylBadgeParseAttributes(null), {})
  assert.deepEqual(cylBadgeParseAttributes('x'), {})
})

test('view model: a dot, a text, the animation class, the debug switch, Reduce Motion', () => {
  const dot = cylBadgeViewModel('', { animation: 'breathe' })
  assert.deepEqual([dot.showsBadge, dot.isDot, dot.className], [true, true, 'cyl-badge-breathe'])
  const text = cylBadgeViewModel(7, { color: '#00FF00', animation: 'scale' })
  assert.deepEqual([text.showsBadge, text.isDot, text.text, text.className], [true, false, '7', 'cyl-badge-scale'])
  assert.match(text.style, /background-color: #00FF00;/)
  assert.equal(cylBadgeViewModel(7, { animation: 'scale' }, { animationDisabled: true }).className, '')
  assert.equal(cylBadgeViewModel(7, { animation: 'scale' }, { reduceMotion: true }).className, '')
  assert.equal(cylBadgeViewModel(7, { animation: 'scale', respectsReduceMotion: false }, { reduceMotion: true }).className, 'cyl-badge-scale')
  assert.equal(cylBadgeViewModel(null, {}).showsBadge, false)
  assert.equal(cylBadgeViewModel(7, { animation: 'none' }).className, '')
  // every other animation name has its class and keyframes in cyl_badge_animations.wxss
  const wxss = require('node:fs').readFileSync(require('node:path').join(__dirname, '../src/cyl-badge/cyl_badge_animations.wxss'), 'utf8')
  for (const name of CYL_BADGE_ANIMATION_NAMES.slice(1)) {
    assert.equal(cylBadgeViewModel(7, { animation: name }).className, `cyl-badge-${name}`)
    assert.ok(wxss.includes(`.cyl-badge-${name} {`), name)
  }
})

test('AC6: the badge stays, in the same place, before, during and after an animated icon plays', () => {
  const states = [{}, { animationLoaded: true }, { animationLoaded: true, gifPlaying: true }, { animationLoaded: true, animationEnded: true }, { animationFailed: true }]
  const models = states.map((state) => model({ title: 'A', image: 'a.png', animationUrl: '/icons/home.json', badgeValue: '3', ...state }))
  for (const m of models) {
    assert.equal(m.badgeShows, true)
    assert.equal(m.badgeAnchorStyle, models[0].badgeAnchorStyle)
    assert.equal(m.iconStyle, models[0].iconStyle)
  }
})

test('the item: no badge by default; the badge never changes the icon box; reservesBadgeSpace reserves the overhang; the label carries the badge', () => {
  const plain = model({ title: 'Inbox', image: 'a.png' })
  assert.equal(plain.badgeShows, false)
  assert.equal(plain.ariaLabel, 'Inbox')
  const badged = model({ title: 'Inbox', image: 'a.png', badgeValue: '3', badgeAttributes: { centerOffset: '{2, -1}' } })
  assert.equal(badged.badgeShows, true)
  assert.equal(badged.iconStyle, plain.iconStyle, 'not measured')
  assert.equal(badged.ariaLabel, 'Inbox, 3')
  assert.match(badged.badgeAnchorStyle, /^margin-inline-start: 2px; margin-top: -1px;$/)
  const reserved = model({ title: 'Inbox', image: 'a.png', badgeValue: '3', reservesBadgeSpace: true, badgeAttributes: { radius: 6 } })
  assert.match(reserved.iconStyle, /margin: 6px;/)
  const described = model({ title: 'Inbox', image: 'a.png', badgeValue: '3', badgeAccessibilityLabel: '3 new items' })
  assert.equal(described.ariaLabel, 'Inbox, 3 new items')
  assert.equal(model({ title: 'Inbox', image: 'a.png', badgeValue: '' }).ariaLabel, 'Inbox', 'a dot adds no text without a description')
  assert.equal(model({ title: 'Inbox', image: 'a.png', badgeValue: null }).badgeShows, false, 'cleared')
})

test('minimumSize, contentInsets and accessibilityDescription: exact number lists or {…} strings', () => {
  assert.deepEqual(cylBadgeParseAttributes({ minimumSize: [30, 20] }).minimumSize, { width: 30, height: 20 })
  assert.deepEqual(cylBadgeParseAttributes({ minimumSize: '{30, 20}' }).minimumSize, { width: 30, height: 20 })
  assert.deepEqual(cylBadgeParseAttributes({ contentInsets: '{1, 2, 3, 4}' }).contentInsets, { top: 1, left: 2, bottom: 3, right: 4 })
  assert.equal(cylBadgeParseAttributes({ accessibilityDescription: '' }).accessibilityDescription, '')
  for (const bad of [[1], [1, 2, 3], ['1', '2'], '1,2', '{a, 2}', 5, {}]) {
    assert.equal(cylBadgeParseAttributes({ minimumSize: bad }).minimumSize, undefined, JSON.stringify(bad))
  }
})

test('unset options leave the style as before; a dot ignores size, insets and text style', () => {
  assert.equal(cylBadgeViewModel('3', null).style, '')
  const dot = cylBadgeViewModel('', { minimumSize: [60, 40], contentInsets: [9, 9, 9, 9] }, { textStyle: 'font-weight: 900;' })
  assert.equal(dot.style, '')
})

test('a minimum size is a floor, the width stays at least the height, the corner radius is half the height', () => {
  assert.equal(cylBadgeViewModel('3', { minimumSize: [60, 40] }).style, 'height: 40px; line-height: 40px; min-width: 60px; border-radius: 20px;')
  assert.equal(cylBadgeViewModel('3', { minimumSize: [0, 50] }).style, 'height: 50px; line-height: 50px; min-width: 50px; border-radius: 25px;')
  assert.equal(cylBadgeViewModel('3', { minimumSize: [30, 0] }).style, 'height: 16px; line-height: 16px; min-width: 30px; border-radius: 8px;')
})

test('content insets replace the padding and move the text; negative sides count as 0', () => {
  assert.equal(cylBadgeViewModel('3', { contentInsets: [2, 10, 0, 4] }).style, 'height: 16px; line-height: 14px; min-width: 16px; border-radius: 8px; padding: 2px 4px 0px 10px;')
  assert.equal(cylBadgeViewModel('3', { contentInsets: [0, 0, 0, 0] }).style, 'height: 14px; line-height: 14px; min-width: 14px; border-radius: 7px; padding: 0px 0px 0px 0px;')
  assert.equal(cylBadgeViewModel('3', { contentInsets: [-5, 0, 0, 0], minimumSize: [0, 30], borderWidth: 1 }).style,
    'border: 1px solid transparent; height: 30px; line-height: 28px; min-width: 30px; border-radius: 15px; padding: 0px 0px 0px 0px;')
})

test('the text style is laid over the other styles, and nothing stays after it is removed', () => {
  assert.equal(cylBadgeViewModel('3', { textColor: '#ffffff' }, { textStyle: 'color: red' }).style, 'color: #ffffff; color: red')
  assert.equal(cylBadgeViewModel('3', { textColor: '#ffffff' }).style, 'color: #ffffff;')
})

test('the item reads the badge description; an empty one reads nothing', () => {
  const read = (badgeAttributes, badgeAccessibilityLabel) => model({ title: 'Home', badgeValue: '3', badgeAttributes, badgeAccessibilityLabel }).ariaLabel
  assert.equal(read({ accessibilityDescription: 'three offers' }, ''), 'Home, three offers')
  assert.equal(read({ accessibilityDescription: 'three offers' }, 'host label'), 'Home, three offers')
  assert.equal(read({ accessibilityDescription: '' }, 'host label'), 'Home')
  assert.equal(read(null, 'host label'), 'Home, host label')
  assert.equal(model({ title: 'Home', badgeValue: null, badgeAttributes: { accessibilityDescription: 'x' } }).ariaLabel, 'Home')
})

test('a badge set with no icon and no title is kept and still shown once there is an icon', () => {
  assert.equal(model({ badgeValue: '3' }).badgeShows, true)
  assert.equal(model({ badgeValue: '3', image: '/icon.png' }).badgeShows, true)
})
