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
const fs = require('node:fs')
const path = require('node:path')

const DIR = path.join(__dirname, '..', 'src', 'cyl-tab-bar')
const { CYL_GLASS_TITLE_TOP_SHIFT } = require(path.join(DIR, 'cyl_tab_bar_item_style'))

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

// [EN] On glass the PlusButton image sits 23.3 pt above the bar top, as iOS draws it (docs/iOS-Liquid-Glass-Look.md at fe07a6200, line 108:
//      55 × 55, top 23.3 above the bar top). The glass shift of the tab titles (CYL_GLASS_TITLE_TOP_SHIFT) does not reach the plus line: with
//      the demo's 62 pt bar, 22 pt Lottie icons and -3.5 pt title offset the image is at -23.5 (with the shift it was -28.8, 5.5 pt above iOS).
// [CN] 玻璃上 PlusButton 图片位于栏顶上方 23.3 pt，与 iOS 绘制相同（fe07a6200 的 docs/iOS-Liquid-Glass-Look.md 第 108 行：55 × 55，顶部高出栏顶 23.3）。
//      Tab 标题在玻璃上的位移（CYL_GLASS_TITLE_TOP_SHIFT）不作用于 PlusButton 所在的行：示例的 62 pt 栏、22 pt Lottie 图标与 −3.5 pt 标题偏移得到 −23.5
//      （计入位移时为 −28.8，比 iOS 高 5.5 pt）。
test('on glass the plus image is 23.3 pt above the bar top, as iOS draws it (fe07a6200 line 108)', () => {
  const bar = cylBar()
  bar.cylTabBarItemStyle = () => 'liquidGlass'
  bar.cylSlot = (item) => ({ key: item.key, item: { animationSize: '{22, 22}', titlePositionAdjustment: { vertical: -3.5 } } })
  const slots = bar.cylBuildSlots({
    items: [{ key: 'home' }, { key: 'city' }, { key: 'message' }, { key: 'me' }],
    plusButton: { ...PLUS, index: 2, width: 55, height: 55, imageWidth: 55, imageHeight: 55, image: 'plus.png', selectedImage: 'plus.png' },
  }, 'home')
  const top = Number(/top: (-?[\d.]+)px/.exec(slots.find((slot) => slot.isPlusButton).buttonStyle)[1])
  assert.ok(Math.abs(top + 23.3) <= 0.5, `plus image top ${top} is not -23.3 (iOS line 108)`)
})

// [EN] The glass shift of the tab titles itself stays: they sit CYL_GLASS_TITLE_TOP_SHIFT px higher on glass (cyl-tab-bar-item CSS).
// [CN] 玻璃上 Tab 标题的位移本身保持不变：它们在玻璃上高出 CYL_GLASS_TITLE_TOP_SHIFT px（cyl-tab-bar-item 的 CSS）。
test('the glass shift of the tab titles is unchanged', () => {
  assert.equal(CYL_GLASS_TITLE_TOP_SHIFT, -5.3)
  const itemCss = fs.readFileSync(path.join(DIR, '..', 'cyl-tab-bar-item', 'index.wxss'), 'utf8')
  assert.match(itemCss, /\.cyl-item-style-liquidGlass \.cyl-item-title \{\s*top: -5\.3px;/)
})

// [EN] Which demo keys move the plus image: with the title aligned (the demo) CYLPlusButtonCenterYMultiplier and Offset do nothing; with the
//      alignment off they place it. [CN] 哪些示例键会移动 PlusButton 图片：标题对齐开启时（示例），CYLPlusButtonCenterYMultiplier 与 Offset 无效；
//      关闭对齐后它们决定图片位置。
test('the demo multiplier and offset do nothing while the title is aligned, and place the image when it is not', () => {
  const at = (plus) => Number(/top: (-?[\d.]+)px/.exec(cylBar().cylPlusSlot({ ...PLUS, image: 'plus.png', selectedImage: 'plus.png', ...plus }, 'home', 62,
    { iconHeight: 22, titleOffset: -3.5 }).buttonStyle)[1])
  assert.equal(at({ centerYMultiplier: 0.5, centerYOffset: -14 }), at({ centerYMultiplier: 0.3, centerYOffset: -10 }))
  assert.notEqual(at({ alignsTitle: false, centerYMultiplier: 0.5, centerYOffset: -14 }), at({ alignsTitle: false, centerYMultiplier: 0.3, centerYOffset: -10 }))
})
