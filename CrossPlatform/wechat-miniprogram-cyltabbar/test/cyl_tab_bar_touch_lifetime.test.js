/**
 * [EN] The life of a touch on the bar: what ends it (a move, a route change, a page or the app hiding, another bar opening a card, a detach), whose
 *      touch a lift is (two fingers), how long a finished long press may swallow a tap (a short while, not for ever), and what a press that goes
 *      with a card or a choice does. Also the holes of the first version, each one a change of the source that left the suite green: the move cancelling the
 *      long press, the in-flight rows compared by content, the 500 ms no-op window after a recovered tap, a swallow that must ignore calls that are no tap,
 *      a plus button without a page that is no stop of the adjacent switch, the unlock timer, the keys of the listener cleanups, the doubletap detail,
 *      the choice guard of the long press card and a null answer that must not lock More. Run: `npm test`.
 * [CN] 触摸在 TabBar 上的生命周期：什么会终止它（移动、路由变化、页面或 App 隐藏、另一个 TabBar 打开卡片、detached）、抬起属于哪根手指（双指）、已完成的长按
 *      能吞掉 tap 多久（短暂，而非永久），以及伴随卡片或选择的按压会怎样。还有第一版的空洞，每一个都是改动源码后套件仍为绿色的情形：移动取消长按、按内容而非数量比较进行中的行、
 *      补回的 tap 之后 500 ms 的空操作窗口、不得吞掉非 tap 调用的吞掉标记、没有页面的 PlusButton 不是相邻切换的一站、解锁计时器、监听清理的 key、doubletap 的详情、
 *      长按卡片的选择守卫，以及不得锁住 More 的空应答。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey, cardTap } = require('./helpers/cyl_bar_harness')

const ITEMS = () => [{ identifier: 'first', title: 'First item' }, { identifier: 'second', title: 'Second item' }]
const OTHER = () => [{ identifier: 'other', title: 'Other one' }, { identifier: 'another', title: 'Another one' }]
const names = (b) => b.events.map((event) => event.name)
const open = (b) => [b.data.cylMoreOpen, b.data.cylPressOpen]
const start = (b, key, extra) => b.cylOnTouchStart({ currentTarget: { dataset: { key } }, ...extra })
const end = (b, key, id) => b.cylOnTouchEnd(key ? { currentTarget: { dataset: { key } }, ...(id === undefined ? {} : { changedTouches: [{ identifier: id }] }) } : undefined)
const withRows = (rows = ITEMS) => ({ ...configuration(4, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: rows() } : {})) })
const pressBar = (rows) => { const definition = cylLoad(); return { definition, b: cylMount(definition, withRows(rows), undefined, { defer: true }) } }
const moreBar = () => { const definition = cylLoad(); return { definition, b: cylMount(definition, configuration(5, {}), undefined, { defer: true }) } }
const plain = (n = 4, plus = null) => { const definition = cylLoad(); return { definition, b: cylMount(definition, configuration(n, plus)) } }
const openMore = (b) => { cardTap(b); b.flushQueries() }

test('a long press on a tab that disappeared during the hold emits nothing (no longpress with a null detail)', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = plain()
  start(b, 't1')
  t.mock.timers.tick(200)
  b.cylSetHiddenIdentifiers(['t1'])
  t.mock.timers.tick(400)
  assert.deepEqual(names(b), [], 'no event, no card')
})

test('the long press detail the card keeps is a copy: a host that edits event.detail cannot change the later longpressitem', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = pressBar()
  start(b, 't1')
  t.mock.timers.tick(500)
  b.flushQueries()
  const emitted = b.events.find((event) => event.name === 'longpress').detail
  emitted.title = 'edited by the host'
  emitted.index = 99
  b.cylOnTouchEnd()
  b.cylOnCardChoose({ detail: { key: b.data.cylPressRows[0].key } })
  b.cylOnCardClosed()
  const item = b.events.find((event) => event.name === 'longpressitem').detail
  assert.deepEqual([item.title, item.index, item.itemIdentifier], ['Tab 1', 1, 'first'])
})

test('after detached a touch does nothing: no recovery, no select, no timer', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { definition, b } = plain()
  start(b, 't1')
  t.mock.timers.tick(400)
  definition.lifetimes.detached.call(b)
  end(b)
  t.mock.timers.tick(200)
  assert.deepEqual(names(b), [], 'a lift after the detach')
  const second = plain()
  start(second.b, 't1')
  t.mock.timers.tick(400)
  end(second.b)
  t.mock.timers.tick(20)
  second.definition.lifetimes.detached.call(second.b)
  start(second.b, 't2')
  t.mock.timers.tick(200)
  assert.deepEqual(names(second.b), [], 'a start after the detach runs no pending recovery')
})

// [EN] The hold state of the recovery is one touch's, the last finger that landed (a second finger replaces the first, see the module comment): the lift of the first finger acts for nothing, the lift of the last one for its own tab. [CN] 补回的按住状态只属于一次触摸，即最后落下的那根手指（第二根手指会取代第一根，见模块注释）：第一根手指的抬起不触发任何动作，最后一根的抬起只对它自己的 Tab 动作。
test('two fingers: only the last finger that landed counts: the lift of the first finger acts for nothing, the lift of the last one for its own tab', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = plain()
  start(b, 't1', { changedTouches: [{ identifier: 1 }] })
  t.mock.timers.tick(100)
  start(b, 't2', { changedTouches: [{ identifier: 2 }] })
  t.mock.timers.tick(350)
  end(b, 't1', 1)
  t.mock.timers.tick(100)
  assert.deepEqual(names(b), [], 'the first finger lifts: nothing acts, whatever the hold time of the second')
  end(b, 't2', 2)
  t.mock.timers.tick(100)
  const selects = b.events.filter((event) => event.name === 'select')
  assert.deepEqual(selects.map((event) => event.detail.identifier), ['t2'], 'the last finger acts for its own tab')
})

test('a long press timer armed before a choice does not fire into it: the chosen tab is selected, no longpress, no second card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = moreBar()
  start(b, 't1')
  t.mock.timers.tick(50)
  openMore(b)
  t.mock.timers.tick(370)
  b.cylOnCardChoose({ detail: { key: b.data.cylMoreRows[0].key } })
  t.mock.timers.tick(100)
  b.cylOnCardClosed()
  assert.deepEqual(names(b), ['select'], 'the choice acts, once, and no longpress comes of the old touch')
  assert.equal(b.events[0].detail.identifier, b.data.cylMoreRows[0].identifier)
})

test('a touch that begins while a card is open still has its upper bound: a long hold is no tap', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = moreBar()
  openMore(b)
  start(b, 't1')
  t.mock.timers.tick(800)
  end(b)
  t.mock.timers.tick(200)
  assert.deepEqual(open(b), [true, false], 'a hold of 800 ms is no tap: the card stays')
  const shorter = moreBar()
  openMore(shorter.b)
  start(shorter.b, 't1')
  t.mock.timers.tick(400)
  end(shorter.b)
  t.mock.timers.tick(100)
  assert.deepEqual(open(shorter.b), [false, false], 'a hold of 400 ms is the recovered tap, which only closes the card')
})

test('a finished long press swallows the tap that follows its lift, for a short while only', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const swallowed = moreBar()
  start(swallowed.b, moreKey(swallowed.b))
  t.mock.timers.tick(600)
  end(swallowed.b)
  swallowed.b.flushQueries()
  assert.deepEqual(open(swallowed.b), [true, false], 'the long press opened the card of the folded tabs')
  t.mock.timers.tick(50)
  tap(swallowed.b, moreKey(swallowed.b))
  swallowed.b.flushQueries()
  assert.deepEqual([open(swallowed.b), swallowed.b.data.cylSheetOpen], [[true, false], false], 'the lift tap right after the hold is swallowed: the card stays, no sheet')
  const late = moreBar()
  start(late.b, moreKey(late.b))
  t.mock.timers.tick(600)
  end(late.b)
  late.b.flushQueries()
  t.mock.timers.tick(10000)
  tap(late.b, moreKey(late.b))
  late.b.flushQueries()
  assert.deepEqual(open(late.b), [false, false], 'a bare tap 10 s later (a reader, an automator) is a tap: it closes the card')
  const tab = plain()
  start(tab.b, 't1')
  t.mock.timers.tick(600)
  end(tab.b)
  t.mock.timers.tick(10000)
  tap(tab.b, 't1')
  assert.deepEqual(names(tab.b), ['longpress', 'select'])
})

function listeners() {
  const registered = {}
  ;['AppRoute', 'AppHide', 'WindowResize'].forEach((name) => {
    registered[name] = []
    global.wx[`on${name}`] = (fn) => registered[name].push(fn)
    global.wx[`off${name}`] = (fn) => { registered[name] = registered[name].filter((candidate) => candidate !== fn) }
  })
  return registered
}

test('a route change, the page hiding or the app hiding ends a touch in progress: no longpress, no card, no recovered select', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const events = {
    'a route change': (_, registered) => registered.AppRoute.forEach((fn) => fn({})),
    'the app hides': (_, registered) => registered.AppHide.forEach((fn) => fn({})),
    'the page hides': (definition, registered, b) => definition.pageLifetimes.hide.call(b),
  }
  Object.entries(events).forEach(([name, happen]) => {
    const definition = cylLoad()
    const registered = listeners()
    const b = cylMount(definition, withRows(), undefined, { defer: true })
    start(b, 't1')
    t.mock.timers.tick(100)
    happen(definition, registered, b)
    t.mock.timers.tick(600)
    b.flushQueries()
    assert.deepEqual([name, names(b), open(b)], [name, [], [false, false]], 'the long press timer')
    const second = cylMount(definition, configuration(4, {}))
    start(second, 't1')
    t.mock.timers.tick(400)
    end(second)
    happen(definition, registered, second)
    t.mock.timers.tick(200)
    assert.deepEqual([name, names(second)], [name, []], 'the recovery waiting for its tap')
  })
})

test('a card that opens on another bar ends the touch of this one', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const first = cylMount(definition, withRows(), undefined, { defer: true })
  const second = cylMount(definition, configuration(5, {}), undefined, { defer: true })
  start(first, 't1')
  t.mock.timers.tick(100)
  openMore(second)
  t.mock.timers.tick(600)
  first.flushQueries()
  assert.deepEqual([names(first), open(first)], [[], [false, false]])
})

test('while More holds its look for the fade, choosing a tab leaves one selected slot: the chosen tab', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = moreBar()
  openMore(b)
  b.cylCloseMore()
  tap(b, 't1')
  const selected = b.data.cylSlots.filter((slot) => slot.looksSelected).map((slot) => slot.key)
  assert.deepEqual(selected, ['t1'])
  b.cylOnCardClosed()
  assert.deepEqual(b.data.cylSlots.filter((slot) => slot.looksSelected).map((slot) => slot.key), ['t1'], 'and it stays so when the card is gone')
})

// [EN] The holes of the first version: each of these passed against a changed source before. [CN] 第一版的空洞：以下每一项以前在源码被改动后仍能通过。
test('a move cancels the long press: no longpress, no card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = pressBar()
  start(b, 't1')
  t.mock.timers.tick(200)
  b.cylOnTouchMove()
  t.mock.timers.tick(400)
  b.flushQueries()
  assert.deepEqual([names(b), open(b)], [[], [false, false]])
})

test('press rows that change to other rows of the same number while the control is measured open nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = pressBar()
  start(b, 't1')
  t.mock.timers.tick(500)
  b.setData({ configuration: withRows(OTHER) })
  b.flushQueries()
  assert.deepEqual(open(b), [false, false])
})

test('the swallow after a long press is for a tap only: the adjacent switch still moves on', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = plain()
  start(b, 't0')
  t.mock.timers.tick(600)
  assert.equal(b.cylSwitchToAdjacentTab(1), true)
  assert.equal(b.cylSelectedKey, 't1')
})

test('the adjacent switch passes over a plus button without a page: it is no stop', () => {
  const definition = cylLoad()
  const b = cylMount(definition, configuration(4, { CYLTabBarItemPageIdentifier: '' }))
  b.cylSelect('t1')
  assert.equal(b.cylSwitchToAdjacentTab(1), true)
  assert.equal(b.cylSelectedKey, 't2')
  assert.equal(names(b).includes('plustap'), false)
})

test('a null answer for the More slot unlocks at once: the next tap opens the card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = moreBar()
  const rect = b.cylTestRects.more
  b.cylTestRects.more = null
  cardTap(b)
  b.flushQueries()
  b.cylTestRects.more = rect
  cardTap(b)
  b.flushQueries()
  assert.deepEqual(open(b), [true, false])
})

test('the long press card is not asked for while a choice is settling', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = pressBar()
  b.cylCardChoice = () => {}
  b.cylOpenPressCard('t1', { index: 1, identifier: 't1' })
  b.flushQueries()
  assert.deepEqual(open(b), [false, false])
  assert.equal(b.cylQueryQueue.length, 0, 'not even measured')
})

test('every listener the bar registers is removed again when it detaches, each with the function it registered', () => {
  const definition = cylLoad()
  const registered = listeners()
  global.wx.onThemeChange = (fn) => { registered.Theme = [fn] }
  global.wx.offThemeChange = (fn) => { registered.Theme = registered.Theme.filter((candidate) => candidate !== fn) }
  const b = cylMount(definition, configuration(4, {}))
  const before = Object.fromEntries(Object.entries(registered).map(([name, list]) => [name, list.length]))
  assert.deepEqual(before, { AppRoute: 1, AppHide: 1, WindowResize: 1, Theme: 1 })
  definition.lifetimes.detached.call(b)
  assert.deepEqual(Object.fromEntries(Object.entries(registered).map(([name, list]) => [name, list.length])), { AppRoute: 0, AppHide: 0, WindowResize: 0, Theme: 0 })
})

test('the doubletap of the plus button carries the plus button\'s detail, not the selected tab\'s', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const b = cylMount(definition, configuration(4, { CYLTabBarItemPageIdentifier: '' }), undefined, { stubs: false })
  b.cylPlayTapAnimation = () => {}
  b.cylPlayTabButtonTapFeedback = () => {}
  tap(b, 'plus')
  tap(b, 'plus')
  t.mock.timers.tick(1)
  const double = b.events.find((event) => event.name === 'doubletap')
  assert.ok(double, 'a doubletap')
  assert.deepEqual([double.detail.identifier, double.detail.isPlusButton], ['plus', true])
})

test('the swallow ends within a second: a tap 600 ms after the lift of a long press opens More', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = moreBar()
  start(b, moreKey(b))
  t.mock.timers.tick(600)
  end(b)
  t.mock.timers.tick(600)
  cardTap(b)
  b.flushQueries()
  assert.deepEqual(open(b), [true, false], 'no longer swallowed')
})

test('a touch that starts after the detach starts no timer at all', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { definition, b } = plain()
  definition.lifetimes.detached.call(b)
  const timers = t.mock.method(global, 'setTimeout')
  start(b, 't1')
  end(b, 't1')
  assert.equal(timers.mock.calls.length, 0)
})

// [EN] A touch that starts while the swallow timer of the earlier lift is armed takes the timer over: with a long press duration of 0.2 s a second press
//      begins 100 ms after the first lift, and the first timer (500 ms) would fire in the middle of the second press and unmark its lift tap.
// [CN] 在前一次抬起的吞掉计时器仍在运行时开始的触摸会接管该计时器：长按时长为 0.2 s 时，第二次按压在第一次抬起 100 ms 后开始，第一个计时器（500 ms）
//      会在第二次按压中途触发并取消其抬起 tap 的标记。
test('a second long press that starts while the first swallow timer runs keeps its own lift tap swallowed', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), { ...configuration(4, {}), CYLTabBarControllerTabBarItemLongPressDuration: 0.2 })
  start(b, 't1')
  t.mock.timers.tick(200)
  end(b, 't1')
  t.mock.timers.tick(100)
  start(b, 't2')
  t.mock.timers.tick(200)
  assert.deepEqual(names(b), ['longpress', 'longpress'], 'two long presses')
  t.mock.timers.tick(250)
  assert.equal(b.cylLongPressed, true, 'the first timer (500 ms after the first lift) did not unmark the second press')
  end(b, 't2')
  tap(b, 't2')
  assert.deepEqual(names(b), ['longpress', 'longpress'], 'the lift tap of the second press selects nothing')
  t.mock.timers.tick(520)
  assert.equal(b.cylLongPressed, false, 'the second timer ends the flag 500 ms after the second lift')
  tap(b, 't2')
  assert.deepEqual(names(b), ['longpress', 'longpress', 'select'], 'a later tap is a tap')
})
