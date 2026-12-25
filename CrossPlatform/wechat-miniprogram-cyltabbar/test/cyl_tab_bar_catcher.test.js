/**
 * [EN] The catcher over the bar (docs/Tab-Card.md, "Veil": "the overlay catches every touch, the bar's included"; Mini Program: "a transparent
 *      catcher above the bar that closes the card"). While a card is open, and while it fades out, a transparent view lies over the bar and the part of
 *      the plus button above it: a tap on it closes the card; a touch start, a move, an end, a cancel and a long press on it stop there (they never
 *      reach a slot, and a native `longpress` never bubbles to the page). Taps on a tab, the current tab, the plus button and More therefore close the
 *      card and go no further: no select, reselect, plustap, longpress, longpressitem or second card. A hold of 340 ms or more closes it too (the
 *      recovery of its swallowed tap); a swipe closes nothing and goes no further either.
 *      Run: `npm test`.
 * [CN] TabBar 之上的捕获层（docs/Tab-Card.md「Veil」：“遮罩捕获每一次触摸，包括 TabBar 上的”；小程序：“TabBar 之上的透明捕获层，用于关闭卡片”）。
 *      卡片打开期间及其淡出期间，一个透明视图覆盖 TabBar 与 PlusButton 位于其上方的部分：点击它关闭卡片；其上的 touchstart、touchmove、touchend、
 *      touchcancel 与长按到此为止（不会到达任何槽位，原生 `longpress` 也不会冒泡到页面）。因此点击 Tab、当前 Tab、PlusButton 与 More
 *      都只会关闭卡片，不会有后续：没有 select、reselect、plustap、longpress、longpressitem，也没有第二张卡片。按住 340 ms 或更久也会关闭它（被吞掉的 tap 的补回）；
 *      滑动不关闭任何东西，同样不会有后续。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey, DIR, cardTap } = require('./helpers/cyl_bar_harness')
const wxml = require('./helpers/wxml')
const { declarations } = require('./helpers/wxss')

const ITEMS = () => [{ identifier: 'first', title: 'First item' }]
const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const names = (b) => b.events.map((event) => event.name)
const open = (b) => [b.data.cylMoreOpen, b.data.cylPressOpen]
const moreBar = () => cylMount(cylLoad(), configuration(5, {}), undefined, { defer: true })
const pressBar = () => cylMount(cylLoad(), { ...configuration(4, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }, undefined, { defer: true })
const openMore = (b) => { cardTap(b); b.flushQueries() }
const openPress = (t, b) => { press(b, 't1'); t.mock.timers.tick(500); b.cylOnTouchEnd(); tap(b, 't1'); b.flushQueries() }
const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
const catcher = wxml.find(tree, (node) => (node.attrs.class || '').split(/\s+/).includes('cyl-bar-catcher'))

test('the template has a catcher: shown while a card is up, a later sibling of the bar, every touch caught', () => {
  assert.ok(catcher, 'an element with the class cyl-bar-catcher')
  assert.equal(catcher.attrs['wx:if'], '{{cylCatching}}')
  assert.equal(catcher.attrs.style, '{{cylCatcherStyle}}')
  const events = ['tap', 'touchstart', 'touchmove', 'touchend', 'touchcancel', 'longpress']
  events.forEach((event) => assert.ok(catcher.attrs[`catch${event}`], `catch${event} is bound: the event stops at the catcher`))
  events.forEach((event) => assert.equal(catcher.attrs[`bind${event}`], undefined, `bind${event} would let the event bubble on`))
  assert.equal(catcher.attrs.catchtap, 'cylOnCatcherTap')
  assert.equal(catcher.attrs['aria-hidden'], 'true')
  const top = tree.children.filter((node) => node.tag !== '#text')
  const bar = top.findIndex((node) => (node.attrs.class || '').split(/\s+/).includes('cyl-tab-bar'))
  assert.ok(top.indexOf(catcher) > bar, 'after the bar in the document order')
})

test('the stylesheet: fixed to the bottom, full width, over the bar (z-index 100) and under nothing of the card, transparent', () => {
  const rule = declarations(path.join(DIR, 'index.wxss'), '.cyl-bar-catcher')
  assert.equal(rule.position, 'fixed')
  assert.deepEqual([rule.left, rule.right, rule.bottom], ['0', '0', '0'])
  assert.ok(Number(rule['z-index']) > 100, 'above the bar')
  assert.ok(Number(rule['z-index']) <= 102)
  assert.equal(rule['background-color'], 'transparent')
  assert.equal(rule['box-sizing'], 'border-box')
})

test('the catcher is there while the More card is open and while it fades, and gone when the card reports closed', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  assert.equal(b.data.cylCatching, false)
  openMore(b)
  assert.deepEqual([open(b), b.data.cylCatching], [[true, false], true])
  b.cylOnCatcherTap()
  assert.deepEqual([open(b), b.data.cylCatching], [[false, false], true], 'the card fades: the catcher stays')
  b.cylOnCardClosed()
  assert.equal(b.data.cylCatching, false)
})

test('the catcher is there for the long press card too, and for the fade of a chosen row', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = pressBar()
  openPress(t, b)
  assert.deepEqual([open(b), b.data.cylCatching], [[false, true], true])
  b.cylOnCardChoose({ detail: { key: b.data.cylPressRows[0].key } })
  assert.equal(b.data.cylCatching, true, 'the choice fades the card')
  b.cylOnCardClosed()
  assert.equal(b.data.cylCatching, false)
})

test('a card that never mounts (no room) does not leave the catcher up', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  openMore(b)
  b.cylCloseMore()
  assert.equal(b.data.cylCatching, true)
  t.mock.timers.tick(400)
  assert.equal(b.data.cylCatching, false, 'a backstop clears it when no closed event comes')
})

test('a tap on the catcher closes the card and emits nothing, also on a second tap during the fade', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const kind of ['more', 'press']) {
    const b = kind === 'more' ? moreBar() : pressBar()
    if (kind === 'more') openMore(b); else openPress(t, b)
    const before = names(b).length
    b.cylOnCatcherTap()
    b.cylOnCatcherTap()
    assert.deepEqual([kind, open(b), names(b).slice(before)], [kind, [false, false], []])
  }
})

test('the catcher\'s height covers the bar and the raised part of the plus button, flat and Liquid Glass', () => {
  const flat = cylMount(cylLoad(), configuration(4, {}), undefined, { defer: true })
  const plus = flat.data.cylSlots.find((slot) => slot.isPlusButton)
  const raise = -Number(/top:\s*(-?[\d.]+)px/.exec(plus.buttonStyle)[1])
  assert.ok(raise > 0, 'the default plus button is raised')
  assert.match(flat.data.cylCatcherStyle, new RegExp(`height: calc\\(48px \\+ env\\(safe-area-inset-bottom\\) \\+ ${raise}px\\)`))
  const glass = cylMount(cylLoad(), configuration(4, {}), { itemStyle: 'liquidGlass' }, { defer: true })
  assert.match(glass.data.cylCatcherStyle, /height: calc\(62px \+ max\(8px, env\(safe-area-inset-bottom\)\)/)
})

test('the backstop keeps the catcher for the fade (150 ms) and a little more, then takes it down at 250 ms', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const kind of ['more', 'press']) {
    const b = kind === 'more' ? moreBar() : pressBar()
    if (kind === 'more') openMore(b); else openPress(t, b)
    b.cylOnCatcherTap()
    t.mock.timers.tick(149)
    assert.equal(b.data.cylCatching, true, `${kind}: still up at 149 ms, inside the fade, where a tap must not reach the bar`)
    t.mock.timers.tick(100)
    assert.equal(b.data.cylCatching, true, `${kind}: still up at 249 ms`)
    t.mock.timers.tick(1)
    assert.equal(b.data.cylCatching, false, `${kind}: gone at 250 ms when no closed event came`)
  }
})

test('the catcher reaches the top of the plus button\'s enlarged touchable area', () => {
  const style = (scale) => cylMount(cylLoad(), configuration(4, { CYLPlusButtonTouchableAreaScale: scale })).data
  for (const scale of [1, 2, 3]) {
    const data = style(scale)
    const button = data.cylSlots.find((slot) => slot.isPlusButton).buttonStyle
    const top = Number(/top: (-?[\d.]+)px/.exec(button)[1])
    const height = Number(/height: ([\d.]+)px/.exec(button)[1])
    const raise = (height * (scale - 1)) / 2 - top
    assert.ok(data.cylCatcherStyle.includes(` + ${raise}px);`), `scale ${scale}: ${data.cylCatcherStyle}`)
  }
})
