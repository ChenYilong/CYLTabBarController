/**
 * [EN] The tab order across bars and across changes of the tabs (docs/More-Sheet.md "Saving and applying"; run in the WeChat DevTools simulator, unverified on a device): the other live bars that
 *      save under the same key follow a reorder and a reset at once (each tab page has its own bar, and a move in one must not overwrite an earlier move in another); `resetTabOrder()` of a bar
 *      with no "More" reports the tabs it shows now (also one that waited for the sheet while the tabs changed), and a reset that waited is not lost when the bar goes; an empty key keeps the order
 *      shown; a tab that shares the plus button's identifier keeps its key when it crosses the plus button; a render that the app's own handler starts inside a pending reset wins; the sheet
 *      is read to the screen reader as a sheet (the bar behind it is hidden) and gets the user's text size. Run: `npm test`.
 * [CN] 跨 TabBar 与 Tab 变化时的 Tab 顺序（docs/More-Sheet.md「Saving and applying」；已在微信开发者工具模拟器中运行，尚未在真机上验证）：使用同一个键保存的其他存活 TabBar 立即跟随重新排序与还原
 *      （每个 Tab 页面有自己的 TabBar，一个 TabBar 中的移动不能覆盖另一个 TabBar 中更早的移动）；没有「More」的 TabBar 的 `resetTabOrder()` 报告它现在显示的 Tab
 *      （也包括在 Tab 变化期间等待面板的还原），等待中的还原不会因 TabBar 消失而丢失；空键保持当前显示的顺序；与 PlusButton 同标识的 Tab 越过 PlusButton 时 key 不变；
 *      App 自己的处理函数在待执行的还原中引发的渲染优先；面板对读屏是弹层（其后的 TabBar 隐藏），并获得用户的文字大小。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { DIR, cylLoad, cylMount, configuration, tabs, shape, tap, moreKey } = require('./helpers/cyl_bar_harness')
const { wireSheet } = require('./helpers/cyl_sheet_wiring')
const wxml = require('./helpers/wxml')
const { DEFAULT_ORDER_KEY } = require('../src/cyl-utils/cyl_more_sheet_session')

const KEY = DEFAULT_ORDER_KEY
const APP = ['t0', 't1', '+', 't2', 'more']
const MOVED = ['t0', 't2', '+', 't3', 'more']
const MOVED_IDS = ['t0', 't2', 't3', 't1', 't4']
const reports = (b) => b.events.filter((event) => event.name === 'reorder').map((event) => event.detail.identifiers)
const store = () => global.wx.cylTestStorage
const openSheet = (b) => tap(b, moreKey(b))
const done = (b) => b.cylOnSheetClose({ detail: { route: 'done' } })
const reorder = (b, from, to) => b.cylOnSheetReorder({ detail: { from, to } })
const mount = (properties, definition = cylLoad(), config = configuration(5, {})) => cylMount(definition, config, properties)
const seed = (key, ids) => { global.wx.setStorageSync(key, JSON.stringify(ids)); store().calls.length = 0 }
const ids = (n) => Array.from({ length: n }, (_, i) => `t${i}`)

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// Other live bars
// ---------------------------------------------------------------------------------------------------------------------------------------------------

test('the other live bars of the same key follow a reorder at once, and a move in the other keeps both changes', () => {
  const definition = cylLoad()
  const a = mount(undefined, definition)
  const b = mount(undefined, definition)
  const other = mount({ tabOrderStorageKey: 'another' }, definition)
  const empty = mount({ tabOrderStorageKey: '' }, definition)
  openSheet(a)
  reorder(a, 1, 4)
  assert.deepEqual(shape(b), MOVED, 'the bar of the other page follows without a show, a route or a new configuration')
  assert.deepEqual(shape(other), APP, 'another key: another order')
  assert.deepEqual(shape(empty), APP, 'an empty key: nothing is saved, nothing to follow')
  assert.deepEqual(shape(a), APP, 'the bar that moved waits for its own sheet to go')
  const { sheet } = wireSheet(b)
  openSheet(b)
  assert.deepEqual(sheet.data.list.map((row) => row.id), ['t0', 't2', 't3', '', 't1', 't4'], 'its sheet lists the order that was saved')
  reorder(b, 5, 4)
  assert.deepEqual(JSON.parse(store().stored.get(KEY)), ['t0', 't2', 't3', 't4', 't1'], 'the move in B keeps the move in A')
  done(b)
  done(a)
  assert.deepEqual(shape(a), ['t0', 't2', '+', 't3', 'more'], 'the first bar shows the order of its own last move once its sheet is gone')
  assert.deepEqual(shape(mount(undefined, definition)), MOVED, 'a bar made now reads the saved order: it was written, not only followed')
})

test('a reset in one bar is followed by the other live bars of the same key', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const a = mount(undefined, definition)
  const b = mount(undefined, definition)
  assert.deepEqual([shape(a), shape(b)], [MOVED, MOVED])
  assert.equal(a.resetTabOrder(), true)
  assert.deepEqual([shape(a), shape(b)], [APP, APP])
  assert.deepEqual(reports(b), [], 'a bar that only follows reports nothing')
  assert.deepEqual(shape(mount(undefined, definition)), APP, 'a bar made now reads nothing saved: the text was cleared')
})

test('a bar whose write failed keeps its own order and the other bars keep what the store holds', () => {
  const definition = cylLoad()
  const a = mount(undefined, definition)
  const b = mount(undefined, definition)
  const boom = () => { throw new Error('storage') }
  global.wx.setStorageSync = boom
  openSheet(a)
  reorder(a, 1, 4)
  done(a)
  assert.deepEqual(shape(a), MOVED, 'the bar that moved shows its order')
  assert.deepEqual(shape(b), APP, 'the other bars read the store, which holds nothing')
  assert.equal(reports(a).length, 1)
})

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// A reset with no More
// ---------------------------------------------------------------------------------------------------------------------------------------------------

const nameless = (n) => ({ ...configuration(n, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(n, (i) => (i === 2 ? { CYLTabBarItemIdentifier: undefined } : {})) })

test('resetTabOrder() with no More reports the tabs of the bar now: 4 tabs, 5 without a plus button, symmetry off', () => {
  const cases = [
    ['4 tabs and a plus button', configuration(4, {}), 4],
    ['5 tabs without a plus button', configuration(5, null), 5],
    ['5 tabs with symmetry off', configuration(5, { CYLPlusButtonKeepsItemsSymmetric: false }), 5],
  ]
  for (const [name, config, count] of cases) {
    const definition = cylLoad()
    seed(KEY, ['t1', 't0', 't2', 't3', 't4'].slice(0, count))
    const b = mount(undefined, definition, config)
    assert.equal(shape(b).includes('more'), false, `${name}: no More`)
    assert.equal(b.resetTabOrder(), true, name)
    assert.deepEqual(reports(b), [ids(count)], `${name}: the tabs the bar shows, in the app's order`)
    assert.equal(store().stored.has(KEY), false, `${name}: the saved text is cleared`)
  }
})

test('after the tabs change from 5 to 4, a reset reports the 4 that are there now; with an empty key and the app order shown nothing is reported', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const b = mount(undefined, definition)
  b.setData({ configuration: configuration(4, {}) })
  assert.equal(b.resetTabOrder(), true)
  assert.deepEqual(reports(b), [ids(4)], 'not t4, which is gone')
  const empty = mount({ tabOrderStorageKey: '' }, definition)
  openSheet(empty)
  reorder(empty, 1, 4)
  done(empty)
  assert.equal(reports(empty).length, 1)
  empty.setData({ configuration: configuration(4, {}) })
  assert.equal(empty.resetTabOrder(), false, 'nothing was saved and the bar shows the app order')
  assert.equal(reports(empty).length, 1)
})

test('a reset with a tab that has no identifier reports nothing, also with no More', () => {
  const definition = cylLoad()
  seed(KEY, ['t1', 't0', 't2', 't3'])
  const b = mount(undefined, definition, nameless(4))
  assert.equal(b.resetTabOrder(), false)
  assert.deepEqual(reports(b), [])
})

test('a reset that waited for the sheet runs on the tabs that are there when the sheet goes: the new tabs set while it was up', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const b = mount(undefined, definition)
  openSheet(b)
  assert.equal(b.resetTabOrder(), false, 'it waits')
  b.setData({ configuration: configuration(4, {}) })
  assert.deepEqual(reports(b), [ids(4)], 'the tabs of the new configuration, not the 5 of the old one')
  assert.equal(store().stored.has(KEY), false)
  assert.equal(b.data.cylSheetOpen, false)
})

test('a render that the app starts from the report of a waiting reset wins: the bar matches a bar made with the last tabs', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const b = mount(undefined, definition)
  const trigger = b.triggerEvent
  let nested = false
  b.triggerEvent = function (name, detail) {
    trigger.call(this, name, detail)
    if (name === 'reorder' && !nested) {
      nested = true
      this.setData({ configuration: configuration(7, {}) })
    }
  }
  openSheet(b)
  b.resetTabOrder()
  b.setData({ configuration: configuration(5, {}) })
  assert.equal(nested, true)
  const fresh = mount(undefined, cylLoad(), configuration(7, {}))
  assert.deepEqual(shape(b), shape(fresh), 'the bar is drawn with the 7 tabs and the slots of 7 tabs')
})

test('a reset that waited for the sheet is not lost when the bar is removed before the sheet closes: the saved text is cleared, nothing is reported', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const b = mount(undefined, definition)
  openSheet(b)
  assert.equal(b.resetTabOrder(), false)
  assert.equal(store().stored.has(KEY), true)
  definition.lifetimes.detached.call(b)
  assert.equal(store().stored.has(KEY), false, 'cleared as promised')
  assert.deepEqual(reports(b), [], 'a bar that is gone reports nothing')
  assert.deepEqual(shape(mount(undefined, definition)), APP, 'the next bar shows the app order')
})

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// The key, the plus button's identifier, the sheet to a reader
// ---------------------------------------------------------------------------------------------------------------------------------------------------

test('an empty key keeps the order the bar shows, and the sheet that was up goes; the tabs set again drop it; the text stays under the old key', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const b = mount(undefined, definition)
  openSheet(b)
  b.setData({ tabOrderStorageKey: '' })
  assert.equal(b.data.cylSheetOpen, false, 'the sheet goes')
  assert.deepEqual(shape(b), MOVED, 'the order stays')
  store().calls.length = 0
  openSheet(b)
  reorder(b, 1, 4)
  done(b)
  assert.deepEqual(store().calls, [], 'nothing is read or written from now on')
  assert.equal(store().stored.get(KEY), JSON.stringify(MOVED_IDS), 'the text stays under the old key')
  b.setData({ configuration: configuration(5, {}) })
  assert.deepEqual(shape(b), APP, 'until the tabs are set again')
})

test('a tab with the identifier of the plus button keeps its key and its selection when the sheet moves it across the plus button', () => {
  const definition = cylLoad()
  const b = mount(undefined, definition, configuration(5, { CYLTabBarItemIdentifier: 't4' }))
  assert.deepEqual(b.cylModel.items.map((item) => item.key), ids(5), 'the tabs take the keys first')
  assert.notEqual(b.cylModel.plusButton.key, 't4')
  openSheet(b)
  b.cylOnSheetClose({ detail: { route: 'choose' } })
  b.cylOnSheetChoose({ detail: { identifier: 't4' } })
  assert.equal(b.data.selectedIdentifier, 't4')
  openSheet(b)
  reorder(b, 5, 1)
  done(b)
  assert.deepEqual(shape(b).slice(0, 2), ['t0', 't4'], 'the tab crossed the plus button')
  assert.equal(b.data.selectedIdentifier, 't4', 'and is still selected')
})

test('the template: the bar behind the sheet is hidden from a screen reader as it is behind a card, and the sheet gets the text size', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const root = wxml.find(tree, (node) => node.attrs && node.attrs['aria-role'] === 'tablist')
  assert.equal(root.attrs['aria-hidden'], '{{tabBarHidden || cylMoreOpen || cylPressOpen || cylSheetOpen}}')
  const sheet = wxml.find(tree, (node) => node.tag === 'cyl-more-sheet')
  assert.equal(sheet.attrs['font-scale'], '{{cylSheetFontScale}}')
  const b = mount()
  assert.equal(b.data.cylSheetFontScale, 1)
  global.wx.getAppBaseInfo = () => ({ theme: 'light', fontSizeSetting: 24 })
  openSheet(b)
  assert.equal(b.data.cylSheetFontScale, 1.5, 'the user\'s text size at the moment the sheet opens')
})
