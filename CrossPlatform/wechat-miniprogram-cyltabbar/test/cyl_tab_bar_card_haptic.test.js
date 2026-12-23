/**
 * [EN] The haptic on open (docs/Tab-Card.md, "Haptic on open: only when the app turned the library's tab haptics on"): one gate for More and the
 *      long press card. The phone vibrates once, with the style the app configured, only when a card really shows: no style (the app turned the
 *      haptics off), no room above the control, no rows, a hidden bar and a missing `wx.vibrateShort` give no vibration. A card that does not show
 *      changes no state at all. Run: `npm test`.
 * [CN] 打开时的触感（docs/Tab-Card.md「Haptic on open: only when the app turned the library's tab haptics on」）：More 与长按卡片共用一道关卡。仅当卡片真正显示时，
 *      手机才以 App 配置的样式振动一次：没有样式（App 关闭了触感）、控件上方没有空间、没有行、TabBar 已隐藏、没有 `wx.vibrateShort` 时都不振动。
 *      不显示的卡片完全不改变状态。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey, cardTap } = require('./helpers/cyl_bar_harness')

const ITEMS = () => [{ identifier: 'first', title: 'First item' }]
const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
// [EN] A bar with 5 tabs and a plus: t3 and t4 fold into More; t1 and the plus button have long press rows. [CN] 5 个 Tab 加 PlusButton：t3、t4 折叠进 More；t1 与 PlusButton 带长按行。
function mount(extra, mutate) {
  const definition = cylLoad()
  const config = configuration(5, { longPressItems: ITEMS() }, extra)
  config.CYLTabBarControllerTabBarItemsAttributes = tabs(5, (i) => (i === 1 ? { longPressItems: ITEMS() } : {}))
  const b = cylMount(definition, config, undefined, { stubs: false })
  if (mutate) mutate(b)
  return b
}
const longPress = (t, b, key) => { press(b, key); t.mock.timers.tick(500); b.cylOnTouchEnd() }
const openMore = (b) => cardTap(b)

test('More vibrates once on open with the configured style, the long press card too', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const buzzes = []
  const b = mount({ CYLTabBarControllerTabButtonTapHapticStyle: 'heavy' })
  global.wx.vibrateShort = (options) => buzzes.push(options.type)
  openMore(b)
  assert.deepEqual(buzzes, ['heavy'], 'More: the style the app set, not a constant')
  b.cylCloseMore()
  assert.deepEqual(buzzes, ['heavy'], 'closing is silent')
  longPress(t, b, 't1')
  assert.deepEqual(buzzes, ['heavy', 'heavy'], 'the long press card: once')
  b.cylCloseMore()
  longPress(t, b, 'plus')
  assert.equal(buzzes.length, 3, 'the plus button\'s card too')
  delete global.wx.vibrateShort
})

test('no tab haptics set by the app: no vibration for either card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const buzzes = []
  const b = mount({})
  global.wx.vibrateShort = (options) => buzzes.push(options.type)
  openMore(b)
  assert.equal(b.data.cylMoreOpen, true)
  b.cylCloseMore()
  longPress(t, b, 't1')
  assert.equal(b.data.cylPressOpen, true)
  assert.deepEqual(buzzes, [])
  delete global.wx.vibrateShort
})

test('no room above the control: no card, no state, no vibration', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const buzzes = []
  const b = mount({ CYLTabBarControllerTabButtonTapHapticStyle: 'medium' }, (bar) => {
    // [EN] A bar at the top of the window: the card would need room above it. [CN] TabBar 位于窗口顶部：卡片需要它上方的空间。
    bar.cylTestRects.more = { left: 312, top: 5, right: 390, bottom: 53, width: 78, height: 48 }
    bar.cylTestRects.plus = { left: 155, top: 5, right: 235, bottom: 65, width: 80, height: 60 }
  })
  global.wx.vibrateShort = (options) => buzzes.push(options.type)
  openMore(b)
  assert.deepEqual([b.data.cylMoreOpen, b.data.cylCardAnchor], [false, null], 'More opens nothing and keeps no anchor')
  longPress(t, b, 'plus')
  assert.deepEqual([b.data.cylPressOpen, b.data.cylCardAnchor], [false, null])
  assert.deepEqual(buzzes, [])
  delete global.wx.vibrateShort
})

test('a hidden bar, no vibrate API and a bar that gave no frame are all quiet and open nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const buzzes = []
  const style = { CYLTabBarControllerTabButtonTapHapticStyle: 'light' }
  const hidden = mount(style)
  global.wx.vibrateShort = (options) => buzzes.push(options.type)
  hidden.cylSetTabBarHidden(true)
  openMore(hidden)
  longPress(t, hidden, 't1')
  assert.deepEqual([hidden.data.cylMoreOpen, hidden.data.cylPressOpen, buzzes], [false, false, []], 'hidden')
  delete global.wx.vibrateShort
  const noApi = mount(style)
  assert.doesNotThrow(() => openMore(noApi))
  assert.equal(noApi.data.cylMoreOpen, true, 'without wx.vibrateShort the card still opens')
  noApi.cylCloseMore()
  assert.doesNotThrow(() => longPress(t, noApi, 't1'))
  assert.equal(noApi.data.cylPressOpen, true)
  const unanswered = mount(style, (bar) => { bar.cylTestRects.more = null })
  global.wx.vibrateShort = (options) => buzzes.push(options.type)
  openMore(unanswered)
  assert.deepEqual([unanswered.data.cylMoreOpen, buzzes], [false, []], 'no frame, no card, no vibration')
  delete global.wx.vibrateShort
})
