/**
 * [EN] The scrollable mode of the Mini Program bar, as far as Node can check it (rule ids of docs/Tab-Bar-Scroll.md): the values and their
 *      precedence, the fixed mode unchanged, the data and template of the row, when the row is placed, touches on a moving row. The layout itself
 *      is CSS: its rules are pinned here as text and were run in the WeChat DevTools simulator. Run: `npm test`.
 * [CN] 小程序 TabBar 的可滚动模式中 Node 能检查的部分（docs/Tab-Bar-Scroll.md 的规则编号）：取值及优先级、固定模式不变、该行的数据与模板、何时定位该行、
 *      触摸移动中的行。布局本身由 CSS 完成：其规则在此按文本固定，并在微信开发者工具模拟器中运行过。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { DIR, cylLoad, cylMount, tabs, configuration, bar, tap, moreKey, moreSlot } = require('./helpers/cyl_bar_harness')
const wxml = require('./helpers/wxml')
const { declarations } = require('./helpers/wxss')
const { cylScrollSettings } = require(path.join(DIR, 'cyl_scroll_mode.js'))

const SCROLL = { CYLTabBarControllerScrollMode: 'scrollable' }
const scrolling = (n, plus, properties, more) => bar(n, plus, properties, { ...SCROLL, ...more })
const CSS = path.join(DIR, 'index.wxss')
const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
const source = wxml.readSource(path.join(DIR, 'index.wxml'))
const scrollView = wxml.find(tree, (node) => node.tag === 'scroll-view')
const writes = (b) => {
  const patches = []
  const original = b.setData
  b.setData = function (patch, callback) { patches.push(patch); original.call(this, patch, callback) }
  return patches
}
const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const names = (b) => b.events.map((event) => event.name)

test('V1: the mode in any letter case, with or without the prefix, or 0 and 1; anything else is fixed', () => {
  const mode = (value) => cylScrollSettings({}, { CYLTabBarControllerScrollMode: value }).scrollable
  for (const value of ['scrollable', 'Scrollable', 'CYLTabBarScrollModeScrollable', 'cyltabbarscrollmodescrollable', 1, '1']) {
    assert.equal(mode(value), true, String(value))
  }
  for (const value of [undefined, null, '', 'fixed', 'CYLTabBarScrollModeFixed', 0, '0', 2, 'scroll', true, {}]) {
    assert.equal(mode(value), false, String(value))
  }
})

test('V1: the space is a finite number of 0 or more, also as text, else 24; a wrong value is logged once', (t) => {
  const warn = t.mock.method(console, 'warn', () => {})
  const space = (value) => cylScrollSettings({}, { CYLTabBarControllerItemSpaceInScrollMode: value }).space
  assert.deepEqual([0, 12.5, '16', 100].map(space), [0, 12.5, 16, 100])
  assert.deepEqual([undefined, null, ''].map(space), [24, 24, 24])
  assert.equal(warn.mock.callCount(), 0, 'a value that is not set is no wrong value')
  assert.deepEqual([-1, ' ', 'wide', Number.NaN, Infinity, true].map(space), [24, 24, 24, 24, 24, 24])
  assert.ok(warn.mock.callCount() > 0)
  const count = warn.mock.callCount()
  space(-1)
  assert.equal(warn.mock.callCount(), count, 'the same value again is not logged again')
})

test('V2: a set property wins over the configuration, and changing it renders again', () => {
  const b = scrolling(4, {}, { scrollMode: 'fixed' })
  assert.equal(b.data.cylScrollable, false, 'scroll-mode="fixed" overrides a scrollable configuration')
  b.setData({ scrollMode: 'scrollable' })
  assert.equal(b.data.cylScrollable, true)
  b.setData({ itemSpaceInScrollMode: 40 })
  assert.match(b.data.cylScrollStyle, /--cyl-space-half: 20px/)
  b.setData({ itemSpaceInScrollMode: '' })
  assert.match(b.data.cylScrollStyle, /--cyl-space-half: 12px/)
  const zero = bar(4, {}, { itemSpaceInScrollMode: 0 }, { ...SCROLL, CYLTabBarControllerItemSpaceInScrollMode: 40 })
  assert.match(zero.data.cylScrollStyle, /--cyl-space-half: 0px/, '0 is a set value')
})

test('V3: a fixed bar writes no scroll data, and its slots are those of a bar that never heard of the mode', () => {
  const plain = bar(5, {})
  const overridden = scrolling(5, {}, { scrollMode: 'fixed' })
  assert.deepEqual(overridden.data.cylSlots, plain.data.cylSlots)
  assert.ok(plain.data.cylSlots.every((slot) => !('sizer' in slot)))
  const patches = writes(plain)
  plain.cylRender()
  tap(plain, 't1')
  plain.setData({ tabBarHidden: true })
  plain.setData({ tabBarHidden: false })
  assert.deepEqual(patches.flatMap((patch) => Object.keys(patch)).filter((key) => /^cylScroll/.test(key)), [])
})

test('V3: the template draws the fixed bar\'s slots as its own children, every scroll node behind cylScrollable', () => {
  assert.match(source, /<block wx:if="\{\{!cylScrollable\}\}">\s*<include|<block wx:if="\{\{!cylScrollable\}\}">\s*<!--/)
  // [EN] A new anchor node for every target: WeChat looks for the id before it renames a node that stayed (component test of S1). [CN] 每个目标一个新的锚点节点：对保留的节点，微信在改名之前就查找该 id。
  assert.match(source, /wx:for="\{\{cylScrollable && item\.key === cylScrollKey && cylScrollTarget \? \[cylScrollTarget\] : \[\]\}\}" wx:for-item="anchor" wx:key="\*this" id="\{\{anchor\}\}" class="cyl-scroll-anchor"/)
  assert.match(source, /wx:if="\{\{cylScrollable\}\}" class="cyl-scroll-sizer"/)
  const text = require('node:fs').readFileSync(path.join(DIR, 'index.wxml'), 'utf8')
  assert.equal(text.match(/<include src="cyl_slots\.wxml" \/>/g).length, 2, 'both modes draw the one file of slots')
})

test('W1, W5: a slot is sized by both its titles in their fonts, the same before and after it is selected', () => {
  const items = tabs(3, (i) => (i === 1 ? { CYLTabBarItemSelectedTitle: 'A much longer selected title', CYLTabBarItemSelectedTitleFont: 'bold:14' } : {}))
  const b = cylMount(cylLoad(), { CYLTabBarControllerTabBarItemsAttributes: items, ...SCROLL }, undefined)
  const before = b.data.cylSlots[1].sizer
  assert.deepEqual(before.map((line) => line.text), ['Tab 1', 'A much longer selected title'])
  assert.match(before[1].style, /font-size: 14px/)
  tap(b, 't1')
  assert.deepEqual(b.data.cylSlots[1].sizer, before)
  assert.deepEqual(b.data.cylSlots.map((slot) => slot.sizer.length), [2, 2, 2])
  const sizer = wxml.find(tree, (node) => node.attrs.class === 'cyl-scroll-sizer')
  assert.ok(wxml.find(sizer, (node) => node.attrs['wx:for'] === '{{item.sizer}}'), 'the lines are drawn')
})

test('W2 to W4: equal shares, never narrower than the content; the plus button in the flow, without the space (stylesheet)', () => {
  const slot = declarations(CSS, '.cyl-scroll-row .cyl-tab')
  assert.equal(slot.flex, '1 0 0')
  assert.equal(slot['min-width'], 'max-content')
  const row = declarations(CSS, '.cyl-scroll-row')
  assert.equal(row.width, 'max-content')
  assert.equal(row['min-width'], '100%')
  assert.equal(declarations(CSS, '.cyl-scroll-row .cyl-plus-button').position, 'relative')
  const plus = declarations(CSS, '.cyl-scroll-row .cyl-plus-slot .cyl-scroll-sizer')
  assert.equal(plus.padding, '0')
  assert.equal(plus['min-width'], 'calc(var(--cyl-scroll-view) / var(--cyl-slot-count, 1) / 2)')
  assert.equal(declarations(CSS, '.cyl-scroll-sizer').padding, '0 var(--cyl-space-half, 12px)')
  assert.equal(declarations(path.join(DIR, '..', 'cyl-tab-bar-item', 'index.wxss'), '.cyl-item').padding, '0 var(--cyl-space-half, 0px)')
  assert.equal(declarations(CSS, '.cyl-more-content').padding, '0 var(--cyl-space-half, 0px)')
  assert.match(scrolling(8, {}, undefined, { CYLTabBarControllerPlusButton: undefined }).data.cylScrollStyle, /--cyl-slot-count: 8;/)
})

test('M1, M2: the background stays on the bar, the slots move in the scroll-view (template and stylesheet)', () => {
  const root = tree.children.find((node) => /\bcyl-tab-bar\b/.test(node.attrs.class || ''))
  assert.equal(root.attrs.style, '{{cylBarStyle}}')
  assert.ok(root.children.includes(scrollView))
  assert.equal(scrollView.attrs.style, '{{cylScrollStyle}}')
  assert.ok(scrollView.children.some((node) => node.attrs.class === 'cyl-scroll-row'))
  assert.equal(scrollView.attrs['scroll-x'], '{{!(cylMoreOpen || cylPressOpen || cylSheetOpen)}}')
  assert.equal(declarations(CSS, '.cyl-scroll')['background-color'], undefined)
})

test('M3: the row starts above the bar by the raise and the room for badges; the room above lets touches through', () => {
  const headroom = (plus) => Number(/--cyl-headroom: ([\d.]+)px/.exec(scrolling(4, plus).data.cylScrollStyle)[1])
  assert.equal(headroom(null), 32)
  const raised = headroom({ CYLPlusButtonSize: { width: 56, height: 90 }, CYLPlusButtonCenterYMultiplier: 0, CYLPlusButtonCenterYOffset: 0 })
  assert.ok(raised > headroom({}), 'a higher button, more room')
  const larger = headroom({ CYLPlusButtonTouchableAreaScale: 2 })
  assert.ok(larger > headroom({}), 'a larger touchable area, more room')
  assert.equal(declarations(CSS, '.cyl-scroll').top, 'calc(0px - var(--cyl-headroom, 32px))')
  assert.equal(declarations(CSS, '.cyl-scroll-row')['padding-top'], 'var(--cyl-headroom, 32px)')
  assert.equal(declarations(CSS, '.cyl-scroll')['pointer-events'], 'none')
  assert.equal(declarations(CSS, '.cyl-scroll-row .cyl-tab')['pointer-events'], 'auto')
  assert.equal(declarations(CSS, '.cyl-style-liquidGlass .cyl-scroll').left, 'var(--cyl-scroll-inset)')
  assert.equal(declarations(CSS, '.cyl-style-liquidGlass .cyl-scroll')['--cyl-scroll-inset'], '14px')
})

test('S1: the selected slot gets a new target on the first layout and when the selection changes', () => {
  const b = scrolling(8, null)
  assert.equal(b.data.cylScrollKey, 't0')
  const first = b.data.cylScrollTarget
  assert.match(first, /^cyl-scroll-\d+$/)
  tap(b, 't5')
  assert.equal(b.data.cylScrollKey, 't5')
  assert.notEqual(b.data.cylScrollTarget, first)
  const second = b.data.cylScrollTarget
  tap(b, 't5')
  assert.equal(b.data.cylScrollTarget, second, 'the selected tab again is no change')
})

test('S1: the plus button with a page is a slot the row goes to', () => {
  const b = scrolling(4, {})
  tap(b, 'plus')
  assert.equal(b.data.cylScrollKey, 'plus')
})

test('S1: a new width, a new order, other tabs and another space place the row again; a hidden bar gets it when shown', () => {
  const b = scrolling(8, null, { selectedIdentifier: 't5' })
  let last = b.data.cylScrollTarget
  const changed = (what) => {
    assert.notEqual(b.data.cylScrollTarget, last, what)
    last = b.data.cylScrollTarget
  }
  b.cylWindowWidth = 700
  b.cylUpdateScroll()
  changed('a new width')
  b.setData({ itemSpaceInScrollMode: 8 })
  changed('another space')
  b.setData({ hiddenIdentifiers: ['t0'] })
  changed('other tabs')
  const moved = tabs(8)
  moved.unshift(moved.pop())
  b.setData({ configuration: { CYLTabBarControllerTabBarItemsAttributes: moved, ...SCROLL } })
  changed('a new order')
  b.setData({ tabBarHidden: true })
  assert.equal(b.data.cylScrollTarget, '', 'no layout while hidden')
  b.setData({ tabBarHidden: false })
  assert.match(b.data.cylScrollTarget, /^cyl-scroll-\d+$/)
})

test('S1: the anchor is half a view before the selected slot\'s middle (stylesheet)', () => {
  assert.equal(declarations(CSS, '.cyl-scroll-anchor').left, 'calc(50% - var(--cyl-scroll-view) / 2)')
  assert.equal(declarations(CSS, '.cyl-scroll')['--cyl-scroll-view'], '100vw')
  assert.equal(declarations(CSS, '.cyl-style-liquidGlass .cyl-scroll')['--cyl-scroll-view'], 'calc(100vw - 44px - 2 * var(--cyl-scroll-inset))')
  assert.equal(declarations(CSS, '.cyl-style-liquidGlass .cyl-scroll').width, 'auto', 'a scroll-view is 100% wide unless told')
  assert.equal(scrollView.attrs['scroll-into-view'], '{{cylScrollTarget}}')
  assert.equal(scrollView.attrs['scroll-with-animation'], undefined, 'no animation on this platform')
  assert.equal(declarations(CSS, '.cyl-scroll-anchor').position, 'absolute')
})

test('S2: a badge, a theme and an opening card do not move the row', () => {
  const b = scrolling(8, null, undefined, { CYLTabBarControllerTabBarItemsAttributes: tabs(8, (i) => (i === 0 ? { longPressItems: [{ identifier: 'r', title: 'Row 1' }] } : {})) })
  const target = b.data.cylScrollTarget
  b.cylShowBadgeValue('t3', '7')
  b.cylSystemTheme = 'dark'
  b.cylRender()
  b.cylOpenPressCard('t0', b.cylDetail('t0'))
  b.setData({ cylPressOpen: false })
  assert.equal(b.data.cylScrollTarget, target)
})

test('S5: while a long press card is open the row is not moved; a selection made then places it after the card closed', () => {
  const b = scrolling(8, null, undefined, { CYLTabBarControllerTabBarItemsAttributes: tabs(8, (i) => (i === 0 ? { longPressItems: [{ identifier: 'r', title: 'Row 1' }] } : {})) })
  const target = b.data.cylScrollTarget
  b.cylOpenPressCard('t0', b.cylDetail('t0'))
  assert.equal(b.data.cylPressOpen, true)
  b.cylSelect('t5')
  assert.equal(b.cylSelectedKey, 't5')
  assert.equal(b.data.cylPressOpen, true)
  assert.equal(b.data.cylScrollTarget, target)
  b.cylCloseMore()
  assert.equal(b.data.cylScrollKey, 't5')
  assert.notEqual(b.data.cylScrollTarget, target)
})

test('S3: the row scrolls natively, without bounce or bar', () => {
  assert.equal(scrollView.attrs.enhanced, '{{true}}')
  assert.equal(scrollView.attrs.bounces, '{{false}}')
  assert.equal(scrollView.attrs['show-scrollbar'], '{{false}}')
  assert.equal(scrollView.attrs.bindscroll, 'cylOnScroll')
})

test('S4: a touch on a moving row only stops it: no tap, no long press', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout', 'Date'], now: 1000 })
  const b = scrolling(8, null)
  t.mock.timers.tick(1000)
  b.cylOnScroll()
  press(b, 't3')
  t.mock.timers.tick(600)
  b.cylOnTouchEnd({ currentTarget: { dataset: { key: 't3' } } })
  t.mock.timers.tick(100)
  tap(b, 't3')
  assert.deepEqual(names(b), [])
  assert.equal(b.data.cylScrollKey, 't0')
  press(b, 't3')
  tap(b, 't3')
  assert.deepEqual(names(b), ['select'], 'the next touch is a normal tap')
})

test('S4: a row that starts to move under a held finger ends the long press; the bar\'s own placing does not', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout', 'Date'], now: 1000 })
  const b = scrolling(8, null)
  t.mock.timers.tick(1000)
  press(b, 't2')
  t.mock.timers.tick(100)
  b.cylOnScroll()
  t.mock.timers.tick(600)
  assert.deepEqual(names(b), [])
  const own = scrolling(8, null)
  t.mock.timers.tick(1000)
  tap(own, 't6')
  own.cylOnScroll()
  press(own, 't2')
  t.mock.timers.tick(600)
  assert.deepEqual(names(own).slice(-1), ['longpress'], 'the scroll of the bar\'s own target is no move of the user')
})

// [EN] No tab folds in the scrollable mode (F1): every slot is a tab or the plus button, the tabs in the app's order.
// [CN] 可滚动模式下没有折叠的 Tab（F1）：每个槽位是一个 Tab 或 PlusButton，Tab 按 App 的顺序排列。
const everyTab = (b, n, plus, what) => {
  assert.equal(b.data.cylSlots.filter((slot) => slot.isMore).length, 0, what)
  assert.deepEqual(b.data.cylSlots.filter((slot) => !slot.isPlusButton).map((slot) => slot.key), tabs(n).map((item) => item.CYLTabBarItemIdentifier), what)
  assert.equal(b.data.cylSlots.length, plus ? n + 1 : n, what)
}
const symmetric = (on) => ({ CYLPlusButtonKeepsItemsSymmetric: on })

test('F1: 3, 5 and 8 tabs, with and without a plus button, symmetry on and off: a scrollable bar shows every tab and no "More"', () => {
  for (const n of [3, 5, 8]) {
    for (const plus of [null, symmetric(true), symmetric(false)]) {
      const what = `${n} tabs, ${JSON.stringify(plus)}`
      everyTab(scrolling(n, plus), n, plus, what)
    }
  }
})

test('F1: the plus button stays at its own index in the scrollable mode', () => {
  for (const index of [0, 1, 4]) {
    const b = scrolling(5, { CYLPlusButtonIndexInTabBar: index })
    assert.equal(b.data.cylSlots.findIndex((slot) => slot.isPlusButton), index)
  }
})

test('F1: hidden tabs before the plus button do not push it from its own index', () => {
  const b = scrolling(5, { CYLPlusButtonIndexInTabBar: 4 }, { hiddenIdentifiers: ['t0'] })
  assert.deepEqual(b.data.cylSlots.map((slot) => slot.key), ['t1', 't2', 't3', 'plus', 't4'])
})

test('F1: a change of the mode folds and unfolds, both ways', () => {
  const b = bar(5, {})
  const fixed = b.data.cylSlots.map((slot) => slot.key)
  assert.ok(moreSlot(b))
  b.setData({ scrollMode: 'scrollable' })
  everyTab(b, 5, {}, 'fixed to scrollable')
  b.setData({ scrollMode: 'fixed' })
  assert.deepEqual(b.data.cylSlots.map((slot) => slot.key), fixed)
  const other = scrolling(5, {})
  everyTab(other, 5, {}, 'scrollable from the start')
  other.setData({ scrollMode: 'fixed' })
  assert.deepEqual(other.data.cylSlots.map((slot) => slot.key), fixed)
})

test('F1: a saved order is not applied while no tab folds (symmetry off, the scrollable mode), stays stored and comes back', () => {
  const items = tabs(5, (i) => ({ CYLTabBarItemIdentifier: `t${i}` }))
  const config = (more) => ({ ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: items, ...more })
  const keys = (b) => b.data.cylSlots.map((slot) => slot.item?.title ?? 'plus')
  for (const [what, off, on] of [['symmetry off', { configuration: config({ CYLTabBarControllerPlusButton: { CYLPlusButtonKeepsItemsSymmetric: false } }) }, { configuration: config() }],
    ['scrollable', { scrollMode: 'scrollable' }, { scrollMode: 'fixed' }]]) {
    const b = cylMount(cylLoad(), config(), undefined)
    const app = keys(b)
    tap(b, moreKey(b))
    b.cylOnSheetReorder({ detail: { from: 4, to: 1 } })
    b.cylOnSheetClose({ detail: { route: 'done' } })
    const user = keys(b)
    const stored = JSON.stringify(wx.cylTestStorage.stored)
    assert.notDeepEqual(user, app, what)
    b.setData(off)
    assert.deepEqual(b.data.cylSlots.filter((slot) => !slot.isPlusButton).map((slot) => slot.item.title), items.map((item) => item.CYLTabBarItemTitle), what)
    assert.equal(JSON.stringify(wx.cylTestStorage.stored), stored, what)
    b.setData(on)
    assert.deepEqual(keys(b), user, what)
  }
})

test('F1: no folded tab for the card or the More sheet: neither opens, and an open sheet closes when the bar turns scrollable', () => {
  const b = scrolling(5, {})
  b.cylToggleMore()
  assert.ok(!b.data.cylMoreOpen && !b.data.cylSheetOpen)
  tap(b, 't4')
  assert.equal(b.cylSelectedKey, 't4')
  assert.ok(!b.data.cylMoreOpen && !b.data.cylSheetOpen)
  const open = bar(5, {})
  tap(open, moreKey(open))
  assert.equal(open.data.cylSheetOpen, true)
  open.setData({ scrollMode: 'scrollable' })
  assert.ok(!open.data.cylSheetOpen)
  assert.equal(open.cylOrdering().isOpen(), false)
})

test('S1: a bar that follows a tap on another bar places its own row', () => {
  const definition = cylLoad()
  const config = configuration(8, null, SCROLL)
  const first = cylMount(definition, config)
  const second = cylMount(definition, config)
  const target = second.data.cylScrollTarget
  tap(first, 't6')
  assert.equal(second.data.cylScrollKey, 't6')
  assert.notEqual(second.data.cylScrollTarget, target)
})

test('W1, M2: the "More" content is as wide as its slot, the space inside (stylesheet)', () => {
  assert.equal(declarations(CSS, '.cyl-more-content')['box-sizing'], 'border-box')
})

test('M3: the scroll area reaches into the safe area, so a plus button that ends below the bar is whole (stylesheet)', () => {
  assert.equal(declarations(CSS, '.cyl-scroll').height, 'calc(var(--cyl-bar-height, 48px) + var(--cyl-headroom, 32px) + env(safe-area-inset-bottom))')
  assert.equal(declarations(CSS, '.cyl-style-liquidGlass .cyl-scroll').height, 'calc(62px + var(--cyl-headroom, 32px) + max(8px, calc(env(safe-area-inset-bottom) - 13px)))')
})


test('S1, W5: a wider plus button places the row again', () => {
  const size = (width) => ({ CYLPlusButtonSize: { width, height: 56 } })
  const b = scrolling(6, size(56), { selectedIdentifier: 't5' })
  const target = b.data.cylScrollTarget
  b.setData({ configuration: configuration(6, size(200), SCROLL) })
  assert.notEqual(b.data.cylScrollTarget, target)
})

test('S1, W5: an image that arrives, on a tab or on the plus button, places the row again', () => {
  const without = tabs(6, () => ({ CYLTabBarItemImage: '' }))
  const items = (list, plus) => ({ ...configuration(6, plus, SCROLL), CYLTabBarControllerTabBarItemsAttributes: list })
  // [EN] A plus button without a title: its image changes no style of the button, so only the image itself can place the row. [CN] 没有标题的 PlusButton：图片不改变按钮样式，因此只有图片本身能使行重新定位。
  const b = cylMount(cylLoad(), items(without, { CYLTabBarItemImage: '', CYLTabBarItemTitle: '' }), undefined)
  let target = b.data.cylScrollTarget
  b.setData({ configuration: items(tabs(6), { CYLTabBarItemImage: '', CYLTabBarItemTitle: '' }) })
  assert.notEqual(b.data.cylScrollTarget, target, 'the tabs\' images')
  target = b.data.cylScrollTarget
  b.setData({ configuration: items(tabs(6), { CYLTabBarItemTitle: '' }) })
  assert.notEqual(b.data.cylScrollTarget, target, 'the plus button\'s image')
})

test('S1, W5: a changed title, and an animation that arrives on a tab without images, place the row again', () => {
  const items = (second) => ({ CYLTabBarControllerTabBarItemsAttributes: tabs(6, (i) => (i === 1 ? { CYLTabBarItemImage: '', CYLTabBarItemSelectedImage: '', ...second } : {})), ...SCROLL })
  const b = cylMount(cylLoad(), items({}), undefined)
  let target = b.data.cylScrollTarget
  b.setData({ configuration: items({ CYLTabBarItemTitle: 'A much longer title' }) })
  assert.notEqual(b.data.cylScrollTarget, target, 'a title')
  target = b.data.cylScrollTarget
  b.setData({ configuration: items({ CYLTabBarItemTitle: 'A much longer title', CYLTabBarLottieURL: '/tab.json' }) })
  assert.notEqual(b.data.cylScrollTarget, target, 'an animation')
})

test('S2: a resize that keeps the width, or names none, does not place the row', () => {
  const definition = cylLoad()
  let resize
  global.wx.onWindowResize = (listener) => { resize = listener }
  global.wx.offWindowResize = () => {}
  const b = cylMount(definition, configuration(8, null, SCROLL), undefined)
  const target = b.data.cylScrollTarget
  resize({ size: { windowWidth: 390, windowHeight: 500 } })
  resize({})
  assert.equal(b.data.cylScrollTarget, target)
  resize({ size: { windowWidth: 844, windowHeight: 390 } })
  assert.notEqual(b.data.cylScrollTarget, target, 'another width still does')
})

test('S4: the scroll of the bar\'s own placing, late after a slow page, does not swallow the next tap', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout', 'Date'], now: 1000 })
  const b = scrolling(8, null)
  t.mock.timers.tick(2000)
  tap(b, 't5')
  t.mock.timers.tick(250)
  b.cylOnScroll()
  t.mock.timers.tick(60)
  press(b, 't2')
  tap(b, 't2')
  assert.equal(b.cylSelectedKey, 't2')
  t.mock.timers.tick(400)
  b.cylOnScroll()
  b.cylOnScroll()
  assert.equal(b.cylScrolledAt, Date.now(), 'the event after the bar\'s own is the user\'s')
})
