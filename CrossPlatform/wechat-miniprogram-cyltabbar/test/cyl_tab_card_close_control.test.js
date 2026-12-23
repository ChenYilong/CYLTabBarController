/**
 * [EN] A way out of the card for a screen reader (C2 follow-up): with the bar's root and the veil hidden from the reader, the card has its own
 *      control, a button named by the localised "Close" (`strings.Close`, else "Close") that is the first thing in the card's reader order and closes
 *      the card with no choice, as a tap on the veil does. It is clipped to one pixel and absolutely placed, so it takes no layout room, and it is
 *      neither `display: none`, `visibility: hidden` nor `aria-hidden` (a reader would skip it). Run: `npm test`.
 * [CN] 读屏用户离开卡片的途径（C2 的后续）：TabBar 根节点与遮罩对读屏隐藏后，卡片自带一个控件：名称为本地化「Close」（`strings.Close`，否则 "Close"）的按钮，
 *      位于卡片读屏顺序的第一位，关闭卡片且不做选择，与点击遮罩相同。它被裁剪为 1 像素并绝对定位，因此不占布局空间，且不是 `display: none`、
 *      `visibility: hidden` 或 `aria-hidden`（读屏会跳过它）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { DIR, cylLoad, cylMount, configuration, tap } = require('./helpers/cyl_bar_harness')
const { wireCard, evaluate } = require('./helpers/cyl_card_wiring')
const { cardLoad, cardMount, DIR: CARD_DIR } = require('./helpers/cyl_card_harness')
const wxml = require('./helpers/wxml')
const { declarations } = require('./helpers/wxss')

const cardTree = wxml.readTemplate(path.join(CARD_DIR, 'index.wxml'))
const barTree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
const surface = wxml.find(cardTree, (node) => /(^|\s)cyl-card-surface(\s|$)/.test(node.attrs.class || ''))
const control = () => wxml.find(cardTree, (node) => /(^|\s)cyl-card-close(\s|$)/.test(node.attrs.class || ''))
const FADE = 150

test('the card has a Close button, first in its reader order, named by closeLabel, never hidden from the reader', () => {
  const node = control()
  assert.ok(node, 'a control with the class cyl-card-close')
  assert.equal(surface.children.find((child) => child.tag), node, 'the first element of the card')
  assert.equal(node.attrs['aria-role'], 'button')
  assert.equal(node.attrs['aria-label'], '{{closeLabel}}')
  assert.equal(node.attrs['aria-hidden'], undefined, 'a reader must reach it')
  assert.equal(node.attrs['wx:if'], undefined, 'it exists whenever the card does')
  assert.equal(node.attrs.bindtap, 'cylOnVeil', 'the path of a tap on the veil: close, no choice')
})

test('it is a clipped 1 px box that takes no layout room and no pixel', () => {
  const rule = declarations(path.join(CARD_DIR, 'index.wxss'), '.cyl-card-close')
  assert.equal(rule.position, 'absolute')
  assert.equal(rule.width, '1px')
  assert.equal(rule.height, '1px')
  assert.equal(rule.overflow, 'hidden')
  assert.match(rule['clip-path'] || '', /inset\(50%\)/)
  assert.notEqual(rule.display, 'none')
  assert.notEqual(rule.visibility, 'hidden')
  assert.notEqual(rule.opacity, '0')
})

test('the card closes with no choice when it is used, once, and a fading card ignores it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const card = cardMount(cardLoad(), {
    open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
    metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
    items: [{ key: 'a', title: 'A', image: 'a.png', kind: 'normal', enabled: true }],
  })
  const handler = control().attrs.bindtap
  card[handler]()
  assert.deepEqual(card.events.map((event) => event.name), ['close'])
  card.setData({ open: false })
  card.cylSync()
  card[handler]()
  assert.deepEqual(card.events.map((event) => event.name), ['close'], 'a fading card takes no input')
})

test('through the real bar: the control closes More\'s card, selects nothing and emits nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), configuration(5, {}))
  const { card } = wireCard(b)
  const before = b.data.selectedIdentifier
  tap(b, b.data.cylSlots.find((slot) => slot.isMore).key)
  assert.equal(card.data.mounted, true)
  card[control().attrs.bindtap]()
  t.mock.timers.tick(FADE)
  assert.equal(card.data.mounted, false)
  assert.equal(b.data.cylMoreOpen, false)
  assert.equal(b.data.selectedIdentifier, before)
  assert.deepEqual(b.events.map((event) => event.name), [])
})

test('the bar names it from strings.Close, else "Close", and hands the name to the card', () => {
  const element = wxml.find(barTree, (node) => node.tag === 'cyl-tab-card')
  assert.equal(element.attrs['close-label'], '{{cylCloseLabel}}')
  const plain = cylMount(cylLoad(), configuration(5, {}))
  assert.equal(evaluate(element.attrs['close-label'], plain.data), 'Close')
  const localized = cylMount(cylLoad(), configuration(5, {}), { strings: { Close: '关闭' } })
  assert.equal(evaluate(element.attrs['close-label'], localized.data), '关闭')
  const empty = cylMount(cylLoad(), configuration(5, {}), { strings: { Close: '' } })
  assert.equal(evaluate(element.attrs['close-label'], empty.data), 'Close', 'an empty string is no name')
  const { card } = wireCard(localized)
  assert.equal(card.data.closeLabel, '关闭')
})

test('before the bar has rendered, and for a card used on its own, the name is "Close"', () => {
  assert.equal(cardMount(cardLoad(), {}).data.closeLabel, 'Close')
  assert.equal(cylLoad().data.cylCloseLabel, 'Close')
})
