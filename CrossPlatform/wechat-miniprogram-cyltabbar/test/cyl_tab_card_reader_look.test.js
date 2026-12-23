/**
 * [EN] What the card does to the reader and to the pressed look. `aria-expanded` of "More" is the card's open state (it turns false when the card starts
 *      to fade, as `aria-hidden` of the bar does, and not 150 ms later with the held look), and only More has it; the pressed tab loses its pressed look
 *      while a card is open (docs/Tab-Card.md: when the card takes over, the pressed tab's pressed look is reset); the row of the current folded tab is
 *      read as selected; a row reads its own accessibility label (the badge text of a folded tab), not its bare title; the Close control's box lies inside
 *      the surface (no negative margin), so a reader that skips clipped empty nodes outside the box still reaches it. Run: `npm test`.
 * [CN] 卡片对读屏与按压外观的影响。「More」的 `aria-expanded` 是卡片的打开状态（卡片开始淡出时即变为 false，与 TabBar 的 `aria-hidden` 一致，而不是随保持的外观晚 150 ms），
 *      且只有 More 有它；卡片打开时被按的 Tab 失去按压外观（docs/Tab-Card.md：卡片接管时，被按 Tab 的按压外观被重置）；当前折叠 Tab 所在的行被读作已选中；
 *      行读出自己的无障碍标签（折叠 Tab 的角标文字），而不是单纯的标题；关闭控件的盒子位于表面之内（没有负外边距），因此跳过表面之外被裁剪空节点的读屏仍能触及它。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey, moreSlot, DIR, cardTap } = require('./helpers/cyl_bar_harness')
const { cardLoad, cardMount, DIR: CARD_DIR } = require('./helpers/cyl_card_harness')
const wxml = require('./helpers/wxml')
const { declarations } = require('./helpers/wxss')

const barTree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
const cardTree = wxml.readTemplate(path.join(CARD_DIR, 'index.wxml'))
const itemTree = wxml.readTemplate(path.join(DIR, '..', 'cyl-tab-bar-item', 'index.wxml'))
const ITEMS = () => [{ identifier: 'first', title: 'First item' }]
const moreBar = () => cylMount(cylLoad(), configuration(5, {}), undefined, { defer: true })
const pressBar = () => cylMount(cylLoad(), { ...configuration(4, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }, undefined, { defer: true })

test('aria-expanded is the open state of the card: true while it is open, false from the first moment of the fade, and only More has it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  assert.equal(moreSlot(b).expanded, false)
  cardTap(b); b.flushQueries()
  assert.equal(moreSlot(b).expanded, true)
  b.cylCloseMore()
  assert.equal(moreSlot(b).looksSelected, true, 'the look is held for the fade')
  assert.equal(moreSlot(b).expanded, false, 'but the control is no longer expanded')
  b.cylOnCardClosed()
  assert.equal(moreSlot(b).expanded, false)
  assert.ok(b.data.cylSlots.filter((slot) => !slot.isMore).every((slot) => !('expanded' in slot) && !('open' in slot)), 'no other slot has it')
  const node = wxml.find(barTree, (candidate) => candidate.attrs['wx:for'] === '{{cylSlots}}')
  assert.equal(node.attrs['aria-expanded'], '{{item.expanded}}')
  const root = wxml.find(barTree, (candidate) => /(^|\s)cyl-tab-bar(\s|$)/.test(candidate.attrs.class || ''))
  assert.match(root.attrs['aria-hidden'], /cylMoreOpen/, 'the bar root is hidden by the same state')
})

test('the long press card is no expansion of More', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }, undefined, { defer: true })
  b.cylOnTouchStart({ currentTarget: { dataset: { key: 't1' } } })
  t.mock.timers.tick(500)
  b.flushQueries()
  assert.equal(b.data.cylPressOpen, true)
  assert.equal(moreSlot(b).expanded, false)
})

test('the pressed look of a tab is off while a card is open: the item takes `cardOpen` and the bar hands it the open state', () => {
  const item = wxml.find(itemTree, (node) => 'hover-class' in node.attrs)
  assert.equal(item.attrs['hover-class'], "{{cardOpen ? 'none' : 'cyl-item-pressed'}}", 'no pressed look while a card is open, the pressed class else')
  assert.equal(item.attrs['hover-stay-time'], '120', 'the pressed look stays 120 ms after the finger lifts, so a quick tap shows it')
  const style = require('node:fs').readFileSync(path.join(DIR, '..', 'cyl-tab-bar-item', 'index.wxss'), 'utf8')
  assert.match(style, /\.cyl-item-pressed\s*\{/, 'the class the item takes exists')
  const itemSource = require('node:fs').readFileSync(path.join(DIR, '..', 'cyl-tab-bar-item', 'index.js'), 'utf8')
  assert.match(itemSource, /cardOpen: \{ type: Boolean, value: false \}/, 'closed by default')
  const slot = wxml.find(barTree, (node) => node.tag === 'cyl-tab-bar-item')
  assert.equal(slot.attrs['card-open'], '{{cylMoreOpen || cylPressOpen}}')
})

test('the row of the current folded tab is read as selected; the other rows are not', () => {
  const row = wxml.find(cardTree, (node) => node.attrs['wx:for'] === '{{rows}}')
  assert.equal(row.attrs['aria-selected'], '{{item.checked}}')
  const card = cardMount(cardLoad(), { open: false })
  const base = { title: 'A', image: 'a.png', kind: 'normal', enabled: true }
  card.setData({
    open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
    metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
    items: [{ ...base, key: 'a', checked: true }, { ...base, key: 'b' }],
  })
  assert.deepEqual(card.data.rows.map((entry) => entry.checked), [true, false])
})

test('a row reads its accessibility label, which carries a folded tab\'s badge, and falls back to its title', () => {
  const card = cardMount(cardLoad(), { open: false })
  const base = { image: 'a.png', kind: 'normal', enabled: true }
  card.setData({
    open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
    metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
    items: [{ ...base, key: 'a', title: 'Tab 4', accessibilityLabel: 'Tab 4, 3' }, { ...base, key: 'b', title: 'Tab 5' }, { ...base, key: 'c', title: '' }],
  })
  assert.deepEqual(card.data.rows.map((entry) => entry.label), ['Tab 4, 3', 'Tab 5', ''])
})

test('a folded tab with a number reads it, one with a dot adds nothing (as on the bar), through the real bar', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  b.cylShowBadgeValue('t3', '3')
  b.cylShowBadge('t4')
  const rows = moreSlot(b).rows
  assert.deepEqual(rows.map((row) => row.accessibilityLabel), ['Tab 3, 3', 'Tab 4'])
})

test('the Close control\'s box lies inside the surface: no negative margin, placed at the corner', () => {
  const rule = declarations(path.join(CARD_DIR, 'index.wxss'), '.cyl-card-close')
  assert.equal(rule.top, '0')
  assert.equal(rule.left, '0')
  assert.ok(!rule.margin || /^0(px)?$/.test(rule.margin), `margin ${rule.margin}`)
  assert.ok(!rule['margin-top'] && !rule['margin-left'], 'no side margins either')
})
