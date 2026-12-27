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

// [EN] On glass the tab titles sit CYL_GLASS_TITLE_TOP_SHIFT px higher (cyl-tab-bar-item CSS; the iOS title top is 35.7 pt). The plus title
//      follows the same shift, so the two stay on one line: the bar passes the glass flag to cylTitleLine, and the shift matches the CSS.
// [CN] 玻璃上 Tab 标题高出 CYL_GLASS_TITLE_TOP_SHIFT px（cyl-tab-bar-item 的 CSS；iOS 标题顶部为 35.7 pt）。PlusButton 标题以同样的位移跟随，
//      两者保持在同一行：TabBar 把玻璃标记传给 cylTitleLine，且位移与 CSS 一致。
test('on glass the plus title moves up with the tab titles, by the same shift', () => {
  const source = fs.readFileSync(path.join(DIR, 'index.js'), 'utf8')
  assert.match(source, /const glass = this\.cylTabBarItemStyle\(model\) === 'liquidGlass'/)
  assert.match(source, /cylTitleLine\(slots, glass\)/)
  assert.equal(CYL_GLASS_TITLE_TOP_SHIFT, -5.3)
  const itemCss = fs.readFileSync(path.join(DIR, '..', 'cyl-tab-bar-item', 'index.wxss'), 'utf8')
  assert.match(itemCss, /\.cyl-item-style-liquidGlass \.cyl-item-title \{\s*top: -5\.3px;/)
  const withGlass = cylBar().cylPlusSlot({ ...PLUS, image: 'plus.png', selectedImage: 'plus.png' }, 'home', 48,
    { iconHeight: 30, titleOffset: -2 + CYL_GLASS_TITLE_TOP_SHIFT })
  assert.equal(Number(/top: (-?[\d.]+)px/.exec(withGlass.buttonStyle)[1]), 24 + 22 - 2 + CYL_GLASS_TITLE_TOP_SHIFT - 14 - 56)
})
