/**
 * [EN] The window the card is placed in (docs/Tab-Card.md, "Room": at most the bottom edge - safe top - 8). The control's frame comes from a
 *      selector query, in the page's viewport; `safeArea` of `wx.getWindowInfo()` is in screen coordinates. With a native navigation bar the
 *      viewport starts below the status and navigation bars (`screenTop`), so the safe top in the viewport is `max(0, safeArea.top - screenTop)`.
 *      The left and right insets are taken from their own side. Run: `npm test`.
 * [CN] 卡片所在的窗口（docs/Tab-Card.md「Room」：至多为下边缘 - 安全区顶部 - 8）。控件的 frame 来自选择器查询，位于页面视口坐标；`wx.getWindowInfo()` 的 `safeArea`
 *      则是屏幕坐标。使用原生导航栏时，视口从状态栏与导航栏之下开始（`screenTop`），因此视口中的安全区顶部是 `max(0, safeArea.top - screenTop)`。
 *      左右安全区各取自己那一侧。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tap, moreKey, cardTap } = require('./helpers/cyl_bar_harness')

const window = (extra) => ({ windowWidth: 390, windowHeight: 753, screenWidth: 390, screenHeight: 844, safeArea: { left: 0, right: 390, top: 47, bottom: 810 }, ...extra })
function open(info, rect) {
  const b = cylMount(cylLoad(), configuration(5, {}))
  global.wx.getWindowInfo = () => info
  if (rect) b.cylTestRects.more = rect
  cardTap(b)
  return b
}
const above = (top) => ({ left: 312, top, right: 390, bottom: top + 48, width: 78, height: 48 })

test('the safe top is taken in the viewport: the window offset (screenTop) is taken off the screen coordinate', () => {
  assert.equal(open(window({ screenTop: 91 })).data.cylCardMetrics.safeTop, 0, 'a navigation bar of 44 under a status bar of 47: nothing of the safe area is left in the viewport')
  assert.equal(open(window({ screenTop: 20 })).data.cylCardMetrics.safeTop, 27, 'part of it')
  assert.equal(open(window({ screenTop: 0, windowHeight: 844 })).data.cylCardMetrics.safeTop, 47, 'a page that draws under the status bar keeps the whole inset')
})

test('without screenTop the screen coordinate is used as it is (the cautious side)', () => {
  assert.equal(open(window({})).data.cylCardMetrics.safeTop, 47)
  assert.equal(open(window({ screenTop: 'x' })).data.cylCardMetrics.safeTop, 47)
  assert.equal(open(window({ screenTop: '91' })).data.cylCardMetrics.safeTop, 47, 'a string is no offset')
  assert.equal(open(window({ screenTop: -5 })).data.cylCardMetrics.safeTop, 47, 'a negative offset adds nothing')
})

test('the room above a control under a navigation bar counts from the viewport top: a card opens where the screen coordinate would leave no room', () => {
  // [EN] The control's top is 60 in the viewport: the card's bottom edge is 50, and the safe top 0, so 42 are free; counted from 47 there is none. [CN] 控件顶部在视口中为 60：卡片下边缘为 50，安全区顶部为 0，因此有 42 可用；若按 47 计算则没有空间。
  const withBar = open(window({ screenTop: 91 }), above(60))
  assert.equal(withBar.data.cylMoreOpen, true)
  const noBar = open(window({ screenTop: 0, windowHeight: 844 }), above(60))
  assert.equal(noBar.data.cylMoreOpen, false, 'a page under the status bar: no room, no card')
})

test('the left and the right inset are each taken from their own side', () => {
  const metrics = open(window({ safeArea: { left: 44, right: 360, top: 47, bottom: 810 } })).data.cylCardMetrics
  assert.deepEqual([metrics.safeLeft, metrics.safeRight], [44, 30])
  const none = open(window({ safeArea: undefined })).data.cylCardMetrics
  assert.deepEqual([none.safeLeft, none.safeRight, none.safeTop], [0, 0, 0], 'no safe area, no inset')
  assert.deepEqual([metrics.windowWidth, metrics.windowHeight], [390, 753])
})
