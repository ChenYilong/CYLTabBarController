/**
 * [EN] A tap on the tab bar while the More sheet is up. Before, the bar answered a tap that reached it with nothing at all, so the sheet stayed. Now every such tap (another
 *      tab, the current tab, More, the plus button, a tab that needs login) only closes the sheet, by its one finishing step, and selects nothing: the selected tab is unchanged
 *      and no `select`, `reselect`, `plustap` or `loginrequired` is sent; a tap on More does not open the sheet again. In sort mode the same tap closes it: the order of the moves
 *      already dropped stays saved (once), and a drag that was not dropped is not saved. Taps inside the sheet and on its veil are as before, and the reader closes the sheet with
 *      Done. Nothing here ran in DevTools or on a device. Run: `npm test`.
 * [CN] More 面板打开时点击 TabBar。以前，TabBar 对到达它的点击毫无反应，所以面板保持打开。现在每一次这样的点击（另一个 Tab、当前 Tab、More、PlusButton、需要登录的 Tab）都只通过其
 *      唯一的收尾步骤关闭面板，不选中任何项：选中的 Tab 不变，不发出 `select`、`reselect`、`plustap` 或 `loginrequired`；点击 More 不会再次打开面板。在排序模式下同一次点击同样关闭面板：
 *      已放下的移动所得顺序保持保存（一次），没有放下的拖动不保存。面板内部与遮罩上的点击与以前相同，读屏用户通过「完成」关闭面板。这里没有任何内容在开发者工具或真机上运行。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, bar, shape, tap, moreKey } = require('./helpers/cyl_bar_harness')
const { PROPOSED_DEFAULT_KEY } = require('../src/cyl-utils/cyl_more_sheet_session')

const names = (b) => b.events.map((event) => event.name)
const openSheet = (b) => tap(b, moreKey(b))
const store = () => global.wx.cylTestStorage
const writes = () => store().calls.filter((call) => call[0] === 'set' || call[0] === 'remove').length
const reports = (b) => b.events.filter((event) => event.name === 'reorder').length
const closed = (b) => [b.data.cylSheetOpen, b.cylOrdering().isOpen()]

test('a tap on another tab only closes the sheet: the selected tab is unchanged and nothing is sent', () => {
  const b = bar(5, {})
  openSheet(b)
  assert.deepEqual(closed(b), [true, true])
  tap(b, 't2')
  assert.deepEqual(closed(b), [false, false])
  assert.deepEqual([names(b), b.data.selectedIdentifier], [[], 't0'])
  assert.equal(b.data.cylSlots.find((slot) => slot.key === 't0').selected, true)
  assert.equal(b.data.cylSlots.find((slot) => slot.key === 't2').selected, false)
})

test('a tap on the current tab only closes the sheet: no reselect', () => {
  const b = bar(5, {})
  openSheet(b)
  tap(b, 't0')
  assert.deepEqual([closed(b), names(b), b.data.selectedIdentifier], [[false, false], [], 't0'])
})

test('a tap on More only closes the sheet and does not open it again', () => {
  const b = bar(5, {})
  openSheet(b)
  tap(b, moreKey(b))
  assert.deepEqual([closed(b), names(b)], [[false, false], []])
  tap(b, moreKey(b))
  assert.deepEqual(closed(b), [true, true], 'the next tap on More opens it, as always')
})

test('a tap on the plus button only closes the sheet, with a page and without one: no select, no plustap', () => {
  for (const page of ['pp', '']) {
    const b = bar(5, { CYLTabBarItemPageIdentifier: page })
    openSheet(b)
    tap(b, 'plus')
    assert.deepEqual([page, closed(b), names(b), b.data.selectedIdentifier], [page, [false, false], [], 't0'])
  }
})

test('a tap on a tab that needs login only closes the sheet: no loginrequired, nothing selected', () => {
  const b = cylMount(cylLoad(), configuration(5, {}, { CYLTabBarControllerLoginRequiredTabBarItemIdentifiers: 't2' }), { loggedIn: false })
  openSheet(b)
  tap(b, 't2')
  assert.deepEqual([closed(b), names(b), b.data.selectedIdentifier], [[false, false], [], 't0'])
})

test('sort mode: a move that was dropped stays saved, once, and the tap only closes the sheet', () => {
  const b = bar(5, {})
  openSheet(b)
  store().calls.length = 0
  b.cylOnSheetReorder({ detail: { from: 1, to: 4 } })
  assert.deepEqual([writes(), reports(b)], [1, 1])
  tap(b, 't2')
  assert.deepEqual(closed(b), [false, false])
  assert.deepEqual([writes(), reports(b)], [1, 1], 'the tap saves and reports nothing more')
  assert.equal(store().stored.has(PROPOSED_DEFAULT_KEY), true, 'the saved order stays')
  assert.notDeepEqual(shape(b), ['t0', 't1', '+', 't2', 'more'], 'the bar shows the order of the sheet now that it is gone')
  assert.deepEqual([names(b).filter((name) => name !== 'reorder'), b.data.selectedIdentifier], [[], 't0'])
})

test('sort mode: a drag that was not dropped is not saved by the tap', () => {
  const b = bar(5, {})
  openSheet(b)
  store().calls.length = 0
  tap(b, 't3')
  assert.deepEqual(closed(b), [false, false])
  assert.deepEqual([writes(), reports(b), store().stored.has(PROPOSED_DEFAULT_KEY)], [0, 0, false])
  assert.deepEqual(shape(b), ['t0', 't1', '+', 't2', 'more'], 'the order of the app')
})

test('a tap that closed the sheet is no tap of the next touch: the next tap on a tab selects it as always', () => {
  const b = bar(5, {})
  openSheet(b)
  tap(b, 't2')
  tap(b, 't2')
  assert.deepEqual([names(b), b.data.selectedIdentifier], [['select'], 't2'])
})

test('inside the sheet nothing changed: a chosen row closes it first and then selects that tab, and Done closes it for a screen reader', () => {
  const b = bar(5, {})
  openSheet(b)
  b.cylOnSheetClose({ detail: { route: 'choose' } })
  b.cylOnSheetChoose({ detail: { identifier: 't4' } })
  assert.deepEqual([closed(b), names(b), b.data.selectedIdentifier], [[false, false], ['select'], 't4'])
  openSheet(b)
  b.cylOnSheetClose({ detail: { route: 'done' } })
  assert.deepEqual([closed(b), names(b)], [[false, false], ['select']], 'Done closes it, nothing more')
})

test('a swipe on the page while the sheet is up does nothing, as before', () => {
  const b = bar(5, {})
  openSheet(b)
  assert.equal(b.cylSwitchToAdjacentTab(1), false)
  assert.deepEqual([closed(b), names(b), b.data.selectedIdentifier], [[true, true], [], 't0'])
})
