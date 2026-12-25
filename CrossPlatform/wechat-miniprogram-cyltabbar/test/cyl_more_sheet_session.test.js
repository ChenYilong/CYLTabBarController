/**
 * [EN] The storage and the apply of the tab order of the More sheet (docs/More-Sheet.md, "Saving and applying"), over a fake store
 *      that counts reads and writes: decode never writes; a move that changes nothing saves and reports nothing; the app's own order is
 *      stored as nothing; the new order shows only after the sheet is gone; a replaced tab leaves the saved order of the others in place and the new tab goes last (with no key the order is dropped when the tabs are set again), and a tab set again keeps its
 *      own data; the finishing step runs once; reset reports only a change; the selection follows the tab's identity, not its position.
 *      The default key is `cyl.tabOrder.cyl-tab-bar` and the report callback sends the event `reorder`. UNVERIFIED on a device. Run: `npm test`.
 * [CN] 「更多」面板的顺序存储与应用（docs/More-Sheet.md「Saving and applying」），用会统计读写次数的假存储测试：decode 从不写入；没有变化的
 *      移动不保存也不报告；App 自己的顺序存为「无」；新顺序只在面板消失后显示；被替换的 Tab 不影响其他 Tab 已保存的顺序、新的 Tab 排在最后（没有键时，再次设置 Tab 会丢弃顺序），重新设置的 Tab 保留自己的数据；
 *      收尾步骤只执行一次；还原只在有变化时报告；选中状态跟随 Tab 的标识而不是位置。默认键是 `cyl.tabOrder.cyl-tab-bar`，报告回调发出事件 `reorder`。尚未在真机上验证。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { createOrderSession } = require('../src/cyl-utils/cyl_more_sheet_session')

// [EN] A store that counts what is done to it. [CN] 统计读写的存储。
function fakeStore(initial) {
  const data = Object.assign({}, initial)
  const store = {
    reads: 0, writes: 0, removes: 0,
    get(key) { store.reads += 1; return data[key] },
    set(key, text) { store.writes += 1; data[key] = text },
    remove(key) { store.removes += 1; delete data[key] },
    data
  }
  return store
}
const tabs = (...ids) => ids.map((identifier) => ({ identifier, title: `Tab ${identifier}`, badge: '' }))
const ids = (list) => list.map((t) => t.identifier)
const KEY = 'cyl.tabOrder.test'

function make(initial, extra) {
  const store = fakeStore(initial)
  const reports = []
  const finished = []
  const session = createOrderSession(Object.assign({ storage: store, key: KEY, locked: 1, onReorder: (list) => reports.push(list), onFinish: (route) => finished.push(route) }, extra))
  return { store, reports, finished, session }
}

test('apply reads the stored order once and never writes', () => {
  const { store, session } = make({ [KEY]: JSON.stringify(['A', 'C', 'B', 'E', 'D']) })
  const shown = session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.deepEqual(ids(shown), ['A', 'C', 'B', 'E', 'D'])
  assert.deepEqual([store.reads, store.writes, store.removes], [1, 0, 0])
})

test('no identifier, a repeated one, reordering off or an empty key: the app order and no storage use where the rule says so', () => {
  const stored = { [KEY]: JSON.stringify(['A', 'C', 'B']) }
  for (const [list, extra] of [[[{ identifier: 'A' }, { identifier: '' }, { identifier: 'C' }], {}], [tabs('A', 'B', 'B'), {}], [tabs('A', 'B', 'C'), { enabled: false }]]) {
    const { store, session } = make(stored, extra)
    const shown = session.setTabs(list, 1)
    assert.deepEqual(shown, list)
    assert.deepEqual([store.reads, store.writes, store.removes], [0, 0, 0])
    assert.equal(session.reorderable(), false)
  }
  const keyless = make(stored, { key: '' })
  assert.deepEqual(ids(keyless.session.setTabs(tabs('A', 'B', 'C'), 1)), ['A', 'B', 'C'])
  assert.deepEqual([keyless.store.reads, keyless.store.writes, keyless.store.removes], [0, 0, 0])
  assert.equal(keyless.session.reorderable(), true)
})

test('a move saves once and reports once; a move that changes nothing does neither', () => {
  const { store, reports, session } = make()
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(session.open({}), true)
  assert.equal(session.moveRow(4, 1), true)
  assert.deepEqual(JSON.parse(store.data[KEY]), ['A', 'D', 'B', 'C', 'E'])
  assert.deepEqual([store.writes, reports.length], [1, 1])
  assert.deepEqual(reports[0], ['A', 'D', 'B', 'C', 'E'])
  assert.equal(session.moveRow(1, 1), false)
  assert.equal(session.moveRow(0, 2), false, 'a locked row does not move')
  assert.equal(session.moveRow(3, 4), false, 'the divider does not move')
  assert.deepEqual([store.writes, store.removes, reports.length], [1, 0, 1])
})

test('the app order is stored as nothing: a move back removes the text and still reports', () => {
  const { store, reports, session } = make()
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  session.open({})
  session.moveRow(4, 1)
  session.moveRow(1, 4)
  assert.equal(KEY in store.data, false)
  assert.deepEqual([store.writes, store.removes, reports.length], [1, 1, 2])
  assert.deepEqual(reports[1], ['A', 'B', 'C', 'D', 'E'])
})

test('the new order shows after the sheet is gone, and the finishing step runs once', () => {
  const { finished, session } = make()
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(session.open({}), true)
  assert.equal(session.open({}), false, 'a second request is ignored')
  session.moveRow(4, 1)
  assert.deepEqual(ids(session.shown()), ['A', 'B', 'C', 'D', 'E'], 'the bar is untouched while the sheet is up')
  assert.deepEqual(ids(session.finish('done')), ['A', 'D', 'B', 'C', 'E'])
  assert.equal(session.finish('swipe'), null, 'the second way out finds nothing to finish')
  assert.deepEqual(finished, ['done'])
  assert.equal(session.open({}), true, 'it opens again after it is gone')
})

test('nothing opens while a card or a dialog is up', () => {
  const { session } = make()
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(session.open({ blocked: true }), false)
  assert.equal(session.isOpen(), false)
  assert.equal(session.open({}), true)
})

test('tabs set again while the sheet is up close it and show the stored order at once; each tab keeps its own data', () => {
  const { store, finished, session } = make()
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  session.open({})
  session.moveRow(4, 1)
  const again = tabs('A', 'B', 'C', 'D', 'E').map((t) => Object.assign({}, t, { title: `New ${t.identifier}`, badge: t.identifier === 'D' ? '3' : '' }))
  const shown = session.setTabs(again, 3)
  assert.deepEqual(ids(shown), ['A', 'D', 'B', 'C', 'E'], 'the stored order is applied to the new tabs at once')
  assert.equal(session.isOpen(), false, 'the sheet is closed')
  assert.deepEqual(finished, ['tabsSet'], 'the finishing step ran once')
  assert.equal(session.finish('done'), null, 'a later way out finds nothing to finish')
  const moved = shown.find((t) => t.identifier === 'D')
  assert.deepEqual([moved.title, moved.badge], ['New D', '3'], 'the tab keeps its own title and badge')
  session.open({})
  const replaced = session.setTabs(tabs('A', 'B', 'C', 'D', 'F'), 3)
  assert.deepEqual(ids(replaced), ['A', 'D', 'B', 'C', 'F'], 'a replaced tab: the saved order applies to the tabs that remain, the new one goes last')
  assert.deepEqual(finished, ['tabsSet', 'tabsSet'])
  assert.ok(store.data[KEY])
})

test('with no key the order the sheet reported is dropped when the tabs are set again, and nothing applies it again', () => {
  const { reports, session } = make({}, { key: '' })
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  session.open({})
  session.moveRow(4, 1)
  assert.equal(reports.length, 1)
  assert.deepEqual(ids(session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)), ['A', 'B', 'C', 'D', 'E'])
  assert.equal(session.isOpen(), false)
})

test('reset clears the storage, shows the app order, and reports only a change; with the sheet up it applies after', () => {
  const { store, reports, session } = make({ [KEY]: JSON.stringify(['A', 'E', 'B', 'C', 'D']) })
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.deepEqual(ids(session.shown()), ['A', 'E', 'B', 'C', 'D'])
  assert.equal(session.reset(), true)
  assert.equal(KEY in store.data, false)
  assert.deepEqual(ids(session.shown()), ['A', 'B', 'C', 'D', 'E'])
  assert.equal(reports.length, 1)
  assert.equal(session.reset(), false)
  assert.equal(reports.length, 1, 'nothing changed: nothing is reported')
  session.open({})
  session.moveRow(4, 1)
  session.reset()
  assert.deepEqual(ids(session.shown()), ['A', 'B', 'C', 'D', 'E'])
  assert.deepEqual(ids(session.finish('done')), ['A', 'B', 'C', 'D', 'E'])
})

test('with no key only the bar holds the order: tabs set again show the app order', () => {
  const { store, reports, session } = make({}, { key: '' })
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  session.open({})
  session.moveRow(4, 1)
  assert.deepEqual(ids(session.finish('done')), ['A', 'D', 'B', 'C', 'E'])
  assert.deepEqual(ids(session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)), ['A', 'B', 'C', 'D', 'E'], 'nothing applies the dropped order again')
  assert.deepEqual([store.reads, store.writes, store.removes, reports.length], [0, 0, 0, 1])
})

test('a reset with the sheet up reports at once and the bar shows the app order only after the sheet is gone', () => {
  const { store, reports, session } = make({ [KEY]: JSON.stringify(['A', 'E', 'B', 'C', 'D']) })
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  session.open({})
  assert.equal(session.reset(), true)
  assert.equal(KEY in store.data, false)
  assert.deepEqual(reports, [['A', 'B', 'C', 'D', 'E']])
  assert.deepEqual(ids(session.shown()), ['A', 'E', 'B', 'C', 'D'], 'the bar still shows the stored order while the sheet is up')
  assert.deepEqual(ids(session.finish('done')), ['A', 'B', 'C', 'D', 'E'])
})

test('reset reports when a saved order existed, even if the bar already shows the app order; with nothing saved and nothing changed it reports nothing', () => {
  const stale = make({ [KEY]: JSON.stringify(['A', 'B', 'C', 'D', 'E']) })
  stale.session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(stale.session.reset(), true)
  assert.equal(KEY in stale.store.data, false)
  assert.equal(stale.reports.length, 1)
  const none = make()
  none.session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(none.session.reset(), false)
  assert.equal(none.reports.length, 0)
})

test('the selection follows the identity: a folded selected tab moved into the bar never shows another page', () => {
  const { session } = make()
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(session.selectedPosition('D'), 3)
  session.open({})
  session.moveRow(4, 1)
  assert.equal(session.selectedPosition('D'), 3, 'while the sheet is up the bar and the page stay')
  session.finish('done')
  assert.equal(session.selectedPosition('D'), 1)
  assert.equal(session.selectedPosition('Z'), -1, 'a tab that is gone selects nothing')
})

test('refresh replaces the data of the tabs and moves nothing: the sheet stays up and the order stays', () => {
  const { finished, session } = make()
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  session.open({})
  session.moveRow(4, 1)
  const again = tabs('A', 'B', 'C', 'D', 'E').map((t) => Object.assign({}, t, { title: `New ${t.identifier}` }))
  assert.deepEqual(ids(session.refresh(again)), ['A', 'B', 'C', 'D', 'E'], 'the bar keeps its order while the sheet is up')
  assert.equal(session.isOpen(), true)
  assert.deepEqual(finished, [])
  assert.deepEqual(session.listTabs().map((t) => [t.identifier, t.title]), [['A', 'New A'], ['D', 'New D'], ['B', 'New B'], ['C', 'New C'], ['E', 'New E']])
  assert.deepEqual(ids(session.finish('done')), ['A', 'D', 'B', 'C', 'E'])
})

test('the list shows the order being edited, the bar the order it has; Restore shows only while the order differs', () => {
  const { session } = make()
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(session.canRestore(), false)
  session.open({})
  assert.equal(session.canRestore(), false)
  session.moveRow(4, 1)
  assert.deepEqual(ids(session.listTabs()), ['A', 'D', 'B', 'C', 'E'])
  assert.deepEqual(ids(session.shown()), ['A', 'B', 'C', 'D', 'E'])
  assert.equal(session.canRestore(), true)
  session.moveRow(1, 4)
  assert.equal(session.canRestore(), false, 'back to the app order')
  assert.equal(session.slotCount(), 3)
  const plain = make({}, { enabled: false })
  plain.session.setTabs(tabs('A', 'B', 'C'), 1)
  assert.equal(plain.session.canRestore(), false)
  assert.deepEqual(ids(plain.session.listTabs()), ['A', 'B', 'C'])
})

// [EN] Tabs set again with no tab folding: the stored order stays in storage, unused, and the bar shows the app's order (no "More", no sheet to restore from).
// [CN] 再次设置 Tab 且没有 Tab 折叠：保存的顺序留在存储中，不被使用，栏显示 App 的顺序（没有「More」，也就没有可以还原的面板）。
test('no tab folds: the saved order stays in storage and is not applied, whether the sheet was up or not, and comes back when a tab folds again', () => {
  const saved = { [KEY]: JSON.stringify(['A', 'D', 'B', 'C', 'E']) }
  const closed = make(saved)
  assert.deepEqual(ids(closed.session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)), ['A', 'D', 'B', 'C', 'E'])
  assert.deepEqual(ids(closed.session.setTabs(tabs('A', 'B', 'C', 'D'), 4)), ['A', 'B', 'C', 'D'], 'four tabs, four slots')
  assert.equal(closed.store.data[KEY], saved[KEY], 'the text stays')
  assert.deepEqual(ids(closed.session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)), ['A', 'D', 'B', 'C', 'E'], 'a tab folds again: the saved order is back')
  const wide = make({ [KEY]: JSON.stringify(['A', 'D', 'B', 'C', 'E', 'F']) })
  assert.deepEqual(ids(wide.session.setTabs(tabs('A', 'B', 'C', 'D', 'E', 'F'), 3)), ['A', 'D', 'B', 'C', 'E', 'F'])
  assert.deepEqual(ids(wide.session.setTabs(tabs('A', 'B', 'C', 'D', 'E', 'F'), 6)), ['A', 'B', 'C', 'D', 'E', 'F'], 'the bar got wider: nothing folds')
  const open = make(saved)
  open.session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  open.session.open({})
  assert.deepEqual(ids(open.session.setTabs(tabs('A', 'B', 'C', 'D'), 4)), ['A', 'B', 'C', 'D'], 'also when the sheet was up')
  assert.deepEqual(open.finished, ['tabsSet'])
  assert.equal(open.store.data[KEY], saved[KEY])
})

test('tabs set again while the sheet is up close it, also when the new tabs are a plain list', () => {
  const cases = [
    ['reordering off', tabs('A', 'B', 'C', 'D', 'E'), { enabled: false }],
    ['a repeated identifier', tabs('A', 'B', 'B', 'D', 'E'), {}],
    ['a missing identifier', [{ identifier: 'A' }, { identifier: 'B' }, { identifier: '' }, { identifier: 'D' }, { identifier: 'E' }], {}],
  ]
  for (const [name, second, extra] of cases) {
    const { session, finished } = make({}, extra)
    session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
    assert.equal(session.open({}), true, name)
    session.setTabs(second, 3)
    assert.equal(session.isOpen(), false, `${name}: closed`)
    assert.deepEqual(finished, ['tabsSet'], `${name}: one finishing step`)
    assert.equal(session.open({}), true, `${name}: it opens again`)
  }
  const { session, finished } = make({})
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  session.open({})
  session.setTabs(tabs('A', 'B', 'C', 'D', 'F'), 3)
  assert.deepEqual([session.isOpen(), finished], [false, ['tabsSet']], 'control: eligible tabs close it once')
})

test('a plain sheet opens, moves nothing, finishes once and touches no storage', () => {
  const { store, session, finished } = make({ [KEY]: JSON.stringify(['A', 'C', 'B', 'D', 'E']) }, { enabled: false })
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(session.open({}), true)
  assert.equal(session.moveRow(4, 1), false)
  assert.deepEqual(ids(session.finish('done')), ['A', 'B', 'C', 'D', 'E'])
  assert.deepEqual(finished, ['done'])
  assert.deepEqual([store.reads, store.writes, store.removes], [0, 0, 0])
})

test('reset clears the saved text whatever the switch and the identifiers are; it reports only for a saved order that existed', () => {
  const saved = JSON.stringify(['A', 'C', 'B', 'D', 'E'])
  const off = make({ [KEY]: saved }, { enabled: false })
  off.session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(off.session.reset(), true, 'reordering off: a saved order existed')
  assert.equal(KEY in off.store.data, false, 'the text is gone')
  assert.equal(off.reports.length, 1)
  const later = make(off.store.data)
  assert.deepEqual(ids(later.session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)), ['A', 'B', 'C', 'D', 'E'], 'reordering on again: nothing comes back')
  const unnamed = make({ [KEY]: saved })
  unnamed.session.setTabs(tabs('A', 'B', 'C', 'D', 'D'), 3)
  assert.equal(unnamed.session.reset(), false, 'identifiers that are not eligible: nothing to report')
  assert.equal(KEY in unnamed.store.data, false, 'but the text is cleared')
  assert.deepEqual(unnamed.reports, [])
  assert.equal(unnamed.finished.length, 0)
})

test('text that is no saved order is cleared by reset without a report; a store that answers null for a missing key reports nothing', () => {
  for (const text of ['garbage', '{"a":1}', '']) {
    const { store, session, reports } = make({ [KEY]: text })
    session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
    assert.equal(session.reset(), false, JSON.stringify(text))
    assert.deepEqual(reports, [])
    assert.equal(KEY in store.data, false)
  }
  const nulls = { get: () => null, set() {}, remove() {} }
  const { session, reports } = make({}, { storage: nulls })
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(session.reset(), false)
  assert.deepEqual(reports, [])
})

test('a stored order survives opening and closing the sheet: the list opens in the bar order, nothing is written', () => {
  const saved = JSON.stringify(['A', 'D', 'B', 'C', 'E'])
  const { store, session } = make({ [KEY]: saved })
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(session.open({}), true)
  assert.deepEqual(ids(session.listTabs()), ['A', 'D', 'B', 'C', 'E'])
  assert.deepEqual(ids(session.finish('done')), ['A', 'D', 'B', 'C', 'E'])
  assert.deepEqual([store.writes, store.removes, store.data[KEY]], [0, 0, saved])
})

test('the first tab stays first when the order is read, and the locked count is 1 by default', () => {
  const store = fakeStore({ [KEY]: JSON.stringify(['C', 'A', 'B', 'D', 'E']) })
  const session = createOrderSession({ storage: store, key: KEY })
  assert.deepEqual(ids(session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)), ['A', 'C', 'B', 'D', 'E'])
  session.open({})
  assert.deepEqual(ids(session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)), ['A', 'C', 'B', 'D', 'E'])
  session.open({})
  assert.equal(session.moveRow(0, 2), false, 'the first row is locked')
})

test('with an empty key reset reports a bar that showed another order, and a second reset reports nothing; no storage is used', () => {
  const { store, session, reports } = make({}, { key: '' })
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  session.open({})
  session.moveRow(4, 1)
  session.finish('done')
  assert.equal(session.reset(), true)
  assert.equal(reports.length, 2)
  assert.deepEqual(ids(session.shown()), ['A', 'B', 'C', 'D', 'E'])
  assert.equal(session.reset(), false)
  assert.equal(reports.length, 2)
  assert.deepEqual([store.reads, store.writes, store.removes], [0, 0, 0])
})

test('with no key a reorder that reached the bar is dropped when the tabs are set again, whatever the slots', () => {
  const { session } = make({}, { key: '' })
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  session.open({})
  session.moveRow(4, 1)
  session.finish('done')
  assert.deepEqual(ids(session.shown()), ['A', 'D', 'B', 'C', 'E'])
  session.open({})
  assert.deepEqual(ids(session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)), ['A', 'B', 'C', 'D', 'E'])
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 1)
  session.open({})
  assert.equal(session.moveRow(3, 2), true, 'one slot: the divider is after row 1, so row 3 is a folded tab')
})

test('a move needs the sheet up and cannot land on the divider; without a storage the order is still kept and reported', () => {
  const { store, session } = make({})
  session.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  assert.equal(session.moveRow(4, 1), false, 'the sheet is closed')
  assert.deepEqual([store.writes, store.removes], [0, 0])
  session.open({})
  assert.equal(session.moveRow(4, 3), false, 'a drop on the divider')
  const reports = []
  const bare = createOrderSession({ key: KEY, onReorder: (list) => reports.push(list) })
  bare.setTabs(tabs('A', 'B', 'C', 'D', 'E'), 3)
  bare.open({})
  assert.equal(bare.moveRow(4, 1), true)
  assert.deepEqual(reports, [['A', 'D', 'B', 'C', 'E']])
})

test('a reset before the bar has tabs clears the saved text and reports nothing', () => {
  const { store, session, reports } = make({ [KEY]: JSON.stringify(['A', 'C', 'B']) })
  session.setTabs([], 0)
  assert.equal(session.reset(), false)
  assert.deepEqual(reports, [])
  assert.equal(store.get(KEY), undefined)
})
