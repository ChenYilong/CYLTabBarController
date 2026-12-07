'use strict'

// [EN] What the tab bar speaks for a badge: the `aria-label` of a tab slot and of the plus button, with the badge style key
//      `accessibilityDescription` as on iOS (unset: the badge text; a string replaces it; '' says nothing about the badge). Run: `npm test`.
// [CN] TabBar 为角标朗读的内容：Tab 与加号按钮的 `aria-label`，角标样式键 `accessibilityDescription` 与 iOS 相同（未设置：角标文字；字符串替换它；
//      '' 表示不朗读角标）。运行：`npm test`。
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

function cylDefinition() {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, '../src/cyl-tab-bar/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

function cylBar() {
  const bar = { cylBadges: {}, cylBadgeAttributes: {}, cylCovers: {}, cylModel: null }
  Object.assign(bar, cylDefinition().methods)
  bar.cylRender = () => {}
  bar.cylPostBadgeEvent = () => {}
  return bar
}

const ITEM = { key: 'message', identifier: 'message', title: 'Messages', selectedTitle: 'Messages', accessibilityLabel: 'Messages' }
const PLUS = { key: 'plus', identifier: 'plus', title: 'Post', accessibilityLabel: 'Post', centerYMultiplier: 0.5, centerYOffset: 0 }

const tabLabel = (bar) => bar.cylSlot(ITEM, 'home').accessibilityLabel
const plusLabel = (bar) => bar.cylPlusSlot(PLUS, 'home').accessibilityLabel

test('without a description a tab reads its badge text, and nothing for a dot or no badge', () => {
  const bar = cylBar()
  assert.equal(tabLabel(bar), 'Messages')
  bar.cylShowBadgeValue('message', '3')
  assert.equal(tabLabel(bar), 'Messages, 3')
  bar.cylShowBadgeValue('message', '•')
  assert.equal(tabLabel(bar), 'Messages')
})

test('a description replaces the badge text of a tab, also for a dot', () => {
  const bar = cylBar()
  bar.cylShowBadgeValue('message', '3', { accessibilityDescription: '3 unread messages' })
  assert.equal(tabLabel(bar), 'Messages, 3 unread messages')
  bar.cylShowBadgeValue('message', '•', { accessibilityDescription: 'new activity' })
  assert.equal(tabLabel(bar), 'Messages, new activity')
})

test('an empty description says nothing about the badge', () => {
  const bar = cylBar()
  bar.cylShowBadgeValue('message', '3', { accessibilityDescription: '' })
  assert.equal(tabLabel(bar), 'Messages')
})

test('the description stays for a later value without attributes, goes with the badge, and is not read without a badge', () => {
  const bar = cylBar()
  bar.cylShowBadgeValue('message', '3', { accessibilityDescription: 'unread' })
  bar.cylShowBadgeValue('message', '4')
  assert.equal(tabLabel(bar), 'Messages, unread')
  bar.cylShowBadgeValue('message', '')
  assert.equal(tabLabel(bar), 'Messages')
  bar.cylClearBadge('message')
  bar.cylShowBadgeValue('message', '5')
  assert.equal(tabLabel(bar), 'Messages, 5')
})

test('the plus button reads its badge the same way', () => {
  const bar = cylBar()
  assert.equal(plusLabel(bar), 'Post')
  bar.cylShowBadgeValue('plus', '1')
  assert.equal(plusLabel(bar), 'Post, 1')
  bar.cylShowBadgeValue('plus', '1', { accessibilityDescription: 'one draft' })
  assert.equal(plusLabel(bar), 'Post, one draft')
  bar.cylShowBadgeValue('plus', '1', { accessibilityDescription: '' })
  assert.equal(plusLabel(bar), 'Post')
})
