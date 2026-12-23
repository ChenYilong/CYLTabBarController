/**
 * [EN] The long press card (docs/Tab-Card.md, "Proposed API" and "Behavior"): a tab, or the plus button, with `longPressItems` in the configuration
 *      opens the same `cyl-tab-card` as More after its `longpress` event, which fires first and unchanged. Without items (none, an empty list, a
 *      bad list) nothing else happens. The lift of that press selects nothing; a chosen row closes the card and then emits `longpressitem` with the
 *      tab's index and identifier and the item's identifier; the card closes on the veil, a tap on any item (More included), the page going away,
 *      a resize and a hidden bar; a touch held on another item while it is open is no second long press; More and this card never show together.
 *      Run: `npm test`.
 * [CN] 长按卡片（docs/Tab-Card.md「Proposed API」「Behavior」）：配置中带 `longPressItems` 的 Tab 或 PlusButton，在其 `longpress` 事件（先于卡片且保持不变）之后
 *      打开与 More 相同的 `cyl-tab-card`。没有内容（没有、空列表、无效列表）时不发生其他事。这次长按的抬起不选中任何项；选择某行后关闭卡片，再发出带 Tab 的
 *      index 与 identifier 以及该项 identifier 的 `longpressitem`；点击遮罩、点击任意项（含 More）、页面离开、尺寸变化、TabBar 隐藏时卡片关闭；卡片打开时在其他项上
 *      按住不算第二次长按；More 与本卡片不会同时显示。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { DIR, cylLoad, cylMount, configuration, tabs, tap, moreKey, choose } = require('./helpers/cyl_bar_harness')
const { cardLoad, cardMount } = require('./helpers/cyl_card_harness')
const wxml = require('./helpers/wxml')

const names = (b) => b.events.map((event) => event.name)
const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const lift = (b, key) => { b.cylOnTouchEnd(); tap(b, key) }
const holdAndLift = (t, b, key) => { press(b, key); t.mock.timers.tick(500); lift(b, key) }
const ITEMS = () => [
  { identifier: 'first', title: 'First item' },
  { identifier: 'second', title: 'Second item', showsUnreadDot: true },
  { identifier: 'new', title: 'New item', kind: 'create' },
]
// [EN] A bar of `n` tabs (and a plus button when `plus`), `items` giving the longPressItems of a tab by identifier. [CN] n 个 Tab（`plus` 时加 PlusButton）的 TabBar；`items` 按 identifier 给出各 Tab 的 longPressItems。
const withItems = (n, plus, items, more) => {
  const config = { ...configuration(n, plus, more), CYLTabBarControllerTabBarItemsAttributes: tabs(n, (i) => (items[`t${i}`] ? { longPressItems: items[`t${i}`] } : {})) }
  if (plus && items.plus) config.CYLTabBarControllerPlusButton = { ...config.CYLTabBarControllerPlusButton, longPressItems: items.plus }
  return cylMount(cylLoad(), config)
}

test('without longPressItems a long press only emits the event; the lift selects nothing, as before', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(4, null, {})
  holdAndLift(t, b, 't1')
  assert.deepEqual(names(b), ['longpress'])
  assert.equal(b.data.cylPressOpen, false)
  assert.equal(b.data.selectedIdentifier, 't0')
})

test('an empty list, a non-list and entries without a title show no card; the event still fires', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const value of [[], null, 'rows', 7, { title: 'x' }, [null, { identifier: 'x' }, { title: 5 }, 'text']]) {
    const b = withItems(4, null, { t1: value })
    holdAndLift(t, b, 't1')
    assert.equal(b.data.cylPressOpen, false, JSON.stringify(value))
    assert.deepEqual(names(b), ['longpress'])
  }
})

test('items open the card on the pressed tab only, after the longpress event', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(4, null, { t2: ITEMS() })
  holdAndLift(t, b, 't1')
  assert.equal(b.data.cylPressOpen, false, 'another tab has no rows')
  press(b, 't2')
  t.mock.timers.tick(500)
  assert.deepEqual(names(b), ['longpress', 'longpress'])
  assert.equal(b.events[1].detail.identifier, 't2')
  assert.equal(b.data.cylPressOpen, true)
  assert.equal(b.data.cylCardSource, 'press')
  assert.deepEqual(b.data.cylCardAnchor, { x: 195, y: 776, width: 97.5, height: 48 }, 'the frame of the pressed tab')
  assert.deepEqual(b.data.cylCardMetrics, { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47, fontScale: 1 })
  assert.equal(b.data.cylCardRtl, false)
  assert.deepEqual(b.data.cylPressRows.map((row) => [row.title, row.kind, row.enabled, row.showsUnreadDot, row.checked, row.identifier]), [
    ['First item', 'normal', true, false, false, 'first'], ['Second item', 'normal', true, true, false, 'second'], ['New item', 'create', true, false, false, 'new'],
  ])
  assert.equal(new Set(b.data.cylPressRows.map((row) => row.key)).size, 3, 'a key per row')
})

test('the titles go through the strings table and the images through the image path, as those of a tab', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const config = configuration(4, null)
  config.CYLTabBarControllerTabBarItemsAttributes[1].longPressItems = [{ identifier: 'a', title: 'First item', image: 'a.png' }]
  const b = cylMount(cylLoad(), config, { strings: { 'First item': 'Erstes Element' }, imageBasePath: '/img' })
  holdAndLift(t, b, 't1')
  assert.deepEqual(b.data.cylPressRows.map((row) => [row.title, row.image]), [['Erstes Element', '/img/a.png']])
})

test('the rows reach the real card: a dot, a create icon without a dot, the card above the pressed tab', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(4, null, { t2: ITEMS() })
  holdAndLift(t, b, 't2')
  const card = cardMount(cardLoad(), {
    open: true, anchor: b.data.cylCardAnchor, metrics: b.data.cylCardMetrics, items: b.data.cylCardRows, rtl: b.data.cylCardRtl, isDark: b.data.cylCardIsDark, styleType: b.data.cylStyleType,
  })
  assert.deepEqual(card.data.rows.map((row) => [row.accessory, row.isCreate]), [['none', false], ['dot', false], ['none', true]])
  assert.ok(Math.abs(card.data.frame.y + card.data.frame.height - (776 - 10)) <= 1, 'bottom edge 10 above the tab')
})

test('the lift of the press that opened the card selects nothing and keeps the card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(4, null, { t2: ITEMS() })
  holdAndLift(t, b, 't2')
  assert.deepEqual(names(b), ['longpress'], 'no select, no reselect')
  assert.equal(b.data.selectedIdentifier, 't0')
  assert.equal(b.data.cylPressOpen, true)
  tap(b, 't2')
  assert.equal(b.data.cylPressOpen, false, 'the next tap on an item only closes the card')
  assert.deepEqual(names(b), ['longpress'])
})

test('a short tap on a tab with rows still selects it and opens nothing', () => {
  const b = withItems(4, null, { t1: ITEMS() })
  press(b, 't1')
  lift(b, 't1')
  assert.deepEqual(names(b), ['select'])
  assert.equal(b.data.cylPressOpen, false)
})

test('the plus button long press opens the card on the button, with the event detail of the plus button', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(4, {}, { plus: ITEMS() })
  press(b, 'plus')
  t.mock.timers.tick(500)
  assert.equal(b.events[0].detail.isPlusButton, true)
  assert.equal(b.data.cylPressOpen, true)
  assert.deepEqual(b.data.cylCardAnchor, { x: 155, y: 756, width: 80, height: 60 }, 'the plus button\'s own frame')
})

test('choosing a row closes the card, then reports `longpressitem` once; a disabled row does nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(4, null, { t1: [{ identifier: 'a', title: 'A' }, { identifier: 'off', title: 'Off', enabled: false }] })
  holdAndLift(t, b, 't1')
  const [first, off] = b.data.cylPressRows
  assert.equal(off.enabled, false)
  choose(b, off.key)
  t.mock.timers.tick(10)
  assert.deepEqual(names(b), ['longpress'])
  assert.equal(b.data.cylPressOpen, true, 'a disabled row leaves the card as it is')
  b.cylOnCardChoose({ detail: { key: first.key } })
  assert.equal(b.data.cylPressOpen, false, 'the card is closed at once')
  assert.deepEqual(names(b), ['longpress'], 'the choice is reported once the card is gone (the card says so: closed)')
  b.cylOnCardClosed()
  assert.deepEqual(names(b), ['longpress', 'longpressitem'])
  const detail = b.events[1].detail
  assert.deepEqual([detail.index, detail.identifier, detail.itemIdentifier, detail.isPlusButton], [1, 't1', 'a', false])
  assert.equal(b.data.selectedIdentifier, 't0', 'a row of this card is no tab: no select')
  choose(b, first.key)
  t.mock.timers.tick(10)
  assert.equal(names(b).filter((name) => name === 'longpressitem').length, 1, 'once')
})

test('a choice on the plus button reports the plus button', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(4, {}, { plus: ITEMS() })
  holdAndLift(t, b, 'plus')
  choose(b, b.data.cylPressRows[0].key)
  t.mock.timers.tick(10)
  const detail = b.events[b.events.length - 1].detail
  assert.deepEqual([b.events[b.events.length - 1].name, detail.identifier, detail.itemIdentifier, detail.isPlusButton], ['longpressitem', 'plus', 'first', true])
})

test('the card closes on the veil, a tap on any item, the page going away, a resize and a hidden bar', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const fresh = () => {
    const b = cylMount(definition, { ...configuration(4, null), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) })
    holdAndLift(t, b, 't1')
    assert.equal(b.data.cylPressOpen, true)
    return b
  }
  const closers = {
    'the veil': (b) => b.cylCloseMore(),
    'a tap on another tab': (b) => tap(b, 't3'),
    'a tap on the pressed tab': (b) => tap(b, 't1'),
    'the page hides (also the app going to the background)': (b) => definition.pageLifetimes.hide.call(b),
    'a resize': (b) => definition.pageLifetimes.resize.call(b, { windowWidth: 844, windowHeight: 390 }),
    'the bar hides': (b) => b.cylSetTabBarHidden(true),
  }
  Object.entries(closers).forEach(([name, close]) => {
    const b = fresh()
    close(b)
    assert.equal(b.data.cylPressOpen, false, name)
    assert.equal(b.data.selectedIdentifier, 't0', `${name}: the selection is unchanged`)
  })
})

test('a tap on More or the plus button while the card is open only closes it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(5, {}, { t1: ITEMS() })
  holdAndLift(t, b, 't1')
  tap(b, moreKey(b))
  assert.deepEqual([b.data.cylPressOpen, b.data.cylMoreOpen], [false, false], 'More does not open: the touch goes no further')
  holdAndLift(t, b, 't1')
  tap(b, 'plus')
  assert.deepEqual([b.data.cylPressOpen, names(b).includes('plustap')], [false, false])
})

test('a touch held on another item while the card is open is no second long press: no event, no new card, the lift closes', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(4, null, { t1: ITEMS(), t2: ITEMS() })
  holdAndLift(t, b, 't1')
  press(b, 't2')
  t.mock.timers.tick(2000)
  assert.deepEqual(names(b), ['longpress'], 'the second long press never reaches the bar')
  assert.equal(b.data.cylPressOpen, true)
  lift(b, 't2')
  assert.equal(b.data.cylPressOpen, false)
  assert.deepEqual(names(b), ['longpress'])
  assert.equal(b.data.selectedIdentifier, 't0')
})

test('the card keeps its rows while it fades out, and More and this card never show together', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(5, {}, { t1: ITEMS() })
  tap(b, moreKey(b))
  assert.equal(b.data.cylCardRows, b.data.cylMoreRows, 'the card is given one list, cylCardRows: the More rows while More is the source')
  b.cylShowBadgeValue('t4', '3')
  assert.equal(b.data.cylCardRows, b.data.cylMoreRows, 'a badge changes the rows of the open More card')
  assert.equal(b.data.cylCardRows[1].showsUnreadDot, true)
  tap(b, 't1')
  holdAndLift(t, b, 't1')
  assert.deepEqual([b.data.cylMoreOpen, b.data.cylPressOpen, b.data.cylCardSource], [false, true, 'press'])
  assert.equal(b.data.cylCardRows, b.data.cylPressRows, 'and the long press rows while that is')
  b.cylShowBadgeValue('t4', '')
  assert.equal(b.data.cylCardRows, b.data.cylPressRows, 'a badge elsewhere does not touch them')
  b.cylCloseMore()
  assert.equal(b.data.cylCardRows, b.data.cylPressRows, 'kept while the card fades out')
  tap(b, moreKey(b))
  assert.deepEqual([b.data.cylMoreOpen, b.data.cylPressOpen, b.data.cylCardSource], [true, false, 'more'])
  assert.equal(b.data.cylCardRows, b.data.cylMoreRows, 'More takes the card over again')
})

// [EN] As built; to change when the More sheet lands. [CN] 当前的实现；More 弹层落地后将改变。
test('a long press on More, as built, opens no card and asks for nothing; the callback still fires', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(5, {}, { t1: ITEMS() })
  press(b, moreKey(b))
  t.mock.timers.tick(500)
  assert.deepEqual([names(b), b.data.cylPressOpen, b.data.cylMoreOpen], [['longpress'], false, false])
})

test('the haptic on open follows the library\'s tab haptics: only when the app turned them on', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const buzzes = []
  const definition = cylLoad()
  global.wx.vibrateShort = (options) => buzzes.push(options.type)
  const mount = (extra) => cylMount(definition, { ...configuration(4, null, extra), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }, undefined, { stubs: false })
  holdAndLift(t, mount({}), 't1')
  assert.deepEqual(buzzes, [], 'haptics off: none')
  holdAndLift(t, mount({ CYLTabBarControllerTabButtonTapHapticStyle: 'light' }), 't1')
  assert.deepEqual(buzzes, ['light'], 'haptics on: one on open, none on the swallowed lift')
  delete global.wx.vibrateShort
})

test('the template draws the one card for both sources', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const card = wxml.find(tree, (node) => node.tag === 'cyl-tab-card')
  assert.equal(card.attrs.open, '{{(cylMoreOpen || cylPressOpen) && !tabBarHidden}}')
  // [EN] No ternary here: WeChat DevTools 2.02 / base library 3.18.1 handed the card an empty list for `a === 'b' ? rows : other`, so the bar picks the rows itself. [CN] 这里不用三元表达式：微信开发者工具 2.02 / 基础库 3.18.1 对 `a === 'b' ? rows : other` 给卡片传的是空列表，所以由 TabBar 自己选择行。
  assert.equal(card.attrs.items, '{{cylCardRows}}')
  assert.equal(card.attrs['bind:close'], 'cylCloseMore')
})

test('the longpress event is out before the card state is written', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = withItems(4, null, { t2: ITEMS() })
  let seen = null
  const write = b.setData
  b.setData = function (patch, callback) {
    if (patch.cylPressOpen) seen = names(b)
    return write.call(this, patch, callback)
  }
  press(b, 't2')
  t.mock.timers.tick(500)
  assert.deepEqual(seen, ['longpress'], 'the callbacks fire first and unchanged; the card follows')
})
