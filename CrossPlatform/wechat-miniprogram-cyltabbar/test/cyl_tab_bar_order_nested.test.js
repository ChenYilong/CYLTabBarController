/**
 * [EN] The order session when renders nest and bars meet (docs/More-Sheet.md "Saving and applying"; PROPOSED and UNVERIFIED in the simulator and on a device): a render that the app's
 *      handler starts while the end of a sheet runs (a waiting reset reports) wins, also when the key or the switch changed (the session of the newest tabs stays, the sheet lists the tabs the
 *      bar draws); a waiting reset reports the tabs of the render that changed the key; a push from another bar that meets an open sheet is made up when the sheet closes (a move made in that
 *      sheet wins); a plus button that shares an identifier with a tab keeps its selection when the tabs are set again; a card does not open over a place another bar's sheet changed;
 *      a reset that reported nothing is still followed by the other bars. Run: `npm test`.
 * [CN] 渲染嵌套与 TabBar 相遇时的顺序会话（docs/More-Sheet.md「Saving and applying」；拟议，尚未在模拟器和真机上验证）：面板结束时（等待中的还原发出报告）App 的处理函数引发的渲染优先，
 *      键或开关变化时同样如此（保留最新 Tab 的会话，面板列出 TabBar 所绘制的 Tab）；等待中的还原报告改变键的那次渲染的 Tab；来自其他 TabBar 的推送遇到打开的面板时，在面板关闭时补上
 *      （在该面板中所做的移动优先）；与某个 Tab 共用标识的 PlusButton 在 Tab 被再次设置后保持选中；卡片不会打开在另一个 TabBar 的面板改变了的位置上；
 *      没有报告的还原仍会被其他 TabBar 跟随。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, shape, tap, moreKey } = require('./helpers/cyl_bar_harness')
const { PROPOSED_DEFAULT_KEY } = require('../src/cyl-utils/cyl_more_sheet_session')

const KEY = PROPOSED_DEFAULT_KEY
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
const shownIds = (b) => b.cylModel.items.map((item) => item.identifier)
const sheetIds = (b) => b.cylSheetData().cylSheetItems.map((row) => row.identifier)

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// A render inside the end of a sheet
// ---------------------------------------------------------------------------------------------------------------------------------------------------

const CHANGES = {
  'a new key': (b) => b.setData({ tabOrderStorageKey: 'K2' }),
  'an empty key': (b) => b.setData({ tabOrderStorageKey: '' }),
  'the switch off': (b) => b.setData({ moreSheetReorderingEnabled: false }),
}
const HANDLERS = {
  'a handler that only renders': (b) => b.cylShowBadgeValue('t4', '1'),
  'a handler that sets other tabs': (b) => b.setData({ configuration: configuration(7, {}) }),
}

for (const [change, apply] of Object.entries(CHANGES)) {
  for (const [handler, react] of Object.entries(HANDLERS)) {
    test(`${change} while a reset waits for the sheet, ${handler}: the session keeps the tabs the bar draws`, () => {
      const definition = cylLoad()
      seed(KEY, MOVED_IDS)
      seed('K2', ['t0', 't6', 't1', 't2', 't3', 't4', 't5'])
      const b = mount(undefined, definition)
      let nested = false
      const trigger = b.triggerEvent
      b.triggerEvent = function (name, detail) {
        trigger.call(this, name, detail)
        if (name === 'reorder' && !nested) {
          nested = true
          react(this)
        }
      }
      openSheet(b)
      assert.equal(b.resetTabOrder(), false, 'it waits')
      apply(b)
      assert.equal(nested, true, 'the handler ran')
      assert.equal(b.data.cylSheetOpen, false)
      const drawn = shownIds(b)
      assert.equal(drawn.length, handler.includes('other tabs') ? 7 : 5)
      assert.deepEqual(sheetIds(b), drawn, 'the session lists the tabs of the newest render, each with its identifier')
      assert.equal(sheetIds(b).every(Boolean), true)
    })
  }
}

test('a waiting reset reports the tabs of the render that changed the key, not the old ones', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const b = mount(undefined, definition)
  openSheet(b)
  assert.equal(b.resetTabOrder(), false)
  b.setData({ tabOrderStorageKey: 'K2', configuration: configuration(4, {}) })
  assert.deepEqual(reports(b), [ids(4)], 'the 4 tabs of the new configuration, not the 5 of the old one')
})

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// A push that meets an open sheet
// ---------------------------------------------------------------------------------------------------------------------------------------------------

test('a move made in the sheet after the push stays, also when its write failed (the push does not replace it)', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const a = mount(undefined, definition)
  const b = mount(undefined, definition)
  openSheet(b)
  assert.equal(a.resetTabOrder(), true)
  global.wx.setStorageSync = () => { throw new Error('storage full') }
  reorder(b, 5, 4)
  done(b)
  assert.deepEqual(shape(b), MOVED, 'the order of the move, not the empty store of the reset')
})

test('a push that meets an open sheet is made up when the sheet closes: a reset in another bar is not undone by the next move', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const a = mount(undefined, definition)
  const b = mount(undefined, definition)
  openSheet(b)
  assert.equal(a.resetTabOrder(), true)
  assert.equal(store().stored.has(KEY), false)
  done(b)
  assert.deepEqual([shape(a), shape(b)], [APP, APP], 'both bars show the order that was saved')
  openSheet(b)
  reorder(b, 1, 4)
  done(b)
  assert.deepEqual(JSON.parse(store().stored.get(KEY)), ['t0', 't2', 't3', 't1', 't4'], 'the next move starts from the order of the reset (the app\'s)')
})

test('a move made in the sheet after the push wins over the push', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const a = mount(undefined, definition)
  const b = mount(undefined, definition)
  openSheet(b)
  assert.equal(a.resetTabOrder(), true)
  reorder(b, 5, 4)
  done(b)
  assert.deepEqual(JSON.parse(store().stored.get(KEY)), ['t0', 't2', 't3', 't4', 't1'], 'the move of the user is saved')
  assert.deepEqual(shape(b), MOVED)
  assert.deepEqual(shape(a), MOVED, 'and the other bar follows it')
})

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// A plus button with the identifier of a tab; a card over a place that changed; a reset that reported nothing
// ---------------------------------------------------------------------------------------------------------------------------------------------------

test('a plus button that shares its identifier with a tab keeps its selection when tabs before it are hidden or the tabs are set again', () => {
  for (const change of [
    (b) => b.setData({ hiddenIdentifiers: ['t1', 't2'] }),
    (b) => b.setData({ configuration: configuration(4, { CYLTabBarItemIdentifier: 't3', CYLTabBarItemPageIdentifier: 'pp' }) }),
    (b) => b.setData({ configuration: configuration(8, { CYLTabBarItemIdentifier: 't3', CYLTabBarItemPageIdentifier: 'pp' }) }),
  ]) {
    const b = mount(undefined, cylLoad(), configuration(6, { CYLTabBarItemIdentifier: 't3', CYLTabBarItemPageIdentifier: 'pp' }))
    const plus = b.cylModel.plusButton
    assert.notEqual(plus.key, 't3', 'the tab has the key')
    tap(b, plus.key)
    assert.equal(b.cylSelectedKey, plus.key, 'the plus button is selected')
    change(b)
    assert.equal(b.cylSelectedKey, b.cylModel.plusButton.key, 'and still is')
  }
})

test('a long press card and a More card do not open over the old place when taking over from another bar\'s sheet changes this bar\'s order', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const withRows = { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 2 ? { longPressItems: [{ identifier: 'x', title: 'X' }] } : {})) }
  for (const kind of ['press', 'more']) {
    const definition = cylLoad()
    seed(KEY, MOVED_IDS)
    const a = mount(undefined, definition, withRows)
    const b = mount(undefined, definition, withRows)
    assert.deepEqual(shape(a), MOVED)
    openSheet(b)
    assert.equal(b.resetTabOrder(), false, 'the reset waits')
    if (kind === 'press') {
      a.cylOnTouchStart({ currentTarget: { dataset: { key: 't2' } } })
      t.mock.timers.tick(600)
    } else {
      a.cylToggleMore()
    }
    assert.deepEqual(shape(a), APP, `${kind}: the card took the sheet of the other bar over, so the reset ran here`)
    assert.deepEqual([a.data.cylPressOpen, a.data.cylMoreOpen], [false, false], `${kind}: no card over the old place`)
  }
})

test('a reset that reported nothing is still followed by the other bars of the key', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const nameless = { ...configuration(4, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 2 ? { CYLTabBarItemIdentifier: undefined } : {})) }
  const a = mount(undefined, definition, nameless)
  const b = mount(undefined, definition)
  assert.deepEqual(shape(b), MOVED)
  assert.equal(a.resetTabOrder(), false, 'nothing reported')
  assert.equal(store().stored.has(KEY), false, 'the saved text is cleared')
  assert.deepEqual(shape(b), APP, 'the other bar shows the app order at once')
})

test('a reset that waited for the sheet and reported nothing is still followed by the other bars of the key', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const nameless = { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 2 ? { CYLTabBarItemIdentifier: undefined } : {})) }
  const a = mount(undefined, definition, nameless)
  const b = mount(undefined, definition)
  assert.deepEqual(shape(b), MOVED)
  openSheet(a)
  assert.equal(a.resetTabOrder(), false, 'it waits')
  assert.deepEqual(shape(b), MOVED, 'nothing yet')
  done(a)
  assert.equal(store().stored.has(KEY), false, 'the saved text is cleared when the sheet is gone')
  assert.deepEqual(shape(b), APP, 'and the other bar shows the app order')
})
