/**
 * [EN] The tab order of the More sheet on the bar (docs/More-Sheet.md "Saving and applying"; the sheet ran in the WeChat DevTools simulator, unverified on a device;
 *      its storage key `cyl.tabOrder.cyl-tab-bar` and its event `reorder` are named in the README): the two properties and their live changes; the order saved as a JSON text of identifiers
 *      in `wx` storage (the app's own order is stored as nothing, a move that changes nothing saves and reports nothing, an empty key stores nothing); the saved
 *      order in the first frame of the bar, before any other render; the report once per finished change and never at attach or for a read; `resetTabOrder()`
 *      (reports once, only when a saved order existed or the bar showed another order, after the sheet when it is up); a plain list (reordering off, or tabs
 *      without explicit identifiers) that neither reads nor writes storage; two bars on one storage (each page has its own); a storage that throws.
 *      Run: `npm test`.
 * [CN] More 面板在 TabBar 上的 Tab 顺序（docs/More-Sheet.md「Saving and applying」；面板已在微信开发者工具模拟器中运行，尚未在真机上验证；其存储键 `cyl.tabOrder.cyl-tab-bar` 与事件 `reorder` 已写入 README）：
 *      两个属性及其实时变化；顺序以标识的 JSON 文本保存在 `wx` 存储中（App 自己的顺序存为「无」，没有变化的移动既不保存也不报告，空键不存储）；TabBar 第一帧
 *      就是保存的顺序，早于任何其他渲染；每完成一次改变报告一次，attach 与读取从不报告；`resetTabOrder()`（只在存在已保存的顺序或栏上显示另一种顺序时报告一次，
 *      面板打开时在面板之后）；普通列表（关闭排序，或 Tab 没有显式标识）既不读取也不写入存储；两个 TabBar 共用一份存储（每个页面各有一个）；会抛出异常的存储。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, shape, tap, moreKey } = require('./helpers/cyl_bar_harness')
const { wireSheet } = require('./helpers/cyl_sheet_wiring')
const { DEFAULT_ORDER_KEY } = require('../src/cyl-utils/cyl_more_sheet_session')

const KEY = DEFAULT_ORDER_KEY
const APP = ['t0', 't1', '+', 't2', 'more']
const MOVED = ['t0', 't2', '+', 't3', 'more']
const MOVED_IDS = ['t0', 't2', 't3', 't1', 't4']
const reports = (b) => b.events.filter((event) => event.name === 'reorder')
const store = () => global.wx.cylTestStorage
const openSheet = (b) => tap(b, moreKey(b))
const done = (b) => b.cylOnSheetClose({ detail: { route: 'done' } })
const reorder = (b, from, to) => b.cylOnSheetReorder({ detail: { from, to } })
const mount = (properties, definition = cylLoad(), config = configuration(5, {})) => cylMount(definition, config, properties)
// [EN] A saved text in the wx storage of this load, with the call log cleared. [CN] 在本次加载的 wx 存储中放入已保存的文本，并清空调用记录。
const seed = (key, ids) => { global.wx.setStorageSync(key, JSON.stringify(ids)); store().calls.length = 0 }
const unnamed = () => ({ ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 3 ? { CYLTabBarItemIdentifier: undefined } : {})) })

test('the properties: reordering on, and a key the library sets; both are watched, so a change is applied live', () => {
  const definition = cylLoad()
  assert.equal(definition.properties.moreSheetReorderingEnabled.type, Boolean)
  assert.equal(definition.properties.moreSheetReorderingEnabled.value, true)
  assert.equal(definition.properties.tabOrderStorageKey.type, String)
  assert.equal(typeof definition.properties.tabOrderStorageKey.value, 'string')
  assert.notEqual(definition.properties.tabOrderStorageKey.value, '', 'a key is set by the library')
  const watched = Object.keys(definition.observers).find((names) => names.includes('configuration'))
  assert.match(watched, /moreSheetReorderingEnabled/)
  assert.match(watched, /tabOrderStorageKey/)
})

test('a move that changes the order is saved as a JSON text of identifiers, once, and reported once with the order', () => {
  const b = mount()
  openSheet(b)
  store().calls.length = 0
  reorder(b, 1, 4)
  assert.deepEqual(store().calls, [['set', KEY, JSON.stringify(MOVED_IDS)]])
  assert.deepEqual(reports(b).map((event) => event.detail), [{ identifiers: MOVED_IDS }])
  assert.deepEqual(shape(b), APP, 'the bar waits for the sheet to go')
  done(b)
  assert.deepEqual(shape(b), MOVED)
  assert.equal(reports(b).length, 1, 'closing the sheet reports nothing more')
})

test('a move that changes nothing saves and reports nothing; a move back to the app order stores nothing and reports it', () => {
  const b = mount()
  openSheet(b)
  store().calls.length = 0
  reorder(b, 1, 1)
  reorder(b, 0, 2)
  assert.deepEqual([store().calls, reports(b).length], [[], 0], 'a drop on its own place, and a move above the locked row')
  reorder(b, 1, 4)
  reorder(b, 4, 1)
  assert.deepEqual(store().calls.map((call) => call[0]), ['set', 'remove'], 'the app order is stored as nothing')
  assert.equal(store().stored.has(KEY), false)
  assert.equal(reports(b).length, 2, 'each finished change is reported once')
  assert.deepEqual(reports(b)[1].detail.identifiers, ['t0', 't1', 't2', 't3', 't4'])
})

test('nothing is reported at attach, for a read of a saved order, or for opening and closing the sheet', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const b = mount(undefined, definition)
  assert.deepEqual(shape(b), MOVED)
  openSheet(b)
  done(b)
  b.setData({ configuration: configuration(5, {}) })
  assert.deepEqual(reports(b), [])
})

test('the saved order is in the first frame: no render of the bar ever shows the app order first', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const frames = []
  const render = definition.methods.cylRender
  definition.methods.cylRender = function () { render.call(this); frames.push(shape(this)) }
  const b = mount(undefined, definition)
  assert.ok(frames.length >= 1)
  assert.deepEqual(frames[0], MOVED, 'the first frame')
  assert.equal(frames.every((frame) => frame.join() === MOVED.join()), true, 'and every other one')
  assert.deepEqual(shape(b), MOVED)
})

test('a saved order that does not fit the tabs is dropped to the app order, and a text that is no list is ignored', () => {
  for (const text of ['["t1","t0"]', '["t0","nope","t1","t2","t3","t4"]', 'not json', '{"a":1}']) {
    const definition = cylLoad()
    global.wx.setStorageSync(KEY, text)
    const b = mount(undefined, definition)
    assert.equal(shape(b).length, 5, text)
    assert.equal(shape(b)[0], 't0', `${text}: the first tab stays first`)
    assert.deepEqual(reports(b), [])
  }
})

test('a key of the app: its own storage entry is read and written, the default one is not', () => {
  const definition = cylLoad()
  seed('app.order', MOVED_IDS)
  const b = mount({ tabOrderStorageKey: 'app.order' }, definition)
  assert.deepEqual(shape(b), MOVED)
  openSheet(b)
  reorder(b, 1, 2)
  assert.equal(store().calls.every((call) => call[1] === 'app.order'), true)
  assert.equal(store().stored.has(KEY), false)
  assert.equal(store().stored.has('app.order'), true)
})

test('an empty key stores nothing: the bar holds the order, a report is sent, and setting the tabs again shows the app order', () => {
  const b = mount({ tabOrderStorageKey: '' })
  openSheet(b)
  reorder(b, 1, 4)
  assert.equal(reports(b).length, 1)
  done(b)
  assert.deepEqual(shape(b), MOVED)
  b.cylShowBadgeValue('t4', '1')
  assert.deepEqual(shape(b), MOVED, 'a render that only refreshes keeps the order')
  b.setData({ configuration: configuration(5, {}) })
  assert.deepEqual(shape(b), APP, 'the tabs set again: the app order')
  assert.deepEqual(store().calls, [], 'no storage call at all')
})

test('the switch and the key are applied live: off shows the app order, on again shows the saved one; a new key reads its own order', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  seed('other', ['t0', 't1', 't3', 't2', 't4'])
  const b = mount(undefined, definition)
  assert.deepEqual(shape(b), MOVED)
  b.setData({ moreSheetReorderingEnabled: false })
  assert.deepEqual(shape(b), APP)
  b.setData({ moreSheetReorderingEnabled: true })
  assert.deepEqual(shape(b), MOVED)
  b.setData({ tabOrderStorageKey: 'other' })
  assert.deepEqual(shape(b), ['t0', 't1', '+', 't3', 'more'])
  b.setData({ tabOrderStorageKey: '' })
  assert.deepEqual(shape(b), ['t0', 't1', '+', 't3', 'more'], 'an empty key keeps the order the bar shows (docs/More-Sheet.md), as iOS does')
  assert.deepEqual(reports(b), [])
  b.setData({ configuration: configuration(5, {}) })
  assert.deepEqual(shape(b), APP, 'until the tabs are set again')
})

test('a key or switch change while the sheet is up closes it once', () => {
  const b = mount()
  let finished = 0
  const original = b.cylOnSheetFinished
  b.cylOnSheetFinished = function () { finished += 1; return original.apply(this, arguments) }
  openSheet(b)
  b.setData({ tabOrderStorageKey: 'changed' })
  assert.deepEqual([b.data.cylSheetOpen, finished], [false, 1])
})

test('a plain list neither reads nor writes storage: reordering off, and tabs without explicit identifiers', () => {
  for (const [name, properties, config] of [['reordering off', { moreSheetReorderingEnabled: false }, configuration(5, {})], ['no identifiers', undefined, unnamed()]]) {
    const definition = cylLoad()
    seed(KEY, MOVED_IDS)
    const b = mount(properties, definition, config)
    const { sheet } = wireSheet(b)
    assert.equal(shape(b).length, 5)
    assert.equal(shape(b).join().includes('t2,+,t3'), false, `${name}: the app order, not the saved one`)
    openSheet(b)
    assert.equal(b.data.cylSheetReorderable, false, name)
    assert.equal(sheet.data.list.every((row) => row.kind === 'folded'), true, `${name}: the folded tabs only, no divider`)
    reorder(b, 1, 4)
    b.cylOnSheetRestore()
    done(b)
    assert.deepEqual(reports(b), [], name)
    assert.deepEqual(store().calls, [], `${name}: no storage call at all`)
    // [EN] Only an explicit reset reaches the saved text: it clears it (reordering off reports it, as a saved order existed; no identifiers: nothing is reported). [CN] 只有显式的还原会碰到保存的文本：清除它（关闭排序时因存在已保存的顺序而报告；没有标识时不报告）。
    assert.equal(b.resetTabOrder(), properties !== undefined, name)
    assert.equal(store().stored.has(KEY), false, `${name}: the saved text is cleared`)
    assert.equal(reports(b).length, properties !== undefined ? 1 : 0, name)
  }
})

// [EN] An app that sets the tabs again in the order shown makes the user's order its own: a reset then has no other order to show.
// [CN] App 按显示顺序再次设置 Tab 后，用户的顺序成为 App 自己的顺序：此后还原没有别的顺序可显示。
test('tabs set again in the order shown: the bar keeps it, and a reset shows that same order', () => {
  const b = mount()
  openSheet(b)
  reorder(b, 1, 4)
  done(b)
  assert.deepEqual(shape(b), MOVED)
  const again = configuration(5, {})
  const own = again.CYLTabBarControllerTabBarItemsAttributes
  again.CYLTabBarControllerTabBarItemsAttributes = MOVED_IDS.map((id) => own.find((tab) => tab.CYLTabBarItemIdentifier === id))
  b.setData({ configuration: again })
  assert.deepEqual(shape(b), MOVED, 'the tabs set again: the order stays')
  assert.equal(b.resetTabOrder(), true)
  assert.deepEqual(shape(b), MOVED, 'the order shown is now the order of the app')
  assert.equal(store().stored.has(KEY), false)
  assert.deepEqual(reports(b).at(-1).detail.identifiers, MOVED_IDS)
})

test('resetTabOrder reports once when a saved order existed, clears it and shows the app order; again it reports nothing', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const b = mount(undefined, definition)
  assert.deepEqual(shape(b), MOVED)
  assert.equal(b.resetTabOrder(), true)
  assert.deepEqual(shape(b), APP)
  assert.equal(store().stored.has(KEY), false)
  assert.deepEqual(reports(b).map((event) => event.detail.identifiers), [['t0', 't1', 't2', 't3', 't4']])
  assert.equal(b.resetTabOrder(), false)
  assert.equal(reports(b).length, 1)
})

test('resetTabOrder with no saved order and no other order on the bar reports nothing; with an empty key it reports when the bar showed another order', () => {
  const plain = mount()
  assert.equal(plain.resetTabOrder(), false)
  assert.deepEqual(reports(plain), [])
  const held = mount({ tabOrderStorageKey: '' })
  openSheet(held)
  reorder(held, 1, 4)
  done(held)
  held.events.length = 0
  assert.equal(held.resetTabOrder(), true)
  assert.deepEqual(shape(held), APP)
  assert.equal(reports(held).length, 1)
})

test('resetTabOrder while the sheet is up waits until it is gone, and then reports once', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const b = mount(undefined, definition)
  openSheet(b)
  assert.equal(b.resetTabOrder(), false, 'nothing to report yet')
  assert.deepEqual([reports(b).length, store().stored.has(KEY), b.data.cylSheetOpen], [0, true, true])
  done(b)
  assert.deepEqual(shape(b), APP)
  assert.equal(store().stored.has(KEY), false)
  assert.equal(reports(b).length, 1)
})

test('Restore in the sheet clears the saved order and reports it once', () => {
  const definition = cylLoad()
  seed(KEY, MOVED_IDS)
  const b = mount(undefined, definition)
  openSheet(b)
  assert.equal(b.data.cylSheetCanRestore, true)
  b.cylOnSheetRestore()
  assert.equal(b.data.cylSheetCanRestore, false)
  assert.equal(reports(b).length, 1)
  done(b)
  assert.deepEqual(shape(b), APP)
  assert.equal(store().stored.has(KEY), false)
})

test('two bars on one storage (each page has its own): a bar shown again reads the order another one saved, keeping its selection by identifier', () => {
  const definition = cylLoad()
  const a = mount(undefined, definition)
  const b = mount(undefined, definition)
  b.cylOnTap({ type: 'tap', synthetic: true, currentTarget: { dataset: { key: 't3' } } })
  openSheet(a)
  reorder(a, 1, 4)
  done(a)
  assert.deepEqual(shape(a), MOVED)
  assert.deepEqual(shape(b), MOVED, 'the other page follows the saved order at once, without a show')
  definition.pageLifetimes.show.call(b)
  assert.deepEqual(shape(b), MOVED)
  assert.equal(b.data.selectedIdentifier, 't3', 'the selection follows the tab, not the place')
  assert.deepEqual(reports(b), [], 'a read reports nothing')
})

test('a bar shown again with an empty key keeps its own order', () => {
  const definition = cylLoad()
  const b = mount({ tabOrderStorageKey: '' }, definition)
  openSheet(b)
  reorder(b, 1, 4)
  done(b)
  definition.pageLifetimes.show.call(b)
  assert.deepEqual(shape(b), MOVED)
})

test('a storage that throws leaves the bar working: the order is kept in the bar, nothing breaks', () => {
  const definition = cylLoad()
  const boom = () => { throw new Error('storage') }
  global.wx.getStorageSync = boom
  global.wx.setStorageSync = boom
  global.wx.removeStorageSync = boom
  const b = mount(undefined, definition)
  openSheet(b)
  assert.doesNotThrow(() => reorder(b, 1, 4))
  done(b)
  assert.deepEqual(shape(b), MOVED)
  assert.equal(reports(b).length, 1)
  assert.doesNotThrow(() => b.resetTabOrder())
})

test('a render before `attached` (an observer on the first properties) reads the properties it has, and attach keeps that session', () => {
  const definition = cylLoad()
  seed('early.key', MOVED_IDS)
  const attached = definition.lifetimes.attached
  const frames = []
  definition.lifetimes.attached = function () {
    this.cylRender()
    frames.push(shape(this))
    attached.call(this)
    frames.push(shape(this))
  }
  const b = mount({ tabOrderStorageKey: 'early.key' }, definition)
  assert.deepEqual(frames, [MOVED, MOVED], 'the early render has the key of the app, and the attach changes nothing')
  openSheet(b)
  reorder(b, 1, 2)
  assert.equal(store().stored.has('early.key'), true)
  assert.equal(store().stored.has(KEY), false, 'the default key is never used')
})
