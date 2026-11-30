'use strict'

// [EN] `minimumSize` and `contentInsets` on tab bar and plus button badges: the same box as cyl-badge's (cylBadgeBoxStyle). Run: `npm test`.
// [CN] TabBar 与加号按钮角标上的 `minimumSize` 与 `contentInsets`：尺寸算法与 cyl-badge 相同（cylBadgeBoxStyle）。运行：`npm test`。
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')
const { cylItemModel } = require('../src/cyl-tab-bar-item/cyl_tab_bar_item_model')

function cylBar() {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, '../src/cyl-tab-bar/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const bar = { cylBadges: {}, cylBadgeAttributes: {}, cylCovers: {}, cylModel: null }
  Object.assign(bar, definition.methods)
  bar.cylRender = () => {}
  bar.cylPostBadgeEvent = () => {}
  return bar
}

const ITEM = { key: 'message', identifier: 'message', title: 'Messages', selectedTitle: 'Messages' }
const PLUS = { key: 'plus', identifier: 'plus', title: 'Post', centerYMultiplier: 0.5, centerYOffset: 0 }
const OPTIONS = { minimumSize: [30, 20], contentInsets: [2, 10, 2, 4] }
const BOX = /height: 20px; line-height: 16px; min-width: 30px; border-radius: 10px; padding: 2px 4px 2px 10px;$/

test('a tab badge passes minimumSize and contentInsets to its item', () => {
  const bar = cylBar()
  bar.cylShowBadgeValue('message', '3', OPTIONS)
  const box = bar.cylSlot(ITEM, 'home').badgeItem.box
  assert.match(box, /min-width: 30px;/)
  const model = cylItemModel({ badgeValue: '3', badgeBoxStyle: box })
  assert.ok(model.badgeLookStyle.endsWith(box), model.badgeLookStyle)
})

test('without the two keys, and on a dot, a tab badge keeps its look', () => {
  const bar = cylBar()
  bar.cylShowBadgeValue('message', '3')
  assert.equal(bar.cylSlot(ITEM, 'home').badgeItem.box, '')
  bar.cylShowBadgeValue('message', '•', OPTIONS)
  assert.equal(bar.cylSlot(ITEM, 'home').badgeItem.box, '')
  assert.equal(cylItemModel({ badgeValue: '•', badgeBoxStyle: 'min-width: 30px;' }).badgeLookStyle.includes('min-width: 30px'), false)
})

test('the plus button badge takes the two keys, a dot does not', () => {
  const bar = cylBar()
  bar.cylShowBadgeValue('plus', '3', { minimumSize: [30, 20] })
  assert.match(bar.cylPlusSlot(PLUS, 'home').badge.style, /min-width: 30px;/)
  bar.cylShowBadgeValue('plus', '•', OPTIONS)
  assert.equal(bar.cylPlusSlot(PLUS, 'home').badge.style.includes('min-width'), false)
})
