/**
 * [EN] The example bar's handlers run on a fake `this` with a stub `wx` and `getApp` (the source of `custom-tab-bar/index.js` is executed, not read):
 *      a `wx.switchTab` that WeChat refuses shows its `errMsg` as the toast title; the page opened is `/pages/<pageIdentifier>/index`, for a tab, for
 *      the plus button and for the login answer; the long press handler ignores a native `longpress` (no `identifier`), names a tab by its identifier
 *      and More by its title, and does nothing while the Home switch is off; a chosen row shows its identifier and the tab's. Run: `npm test`.
 * [CN] 示例 TabBar 的处理函数在假的 `this` 上运行，`wx` 与 `getApp` 为桩（执行 `custom-tab-bar/index.js` 的源码，而不是读取它）：WeChat 拒绝的
 *      `wx.switchTab` 以其 `errMsg` 作为 Toast 标题；打开的页面是 `/pages/<pageIdentifier>/index`（Tab、PlusButton 与登录应答皆然）；长按处理函数忽略
 *      原生 `longpress`（没有 `identifier`），以标识命名 Tab、以标题命名 More，首页开关关闭时不做任何事；选中的行显示其标识与 Tab 的标识。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { exampleBar } = require('./helpers/cyl_example_bar')

function mount({ longPressEnabled = true, refuse } = {}) {
  const calls = { switchTab: [], toasts: [], modals: [], badges: [], state: [] }
  global.wx = {
    switchTab: (options) => { calls.switchTab.push(options.url); if (refuse) options.fail(refuse) },
    showToast: (options) => { calls.toasts.push(options.title) },
    showModal: (options) => { calls.modals.push(options) },
  }
  global.getApp = () => ({ globalData: { cylTabBarState: { longPressEnabled } }, cyl_updateTabBarState: (state) => { calls.state.push(state) } })
  const { bar } = exampleBar()
  bar.cyl_markBadge = (identifier) => { calls.badges.push(identifier) }
  bar.cyl_countPlusTap = () => { calls.badges.push('plus') }
  return { bar, calls }
}
const cleanup = () => { delete global.wx; delete global.getApp }

test('a refused wx.switchTab shows the error text of WeChat as the toast', () => {
  try {
    const { bar, calls } = mount({ refuse: { errMsg: 'switchTab:fail can not switch to no-tabBar page' } })
    bar.cyl_onSelect({ detail: { identifier: 'home', pageIdentifier: 'home' } })
    assert.deepEqual(calls.switchTab, ['/pages/home/index'])
    assert.deepEqual(calls.toasts, ['switchTab:fail can not switch to no-tabBar page'])
  } finally { cleanup() }
})

test('a select opens the page of the pageIdentifier, not the identifier, with a leading slash', () => {
  try {
    const { bar, calls } = mount()
    bar.cyl_onSelect({ detail: { identifier: 'city', pageIdentifier: 'nearby' } })
    bar.cyl_onSelect({ detail: { identifier: 'plus', pageIdentifier: 'publish', isPlusButton: true } })
    assert.deepEqual(calls.switchTab, ['/pages/nearby/index', '/pages/publish/index'])
    assert.deepEqual(calls.badges, ['city', 'plus'])
    assert.deepEqual(calls.toasts, [])
  } finally { cleanup() }
})

test('the login answer logs in, then opens the page through the same helper, and shows a refusal', () => {
  try {
    const { bar, calls } = mount({ refuse: { errMsg: 'refused' } })
    bar.cyl_onLoginRequired({ detail: { identifier: 'message', pageIdentifier: 'message', title: 'Messages' } })
    assert.equal(calls.modals.length, 1)
    assert.match(calls.modals[0].content, /Messages/)
    calls.modals[0].success({ confirm: false })
    assert.deepEqual([calls.switchTab, calls.state], [[], []])
    calls.modals[0].success({ confirm: true })
    assert.deepEqual(calls.state, [{ loggedIn: true }])
    assert.deepEqual(calls.switchTab, ['/pages/message/index'])
    assert.deepEqual(calls.toasts, ['refused'])
  } finally { cleanup() }
})

test('the long press handler: a native longpress is ignored, a tab shows its identifier, More its title', () => {
  try {
    const { bar, calls } = mount()
    bar.cylOnLongPress({ detail: { identifier: undefined } })
    bar.cylOnLongPress({ detail: undefined })
    assert.deepEqual(calls.toasts, [])
    bar.cylOnLongPress({ detail: { identifier: 'home' } })
    bar.cylOnLongPress({ detail: { identifier: '', isMore: true, title: 'More' } })
    assert.deepEqual(calls.toasts, ['home', 'More'])
  } finally { cleanup() }
})

test('the long press handler does nothing while the Home switch is off', () => {
  try {
    const { bar, calls } = mount({ longPressEnabled: false })
    bar.cylOnLongPress({ detail: { identifier: 'home' } })
    assert.deepEqual(calls.toasts, [])
  } finally { cleanup() }
})

test('a chosen row shows the row and the tab it belongs to', () => {
  try {
    const { bar, calls } = mount()
    bar.cylOnLongPressItem({ detail: { identifier: 'home', itemIdentifier: 'first' } })
    bar.cylOnLongPressItem({})
    assert.deepEqual(calls.toasts, ['first (home)'])
  } finally { cleanup() }
})
