/**
 * [EN] Three guards of the bar around a touch and a card: the detail a host receives is its own copy, `pageParameters` included (editing it changes neither the
 *      model nor a later event); a route change during a long press does not let the tap that follows its lift select (the flag that swallows it lives on until its own
 *      timer, and a detach clears it); a window narrower than the card's insets opens nothing (no veil, no haptic, no card of 0 px). Run: `npm test`.
 * [CN] TabBar 在触摸与卡片周围的三道守卫：宿主收到的详情是它自己的副本，包括 `pageParameters`（修改它既不改变模型也不改变之后的事件）；长按期间发生路由变化时，其抬起之后的 tap 不会选中
 *      （吞掉它的标记一直保留到自己的计时结束，detached 时清除）；窗口窄于卡片的边距时什么也不打开（没有遮罩、没有触感、没有 0 px 的卡片）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey } = require('./helpers/cyl_bar_harness')
const { cardLayout } = require('../src/cyl-tab-card/cyl_tab_card')

const ITEMS = () => [{ identifier: 'first', title: 'First item' }]
const at = (key) => ({ currentTarget: { dataset: { key } } })
const names = (b) => b.events.map((event) => event.name)
const withParameters = () => ({
  ...configuration(4, {}),
  CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS(), CYLTabBarItemPageParameters: { id: 1, nested: { deep: 1 } } } : {})),
})

test('the detail of every event is a copy: a host that edits pageParameters changes neither the model nor the later longpressitem', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), withParameters(), undefined, { defer: true })
  // [EN] The host edits the detail inside its handler, before the card has been measured. [CN] 宿主在自己的处理函数里修改 detail，此时卡片尚未测量。
  const original = b.triggerEvent
  b.triggerEvent = (name, detail) => {
    original.call(b, name, detail)
    if (name === 'longpress') {
      detail.pageParameters.id = 99
      detail.pageParameters.nested.deep = 99
    }
  }
  b.cylOnTouchStart(at('t1'))
  t.mock.timers.tick(500)
  b.flushQueries()
  b.cylOnTouchEnd()
  b.cylOnCardChoose({ detail: { key: b.data.cylPressRows[0].key } })
  b.cylOnCardClosed()
  const item = b.events.find((event) => event.name === 'longpressitem').detail
  assert.deepEqual(item.pageParameters, { id: 1, nested: { deep: 1 } }, 'the longpressitem')
  tap(b, 't1')
  const selected = b.events.find((event) => event.name === 'select' || event.name === 'reselect').detail
  assert.deepEqual(selected.pageParameters, { id: 1, nested: { deep: 1 } }, 'a select or reselect that follows')
  selected.pageParameters.id = 7
  assert.equal(b.cylModel.items.find((candidate) => candidate.key === 't1').pageParameters.id, 1, 'the model')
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

test('a route change during a long press does not let the tap that follows its lift select', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const registered = listeners()
  const b = cylMount(definition, configuration(4, {}))
  b.cylOnTouchStart(at('t1'))
  t.mock.timers.tick(600)
  registered.AppRoute.forEach((fn) => fn({}))
  b.cylOnTouchEnd(at('t1'))
  t.mock.timers.tick(50)
  tap(b, 't1')
  assert.deepEqual(names(b), ['longpress'], 'the lift tap of the long press is swallowed')
  t.mock.timers.tick(10000)
  tap(b, 't1')
  assert.deepEqual(names(b), ['longpress', 'select'], 'a bare tap later is a tap')
})

test('a detach clears the flag and the timer that swallow a lift tap', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const b = cylMount(definition, configuration(4, {}))
  b.cylOnTouchStart(at('t1'))
  t.mock.timers.tick(600)
  b.cylOnTouchEnd(at('t1'))
  assert.ok(b.cylSwallowTimer, 'the swallow timer is armed after the lift')
  definition.lifetimes.detached.call(b)
  assert.equal(b.cylLongPressed, false)
  const before = names(b).length
  tap(b, 't1')
  assert.deepEqual(names(b).length, before, 'a tap after the detach does nothing')
})

test('a window narrower than the card\'s insets has no room: the layout says so', () => {
  const card = cardLayout({ windowWidth: 30, windowHeight: 600, safeTop: 20, controlRect: { x: 0, y: 520, width: 10, height: 48 }, rows: 2 })
  assert.equal(card.width, 0)
  assert.equal(card.hasRoom, false, 'a card of 0 px is no card')
  const wide = cardLayout({ windowWidth: 390, windowHeight: 600, safeTop: 20, controlRect: { x: 0, y: 520, width: 10, height: 48 }, rows: 2 })
  assert.equal(wide.hasRoom, true)
})

test('in a window narrower than the insets neither More nor a long press card opens: no veil, no haptic', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const narrow = { windowWidth: 30, windowHeight: 844, safeArea: { left: 0, right: 30, top: 47, bottom: 810 } }
  const more = cylMount(cylLoad(), { ...configuration(5, {}), CYLTabBarControllerTabButtonTapHapticStyle: 'light' }, undefined, { defer: true })
  global.wx.getWindowInfo = () => narrow
  let vibrations = 0
  global.wx.vibrateShort = () => { vibrations += 1 }
  tap(more, moreKey(more))
  more.flushQueries()
  assert.deepEqual([more.data.cylMoreOpen, more.data.cylCatching, vibrations], [false, false, 0], 'More')
  const press = cylMount(cylLoad(), { ...withParameters(), CYLTabBarControllerTabButtonTapHapticStyle: 'light' }, undefined, { defer: true })
  global.wx.getWindowInfo = () => narrow
  press.cylOnTouchStart(at('t1'))
  t.mock.timers.tick(500)
  press.flushQueries()
  assert.deepEqual([press.data.cylPressOpen, press.data.cylCatching, vibrations], [false, false, 0], 'the long press card')
})
