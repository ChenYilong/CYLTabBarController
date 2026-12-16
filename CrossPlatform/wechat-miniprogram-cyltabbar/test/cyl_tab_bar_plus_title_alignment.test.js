'use strict'

// [EN] The plus button's title ends on the line of the tab titles whether or not an image is shown (PR 859). The title is the first thing in the
//      button when no image is drawn (index.wxml draws the image box only for an image), so the raise must not count the image height then: measured in
//      WeChat DevTools before the fix, a title-only plus button sat 56 px above the tab titles (745 against 801), with the fix on them.
//      Render data only: the layout of the real bar is measured by example/test-ui.
// [CN] PlusButton 的标题无论是否显示图片，都落在 Tab 标题所在的行（PR 859）。没有图片时，标题是按钮中的第一项（index.wxml 只为图片绘制图片位），
//      因此此时凸起高度不能计入图片高度：修复前在微信开发者工具中测得，只有标题的 PlusButton 比 Tab 标题高 56 px（745 对 801），修复后与之同行。
//      只检查渲染数据：真实 TabBar 的布局由 example/test-ui 测量。
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const DIR = path.join(__dirname, '..', 'src', 'cyl-tab-bar')

function cylBar() {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(DIR, 'index.js')
  delete require.cache[require.resolve(file)]
  require(file)
  delete global.Component
  const bar = { cylBadges: {}, cylBadgeAttributes: {}, cylCovers: {}, cylModel: null }
  Object.assign(bar, definition.methods)
  return bar
}

const PLUS = { key: 'plus', identifier: 'plus', title: 'Search bar', selectedTitle: 'Search bar', keepsTitleVisible: true, alignsTitle: true, hasPage: true,
  centerYMultiplier: 0.3, centerYOffset: 0, width: 56, height: 56 }
const topOf = (plus, selected = 'home') => Number(/top: (-?[\d.]+)px/.exec(cylBar().cylPlusSlot({ ...PLUS, ...plus }, selected, 48, { iconHeight: 30, titleOffset: -2 }).buttonStyle)[1])

test('the title of a plus button with an image ends on the tab titles line', () => {
  // [EN] 48 / 2 + (30 + 14) / 2 - 2 (the titles' offset) - 14 (the title) - 56 (the image). [CN] 48 / 2 + (30 + 14) / 2 - 2（标题偏移）- 14（标题）- 56（图片）。
  assert.equal(topOf({ image: 'plus.png', selectedImage: 'plus.png' }), 24 + 22 - 2 - 14 - 56)
})

test('without an image the title takes the place of the image: the raise does not count the image height', () => {
  assert.equal(topOf({}), 24 + 22 - 2 - 14)
  assert.equal(topOf({}) - topOf({ image: 'plus.png', selectedImage: 'plus.png' }), 56)
})

test('the image shown while the plus page is selected decides', () => {
  const only = { image: 'plus.png', selectedImage: '' }
  assert.equal(topOf(only, 'home'), topOf({ image: 'plus.png', selectedImage: 'plus.png' }, 'home'))
  assert.equal(topOf(only, 'plus'), topOf({}, 'plus'))
})
