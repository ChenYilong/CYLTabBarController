/**
 * [EN] The window and the text size are read when the control has been measured, inside the answer of the query. If a base library function throws
 *      there, the bar must not stay locked (`cylMeasuring` reset) and the card simply does not open this time; the next tap works. The text size
 *      falls back to `wx.getSystemInfoSync()` like the window and the theme do. Run: `npm test`.
 * [CN] 窗口与文字大小在控件测量完成后、在查询的应答里读取。若基础库函数在此抛出，TabBar 不得保持锁定（`cylMeasuring` 复位），这一次卡片不打开；下一次点击仍然有效。
 *      文字大小与窗口、主题一样，回退到 `wx.getSystemInfoSync()`。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey } = require('./helpers/cyl_bar_harness')

const ITEMS = () => [{ identifier: 'first', title: 'First item' }]
const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const open = (b) => [b.data.cylMoreOpen, b.data.cylPressOpen]
const moreBar = () => cylMount(cylLoad(), configuration(5, {}), undefined, { defer: true })
const pressBar = () => cylMount(cylLoad(), { ...configuration(4, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }, undefined, { defer: true })
const askPress = (t, b) => { press(b, 't1'); t.mock.timers.tick(500); b.cylOnTouchEnd(); tap(b, 't1'); b.flushQueries() }
const good = () => ({ windowWidth: 390, windowHeight: 844, safeArea: { left: 0, right: 390, top: 47, bottom: 810 } })

test('More: a window reader that throws leaves the bar unlocked and the card closed; the next tap opens it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  global.wx.getWindowInfo = () => { throw new Error('no window') }
  tap(b, moreKey(b))
  b.flushQueries()
  assert.deepEqual(open(b), [false, false], 'no card without a window')
  assert.equal(b.cylMeasuring, false, 'not locked')
  global.wx.getWindowInfo = good
  tap(b, moreKey(b))
  b.flushQueries()
  assert.deepEqual(open(b), [true, false], 'the next tap opens it at once, not after the 1 s unlock')
})

test('the long press card: a window reader that throws leaves the bar unlocked; the next long press opens the card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = pressBar()
  global.wx.getWindowInfo = () => { throw new Error('no window') }
  askPress(t, b)
  assert.deepEqual(open(b), [false, false])
  assert.equal(b.cylMeasuring, false)
  global.wx.getWindowInfo = good
  b.cylOnTouchEnd()
  askPress(t, b)
  assert.deepEqual(open(b), [false, true])
})

test('a text size that cannot be read is the standard: the card still opens', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  global.wx.getAppBaseInfo = () => { throw new Error('no app info') }
  global.wx.getSystemInfoSync = () => { throw new Error('no system info') }
  tap(b, moreKey(b))
  b.flushQueries()
  assert.deepEqual(open(b), [true, false])
  assert.equal(b.data.cylCardMetrics.fontScale, 1)
})

test('without wx.getAppBaseInfo the text size comes from wx.getSystemInfoSync, as the window and the theme do', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  global.wx.getAppBaseInfo = undefined
  global.wx.getSystemInfoSync = () => ({ theme: 'light', fontSizeSetting: 20 })
  tap(b, moreKey(b))
  b.flushQueries()
  assert.equal(b.data.cylCardMetrics.fontScale, 1.25)
})

test('the window is the app\'s window: its width, not the screen width', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  global.wx.getWindowInfo = () => ({ ...good(), windowWidth: 390, screenWidth: 1024, screenHeight: 1366, windowHeight: 844 })
  tap(b, moreKey(b))
  b.flushQueries()
  assert.deepEqual([b.data.cylCardMetrics.windowWidth, b.data.cylCardMetrics.windowHeight], [390, 844])
})
