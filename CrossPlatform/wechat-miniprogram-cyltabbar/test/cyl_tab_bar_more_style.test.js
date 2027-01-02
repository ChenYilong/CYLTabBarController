/**
 * [EN] "More" and the plus button's title look like their neighbours: More takes the first tab's title font, title offset, background and icon line, its badge dot
 *      the badge color of the folded tab; a long title of More or of the plus button is cut inside its slot. Run: `npm test`.
 * [CN] 「More」与 PlusButton 标题的外观与相邻项一致：More 使用第一个 Tab 的标题字体、标题偏移、背景与图标行，其角标圆点使用折叠 Tab 的角标颜色；
 *      More 或 PlusButton 的长标题在槽位内截断。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { DIR, cylLoad, cylMount, configuration, tabs, moreSlot } = require('./helpers/cyl_bar_harness')
const { declarations } = require('./helpers/wxss')
const wxml = require('./helpers/wxml')
const { cylItemModel } = require('../src/cyl-tab-bar-item/cyl_tab_bar_item_model')

const look = {
  CYLTabBarItemTitleFont: 'bold:15', CYLTabBarItemTitleColor: '#111111', CYLTabBarItemSelectedTitleColor: '#222222',
  CYLTabBarItemBackgroundColor: '#333333', CYLTabBarItemSelectedBackgroundColor: '#444444', CYLTabBarItemImageURLSize: '{34, 34}',
}
const styled = () => ({
  ...configuration(5, {}),
  CYLTabBarControllerTabBarItemsAttributes: tabs(5, () => look),
  CYLTabBarControllerTitlePositionAdjustment: { horizontal: 0, vertical: -4 },
  CYLTabBarItemBadgeBackgroundColor: '#0000ff',
})
const declared = (style) => Object.fromEntries(style.split(';').map((part) => part.split(':').map((text) => text.trim())).filter((pair) => pair[0]))

test('More has the title font, offset, color and background of the first tab, as that tab draws them', () => {
  const b = cylMount(cylLoad(), styled(), { selectedIdentifier: 't1' })
  const more = moreSlot(b)
  const item = b.data.cylSlots[0].item
  const drawn = cylItemModel(item)
  const tab = declared(drawn.titleStyle)
  const own = declared(more.titleStyle)
  for (const name of ['transform', 'color', 'font-size', 'font-weight']) {
    assert.ok(tab[name], `the tab has ${name}`)
    assert.equal(own[name], tab[name], name)
  }
  assert.deepEqual(declared(more.contentStyle)['background-color'], declared(drawn.itemStyle)['background-color'])
  assert.equal(more.iconStyle, 'height: 34px;')
})

test('a selected More takes the selected color and background', () => {
  const b = cylMount(cylLoad(), styled(), { selectedIdentifier: 't4' })
  const more = moreSlot(b)
  assert.equal(more.selected, true)
  assert.equal(declared(more.titleStyle).color, '#222222')
  assert.equal(more.contentStyle, 'background-color: #444444;')
})

test('the badge dot of More takes the badge color of the folded tab', () => {
  const b = cylMount(cylLoad(), styled())
  assert.equal(moreSlot(b).badgeDotStyle, '')
  // [EN] The skin's badge color key colors no badge, so the dot has no color until the tab's badge has one. [CN] 皮肤的角标颜色键不给角标上色，Tab 角标自己有颜色时圆点才有颜色。
  b.cylShowBadgeValue('t4', '3')
  assert.equal(moreSlot(b).badgeDotStyle, '')
  b.cylShowBadgeValue('t4', '3', { color: '#00ff00' })
  assert.equal(moreSlot(b).badgeDotStyle, 'background-color: #00ff00;')
})

test('the template binds the look of More', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const byClass = (name) => wxml.find(tree, (node) => (node.attrs.class || '').split(/\s+/).includes(name))
  assert.equal(byClass('cyl-more-content').attrs.style, '{{item.contentStyle}}')
  assert.equal(byClass('cyl-more-icon').attrs.style, '{{item.iconStyle}}')
  assert.equal(byClass('cyl-more-badge-dot').attrs.style, '{{item.badgeDotStyle}}')
})

test('long titles of More and of the plus button stay inside the slot', () => {
  const sheet = path.join(DIR, 'index.wxss')
  const content = declarations(sheet, '.cyl-more-content')
  assert.deepEqual([content['min-width'], content['max-width']], ['0', '100%'])
  assert.equal(declarations(sheet, '.cyl-plus-title-box')['max-width'], '100%')
  const plus = (b) => b.data.cylSlots.find((slot) => slot.isPlusButton).buttonStyle
  assert.match(plus(cylMount(cylLoad(), configuration(4, {}))), / max-width: max\(100%, 56px\);$/)
  const sized = plus(cylMount(cylLoad(), configuration(4, { CYLPlusButtonSize: '{100, 72}' })))
  assert.match(sized, /width: 100px;/)
  assert.doesNotMatch(sized, /max-width/)
})
