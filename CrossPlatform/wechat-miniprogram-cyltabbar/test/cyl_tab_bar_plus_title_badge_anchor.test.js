'use strict'

// [EN] The one badge rule for the plus button: with a title and neither an image nor a background image, its badge sits on the title; otherwise it stays on
//      the image box. Render data and markup only: the layout is not run here.
// [CN] PlusButton 的单一角标规则：只有标题、没有图片也没有背景图时，角标位于标题上；否则仍在图片位。只检查渲染数据与标记，这里不运行布局。
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const DIR = path.join(__dirname, '..', 'src', 'cyl-tab-bar')
const WXML = require('./helpers/wxml').readSource(path.join(DIR, 'index.wxml'))
const WXSS = fs.readFileSync(path.join(DIR, 'index.wxss'), 'utf8')

function cylBar() {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(DIR, 'index.js')
  delete require.cache[require.resolve(file)]
  require(file)
  delete global.Component
  const bar = { cylBadges: {}, cylBadgeAttributes: {}, cylCovers: {}, cylModel: null }
  Object.assign(bar, definition.methods)
  bar.cylRender = () => {}
  bar.cylPostBadgeEvent = () => {}
  bar.cylShowBadgeValue('plus', '3')
  return bar
}

const PLUS = { key: 'plus', identifier: 'plus', title: 'Post', selectedTitle: 'Post', keepsTitleVisible: true, centerYMultiplier: 0.5, centerYOffset: 0 }
const flags = (plus) => cylBar().cylPlusSlot({ ...PLUS, ...plus }, 'home').badgeOnTitle

test('a title-only plus button takes its badge on the title', () => {
  assert.equal(flags({}), true)
})

test('an image or a background image keeps the badge on the image box', () => {
  assert.equal(flags({ image: 'a.png', selectedImage: 'a.png' }), false)
  assert.equal(flags({ backgroundImage: 'bg.png' }), false)
})

test('with the title hidden the badge stays on the image box', () => {
  assert.equal(flags({ keepsTitleVisible: false }), false)
})

test('without a badge there is no title anchor', () => {
  const bar = cylBar()
  bar.cylBadges = {}
  assert.equal(bar.cylPlusSlot(PLUS, 'home').badgeOnTitle, false)
})

test('the markup draws one badge: in the image box, or in the title box', () => {
  const box = WXML.indexOf('class="cyl-plus-image-box"')
  const titleBox = WXML.indexOf('class="cyl-plus-title-box"')
  assert.ok(box >= 0 && titleBox > box, 'a title box after the image box')
  assert.match(WXML.slice(box, titleBox), /<cyl-badge wx:if="\{\{item\.badge && !item\.badgeOnTitle\}\}"/)
  assert.match(WXML.slice(titleBox, WXML.indexOf('<block wx:else>', titleBox)), /<cyl-badge wx:if="\{\{item\.badgeOnTitle\}\}"/)
})

test('the title box is positioned and centres the badge on the title\'s top trailing corner', () => {
  assert.match(WXSS, /\.cyl-plus-title-box \{[^}]*position: relative/)
  assert.match(WXSS, /\.cyl-plus-title-box > \.cyl-plus-badge,\s*\.cyl-plus-title-box > \.cyl-plus-badge-dot \{[^}]*top: 0;[^}]*left: 100%;[^}]*transform: translate\(-50%, -50%\)/)
})
