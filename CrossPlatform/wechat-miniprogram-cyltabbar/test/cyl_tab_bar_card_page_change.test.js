/**
 * [EN] A card does not outlive its page. Measured in WeChat DevTools 2.02 (base library 3.18.1) with a real `custom-tab-bar`: `pageLifetimes.hide` did not
 *      reach the bar when the user switched tab, so the bar of the page left behind kept its card open and showed it again on return. The bar
 *      therefore also closes the card when its page shows, when another bar opens a card, and when the app goes to the background. Run: `npm test`.
 * [CN] 卡片不会比其页面存活更久。在微信开发者工具 2.02（基础库 3.18.1）中以真实的 `custom-tab-bar` 测得：用户切换 Tab 时 `pageLifetimes.hide` 没有传到 TabBar，
 *      因此被留下的页面的 TabBar 保持卡片打开，返回时再次显示。所以 TabBar 还会在其页面显示时、另一个 TabBar 打开卡片时、App 进入后台时关闭卡片。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey } = require('./helpers/cyl_bar_harness')

const ITEMS = [{ identifier: 'first', title: 'First item' }]
const withRows = () => ({ ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 1 ? { longPressItems: ITEMS } : {})) })
const openPress = (t, b) => { b.cylOnTouchStart({ currentTarget: { dataset: { key: 't1' } } }); t.mock.timers.tick(500); b.cylOnTouchEnd() }

test('a card left open when the page went away is closed when the page shows again', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const more = cylMount(definition, configuration(5, {}))
  tap(more, moreKey(more))
  assert.equal(more.data.cylMoreOpen, true)
  definition.pageLifetimes.show.call(more)
  assert.equal(more.data.cylMoreOpen, false, 'More')
  const press = cylMount(definition, withRows())
  openPress(t, press)
  assert.equal(press.data.cylPressOpen, true)
  definition.pageLifetimes.show.call(press)
  assert.equal(press.data.cylPressOpen, false, 'long press card')
})

test('opening a card on one bar closes the card of every other bar', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const left = cylMount(definition, withRows())
  const right = cylMount(definition, withRows())
  tap(left, moreKey(left))
  tap(right, moreKey(right))
  assert.deepEqual([left.data.cylMoreOpen, right.data.cylMoreOpen], [false, true], 'More on the second bar')
  openPress(t, left)
  assert.deepEqual([left.data.cylPressOpen, right.data.cylMoreOpen], [true, false], 'a long press card on the first bar')
  openPress(t, right)
  assert.deepEqual([left.data.cylPressOpen, right.data.cylPressOpen], [false, true], 'and on the second')
})

test('the app going to the background closes the card; the listener goes with the bar', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const listeners = []
  const removed = []
  global.wx.onAppHide = (listener) => listeners.push(listener)
  global.wx.offAppHide = (listener) => removed.push(listener)
  const b = cylMount(definition, withRows())
  assert.equal(listeners.length, 1, 'one listener per bar')
  tap(b, moreKey(b))
  listeners[0]()
  assert.equal(b.data.cylMoreOpen, false)
  openPress(t, b)
  listeners[0]()
  assert.equal(b.data.cylPressOpen, false)
  definition.lifetimes.detached.call(b)
  assert.deepEqual(removed, [listeners[0]], 'detached removes it')
})

test('a route change closes the card: in a real custom-tab-bar neither hide nor show reached the bar (WeChat DevTools 2.02, base library 3.18.1)', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const listeners = []
  const removed = []
  global.wx.onAppRoute = (listener) => listeners.push(listener)
  global.wx.offAppRoute = (listener) => removed.push(listener)
  const b = cylMount(definition, withRows())
  assert.equal(listeners.length, 1, 'one listener per bar')
  tap(b, moreKey(b))
  listeners[0]({ path: 'pages/b/index', openType: 'switchTab' })
  assert.equal(b.data.cylMoreOpen, false, 'More')
  openPress(t, b)
  listeners[0]({ path: 'pages/c/index', openType: 'navigateTo' })
  assert.equal(b.data.cylPressOpen, false, 'long press card')
  definition.lifetimes.detached.call(b)
  assert.deepEqual(removed, [listeners[0]], 'detached removes it')
})
