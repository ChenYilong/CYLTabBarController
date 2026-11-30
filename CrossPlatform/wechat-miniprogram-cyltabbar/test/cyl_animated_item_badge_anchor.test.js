'use strict'

// [EN] The badge edge rules of docs/Animated-Item-Badge-CrossPlatform.md for cyl-animated-item: with no icon the badge anchors on the title, with an icon on
//      the icon slot (never on the accessory), and a replaced icon keeps the same anchor node. Model and markup only: the layout is not run here.
// [CN] cyl-animated-item 的角标边界准则：没有图标时锚定在标题上，有图标时锚定在图标位（从不在附加图标上），替换图标后锚点节点不变。只检查模型与标记，这里不运行布局。
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { cylAnimatedItemModel } = require('../src/cyl-animated-item/cyl_animated_item_model')

const DIR = path.join(__dirname, '..', 'src', 'cyl-animated-item')
const WXML = fs.readFileSync(path.join(DIR, 'index.wxml'), 'utf8')
const model = (p) => cylAnimatedItemModel(p)

test('with no icon and a title, a dot, a number and a text anchor on the title', () => {
  for (const badgeValue of ['', '3', 'new']) {
    const m = model({ title: 'Inbox', badgeValue })
    assert.equal(m.badgeOnTitle, true, `value ${JSON.stringify(badgeValue)}`)
    assert.equal(m.badgeOnIcon, false)
  }
})

test('the badge moves to an icon that appears and back to the title when it goes', () => {
  const withIcon = model({ title: 'Inbox', badgeValue: '3', image: 'a.png' })
  assert.deepEqual([withIcon.badgeOnIcon, withIcon.badgeOnTitle], [true, false])
  const without = model({ title: 'Inbox', badgeValue: '3' })
  assert.deepEqual([without.badgeOnIcon, without.badgeOnTitle], [false, true])
})

test('neither icon nor title, or a divider: no badge anywhere', () => {
  for (const m of [model({ badgeValue: '3' }), model({ title: 'Inbox', badgeValue: '3', cylInternalDivider: true })]) {
    assert.deepEqual([!!m.badgeOnIcon, !!m.badgeOnTitle], [false, false])
  }
})

test('no badge value: no anchor', () => {
  const m = model({ title: 'Inbox' })
  assert.deepEqual([m.badgeOnIcon, m.badgeOnTitle], [false, false])
})

test('a replaced icon keeps the badge on the icon slot, also with a top trailing accessory', () => {
  const base = { title: 'Inbox', badgeValue: '3', accessoryText: 'x', accessoryPlacement: 'topTrailing' }
  for (const image of ['a.png', 'b.png']) {
    assert.equal(model({ ...base, image }).badgeOnIcon, true)
  }
})

test('the markup has one anchor in the icon slot and one on the title box, outside the icon branch', () => {
  const icon = WXML.indexOf('class="cyl-animated-item-icon"')
  const title = WXML.indexOf('class="cyl-animated-item-title-box"')
  assert.ok(icon >= 0 && title > icon, 'a title box after the icon slot')
  assert.match(WXML.slice(icon, title), /wx:if="\{\{m\.badgeOnIcon\}\}" class="cyl-animated-item-badge-anchor"/)
  assert.match(WXML.slice(title), /wx:if="\{\{m\.badgeOnTitle\}\}" class="cyl-animated-item-badge-anchor"/)
})

test('the title box is positioned, so its anchor sits on the title text', () => {
  const wxss = fs.readFileSync(path.join(DIR, 'index.wxss'), 'utf8')
  assert.match(wxss, /\.cyl-animated-item-title-box \{[^}]*position: relative/)
})

test('a failed animation keeps the badge on the still image', () => {
  const base = { title: 'Inbox', badgeValue: '3', animationType: 'lottie', animationUrl: 'a.json', image: 'a.png' }
  const playing = model(base)
  assert.deepEqual([playing.usesEngine, playing.badgeOnIcon, playing.badgeOnTitle], [true, true, false])
  const failed = model({ ...base, animationFailed: true })
  assert.deepEqual([failed.usesEngine, failed.fallbackImage, failed.badgeOnIcon, failed.badgeOnTitle], [false, 'a.png', true, false])
})

test('a failed animation with no still image keeps the badge on the placeholder, or on the title when there is none', () => {
  const base = { title: 'Inbox', badgeValue: '3', animationType: 'lottie', animationUrl: 'a.json', animationFailed: true }
  const placeholder = model(base)
  assert.deepEqual([placeholder.showsIcon, placeholder.badgeOnIcon, placeholder.badgeOnTitle], [true, true, false])
  const none = model({ ...base, placeholderImage: '' })
  assert.deepEqual([none.showsIcon, none.badgeOnIcon, none.badgeOnTitle], [false, false, true])
})

test('a badge set before the image arrives shows on the image when it does', () => {
  const properties = { title: 'Inbox', badgeValue: '3', image: '' }
  const before = model(properties)
  assert.deepEqual([before.badgeShows, before.badgeOnTitle], [true, true])
  const after = model({ ...properties, image: 'https://example.com/late.png' })
  assert.deepEqual([after.badgeShows, after.badgeOnIcon, after.badgeOnTitle], [true, true, false])
})
