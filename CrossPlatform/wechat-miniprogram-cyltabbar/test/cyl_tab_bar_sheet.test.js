/**
 * [EN] The bar owns the More sheet (docs/More-Sheet.md; the sheet ran in the WeChat DevTools simulator, unverified on a device): a tap on "More"
 *      opens it, selects nothing and sends no event; a tap that reaches the bar while it is up only closes it (test/cyl_tab_bar_sheet_tap.test.js); nothing opens while a card is up or a choice settles; the slots come from the installed
 *      "More". The order of the sheet applies to the bar only after the sheet is gone; the finishing step runs once for every way out (Done, the veil or the back gesture,
 *      a chosen row, removal by the library, the tabs set again, a hidden bar, a resize, a route change, the page going away, the bar detaching). A chosen row closes the
 *      sheet first and then selects by the path of a folded tab (login check, `select` event); the current tab's row only dismisses. A selected folded tab that moves
 *      keeps its selection by identifier and no other page is shown while the order is rebuilt. Nothing here ran in DevTools or on a device. Run: `npm test`.
 * [CN] TabBar 持有 More 面板（docs/More-Sheet.md；面板已在微信开发者工具模拟器中运行，尚未在真机上验证）：点击「More」打开它，不选中任何项，不发出事件；
 *      面板打开期间到达 TabBar 的点击只会关闭它（test/cyl_tab_bar_sheet_tap.test.js）；卡片打开或选择尚未完成时不会打开；栏位数来自已安装的「More」。面板的顺序只在面板消失之后才应用到 TabBar；每种结束方式（完成、遮罩或返回手势、选择某一行、
 *      库移除、Tab 被再次设置、隐藏的 TabBar、尺寸变化、路由变化、页面离开、TabBar 卸载）都只执行一次收尾步骤。选择某一行时先关闭面板，再按折叠 Tab 的路径选中（登录检查、`select` 事件）；
 *      当前 Tab 的那一行只关闭面板。被选中的折叠 Tab 移动后按标识保持选中，重建顺序期间不会显示另一个页面。这里没有任何内容在开发者工具或真机上运行。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { DIR, cylLoad, cylMount, configuration, bar, shape, tap, moreKey, moreSlot } = require('./helpers/cyl_bar_harness')
const wxml = require('./helpers/wxml')
const { wireSheet } = require('./helpers/cyl_sheet_wiring')

const names = (b) => b.events.map((event) => event.name)
// [EN] The events of a selection (the `reorder` event is not one). [CN] 与选中有关的事件（`reorder` 事件不算）。
const selection = (b) => names(b).filter((name) => name !== 'reorder')
const openSheet = (b) => tap(b, moreKey(b))
const sheetItems = (b) => b.data.cylSheetItems.map((item) => item.identifier)
const done = (b) => b.cylOnSheetClose({ detail: { route: 'done' } })
// [EN] A bar that counts the finishing step. [CN] 统计收尾步骤次数的 TabBar。
function counted(b) {
  const counter = { finished: 0 }
  const original = b.cylOnSheetFinished
  b.cylOnSheetFinished = function () { counter.finished += 1; return original.apply(this, arguments) }
  return counter
}

test('a tap on More opens the sheet: nothing selected, no event, More looks selected, the slots of the installed More', () => {
  const b = bar(5, {})
  assert.deepEqual(shape(b), ['t0', 't1', '+', 't2', 'more'])
  openSheet(b)
  assert.equal(b.data.cylSheetOpen, true)
  assert.deepEqual(b.events, [], 'no select, reselect or plustap')
  assert.equal(b.data.selectedIdentifier, 't0')
  assert.equal(b.data.cylSlots.find((slot) => slot.key === 't0').selected, true, 'the current tab stays the selected one')
  assert.deepEqual([moreSlot(b).selected, moreSlot(b).looksSelected, moreSlot(b).expanded], [false, true, true], 'More looks selected, nothing is')
  assert.deepEqual(sheetItems(b), ['t0', 't1', 't2', 't3', 't4'], 'the tabs of the bar, then the folded ones')
  assert.equal(b.data.cylSheetSlots, 3, 'three slots of the bar')
  assert.equal(b.data.cylSheetReorderable, true)
  assert.equal(b.data.cylSheetCanRestore, false, 'the app order is on the bar')
})

test('nothing opens while a card is up or a choice settles; a tap on More with a card up closes the card only', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = bar(5, {})
  b.cylToggleMore()
  assert.equal(b.data.cylMoreOpen, true)
  b.cylOpenSheet()
  assert.equal(b.data.cylSheetOpen, false, 'a request while the card is up')
  tap(b, moreKey(b))
  assert.deepEqual([b.data.cylMoreOpen, b.data.cylSheetOpen], [false, false], 'the tap on More closed the card and opened no sheet')
  b.cylCardChoice = { key: 't3' }
  b.cylOpenSheet()
  assert.equal(b.data.cylSheetOpen, false, 'a choice that settles')
  b.cylCardChoice = null
  b.cylOpenSheet()
  assert.equal(b.data.cylSheetOpen, true)
})

test('a bar with no More opens no sheet', () => {
  const b = bar(4, null)
  assert.equal(b.data.cylSlots.some((slot) => slot.isMore), false)
  b.cylOpenSheet()
  assert.equal(b.data.cylSheetOpen, false)
})

test('no long press starts while the sheet is up', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = bar(5, {})
  openSheet(b)
  b.cylOnTouchStart({ currentTarget: { dataset: { key: 't1' } } })
  t.mock.timers.tick(600)
  b.cylOnTouchEnd()
  assert.deepEqual([names(b), b.data.cylMoreOpen, b.data.cylPressOpen], [[], false, false])
})

test('the order of the sheet applies to the bar after the sheet is gone, and the selected tab stays', () => {
  const b = bar(5, {})
  openSheet(b)
  b.cylOnSheetReorder({ detail: { from: 1, to: 4 } })
  assert.deepEqual(sheetItems(b), ['t0', 't2', 't3', 't1', 't4'])
  assert.equal(b.data.cylSheetCanRestore, true)
  assert.deepEqual(shape(b), ['t0', 't1', '+', 't2', 'more'], 'the bar does not move under the sheet')
  done(b)
  assert.equal(b.data.cylSheetOpen, false)
  assert.deepEqual(shape(b), ['t0', 't2', '+', 't3', 'more'])
  assert.deepEqual(selection(b), [], 'a reorder selects and reselects nothing')
  assert.deepEqual(names(b), ['reorder'], 'and reports itself once')
  assert.equal(b.data.selectedIdentifier, 't0')
  openSheet(b)
  b.cylOnSheetRestore()
  assert.equal(b.data.cylSheetCanRestore, false)
  done(b)
  assert.deepEqual(shape(b), ['t0', 't1', '+', 't2', 'more'], 'the app order again')
})

test('the finishing step runs once for every way out', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const ways = {
    done: (b) => done(b),
    'swipe down and the back gesture': (b) => b.cylOnSheetClose({ detail: { route: 'dismiss' } }),
    'a chosen row': (b) => b.cylOnSheetClose({ detail: { route: 'choose' } }),
    'the library removes it': (b) => b.cylCloseMore(),
    'a hidden bar': (b) => b.setData({ tabBarHidden: true }),
    'tabs set again': (b) => b.setData({ configuration: configuration(5, {}) }),
    'tabs set again without More': (b) => b.setData({ configuration: configuration(4, null) }),
    'a window resize': (b) => cylLoad().pageLifetimes.resize.call(b, { windowWidth: 844, windowHeight: 390 }),
    'the page hides': (b) => cylLoad().pageLifetimes.hide.call(b),
    'the page shows again': (b) => cylLoad().pageLifetimes.show.call(b),
  }
  for (const [name, leave] of Object.entries(ways)) {
    const b = bar(5, {})
    const counter = counted(b)
    openSheet(b)
    b.cylOnSheetReorder({ detail: { from: 1, to: 4 } })
    leave(b)
    assert.equal(b.data.cylSheetOpen, false, `${name}: gone`)
    assert.equal(counter.finished, 1, `${name}: finished once`)
    // [EN] A second way out finds nothing. [CN] 第二种结束方式什么也找不到。
    b.cylOnSheetClose({ detail: { route: 'done' } })
    b.cylCloseMore()
    assert.equal(counter.finished, 1, `${name}: a second way out does not finish again`)
  }
  const detaching = cylLoad()
  const b = cylMount(detaching, configuration(5, {}))
  const counter = counted(b)
  openSheet(b)
  detaching.lifetimes.detached.call(b)
  assert.equal(counter.finished, 1, 'the bar detaches: finished once')
})

test('a sheet that was up when the app sets the tabs again goes, and the order it had is the saved one the new tabs show', () => {
  const b = bar(5, {})
  openSheet(b)
  b.cylOnSheetReorder({ detail: { from: 1, to: 4 } })
  b.setData({ configuration: configuration(5, {}) })
  assert.equal(b.data.cylSheetOpen, false)
  assert.deepEqual(shape(b), ['t0', 't2', '+', 't3', 'more'], 'the order of the sheet was saved when it went')
})

test('a render that only refreshes data (a badge, a selection by the app) keeps the sheet and its order', () => {
  const b = bar(5, {})
  openSheet(b)
  b.cylOnSheetReorder({ detail: { from: 1, to: 4 } })
  b.cylShowBadgeValue('t4', '3')
  assert.equal(b.data.cylSheetOpen, true)
  assert.deepEqual(sheetItems(b), ['t0', 't2', 't3', 't1', 't4'])
  assert.equal(b.data.cylSheetItems.find((item) => item.identifier === 't4').showsDot, true, 'the sheet shows the new badge')
  assert.deepEqual([moreSlot(b).looksSelected, moreSlot(b).expanded], [true, true], 'More still looks selected after that render')
})

test('a chosen row closes the sheet first and then selects by the path of a folded tab', () => {
  const b = bar(5, {})
  const seen = []
  const trigger = b.triggerEvent
  b.triggerEvent = (name, detail) => { seen.push([name, b.data.cylSheetOpen]); trigger.call(b, name, detail) }
  openSheet(b)
  b.cylOnSheetClose({ detail: { route: 'choose' } })
  b.cylOnSheetChoose({ detail: { identifier: 't4' } })
  assert.deepEqual(seen, [['select', false]], 'the sheet is gone when `select` is sent')
  const select = b.events.find((event) => event.name === 'select')
  assert.deepEqual([select.detail.identifier, select.detail.pageIdentifier, select.detail.isPlusButton, select.detail.index], ['t4', 'p4', false, 5])
  assert.equal(b.data.selectedIdentifier, 't4')
  assert.equal(moreSlot(b).selected, true, 'More shows the folded tab as selected')
})

test('a chosen row of a folded tab that needs login asks for it and selects nothing', () => {
  const b = bar(5, {}, { loggedIn: false }, { CYLTabBarControllerLoginRequiredTabBarItemIdentifiers: 't3' })
  openSheet(b)
  b.cylOnSheetClose({ detail: { route: 'choose' } })
  b.cylOnSheetChoose({ detail: { identifier: 't3' } })
  assert.deepEqual(names(b), ['loginrequired'])
  assert.equal(b.data.selectedIdentifier, 't0')
})

test('the row of the current tab only dismisses: no select, no reselect', () => {
  const b = bar(5, {})
  tap(b, 't1')
  b.events.length = 0
  openSheet(b)
  b.cylOnSheetClose({ detail: { route: 'choose' } })
  b.cylOnSheetChoose({ detail: { identifier: 't1' } })
  assert.deepEqual(b.events, [])
  assert.equal(b.data.cylSheetOpen, false)
  assert.equal(b.data.selectedIdentifier, 't1')
})

test('a row that is not a tab of the bar selects nothing', () => {
  const b = bar(5, {})
  openSheet(b)
  b.cylOnSheetClose({ detail: { route: 'choose' } })
  b.cylOnSheetChoose({ detail: { identifier: 'nope' } })
  b.cylOnSheetChoose({ detail: {} })
  b.cylOnSheetChoose({})
  assert.deepEqual(b.events, [])
})

test('a selected folded tab that moves into the bar keeps its selection by identifier, and no other page is shown while the order is rebuilt', () => {
  const b = bar(5, {})
  tap(b, 't0')
  b.cylOnTap({ type: 'tap', synthetic: true, currentTarget: { dataset: { key: 't3' } } })
  assert.equal(b.data.selectedIdentifier, 't3')
  assert.equal(moreSlot(b).selected, true, 't3 is folded: More shows it')
  b.events.length = 0
  // [EN] Every write of the bar while the sheet is moved and closed: the selection never names another tab. [CN] 面板移动并关闭期间 TabBar 的每次写入：选中项从不指向另一个 Tab。
  const writes = []
  const setData = b.setData
  b.setData = function (patch, callback) {
    setData.call(this, patch, callback)
    writes.push([this.data.selectedIdentifier, this.data.cylSlots.filter((slot) => slot.selected).map((slot) => slot.key).join()])
  }
  openSheet(b)
  assert.deepEqual(sheetItems(b), ['t0', 't1', 't2', 't3', 't4'])
  b.cylOnSheetReorder({ detail: { from: 4, to: 1 } })
  assert.deepEqual(sheetItems(b), ['t0', 't3', 't1', 't2', 't4'])
  done(b)
  assert.deepEqual(shape(b), ['t0', 't3', '+', 't1', 'more'])
  assert.equal(b.data.selectedIdentifier, 't3')
  assert.equal(b.data.selectedIndex, 1, 'the mirror follows t3 to its new place (t0, t3, plus, ...)')
  b.setData({ selectedIndex: b.data.selectedIndex })
  assert.equal(b.data.selectedIdentifier, 't3', 'the mirror given back as the property keeps t3 selected')
  assert.equal(b.data.cylSlots.find((slot) => slot.key === 't3').selected, true, 'the slot t3 now in the bar is the selected one')
  assert.equal(moreSlot(b).selected, false, 'and More no longer holds the selection')
  assert.deepEqual(selection(b), [], 'no select, reselect or other event for a moved selection')
  assert.equal(writes.every(([identifier]) => identifier === 't3'), true, 'no write named another tab')
  assert.equal(writes.every(([, selected]) => selected === 't3' || selected === moreKey(b)), true, 'no write selected another slot than t3 or the More that holds it')
  // [EN] The other way: a selected tab of the bar that is moved into the fold is held by More. [CN] 反过来：栏上被选中的 Tab 移入折叠区后由「More」持有。
  openSheet(b)
  b.cylOnSheetReorder({ detail: { from: 1, to: 4 } })
  done(b)
  assert.equal(b.data.selectedIdentifier, 't3')
  assert.equal(b.data.selectedIndex, 4, 'back in the fold: the place it has unfolded (t0, t1, plus, t2, t3)')
  b.setData({ selectedIndex: b.data.selectedIndex })
  assert.equal(b.data.selectedIdentifier, 't3')
  assert.equal(moreSlot(b).selected, true)
  assert.deepEqual(selection(b), [])
})

// [EN] The real sheet component on the bar's own template: its events arrive in the order it sends them. [CN] 真实的面板组件接在 TabBar 自己的模板上：事件按组件发出的顺序到达。
test('the real sheet: a tap on a folded row closes it first and then selects that tab, once', () => {
  const b = bar(5, {})
  const { sheet } = wireSheet(b)
  const seen = []
  const trigger = b.triggerEvent
  b.triggerEvent = (name, detail) => { seen.push([name, b.data.cylSheetOpen]); trigger.call(b, name, detail) }
  openSheet(b)
  assert.equal(sheet.data.open, true, 'the template opens the component')
  assert.deepEqual(sheet.data.list.map((row) => row.id), ['t0', 't1', 't2', '', 't3', 't4'], 'the divider is a row of the component')
  sheet.cylRowTap({ currentTarget: { dataset: { index: 5 } }, touches: [{ clientY: 0 }] })
  assert.deepEqual(seen, [['select', false]])
  assert.deepEqual([b.data.selectedIdentifier, b.data.selectedIndex], ['t4', 5])
  assert.equal(sheet.data.open, false)
})

test('the real sheet: a grip drop moves the row the component shows, and Done applies it to the bar', () => {
  const b = bar(5, {})
  const { sheet } = wireSheet(b)
  openSheet(b)
  const at = (index) => ({ currentTarget: { dataset: { index } }, touches: [{ identifier: 1, clientY: 0 }], changedTouches: [{ identifier: 1, clientY: 0 }] })
  sheet.cylGripStart(at(4))
  sheet.cylGripMove({ touches: [{ identifier: 1, clientY: -100 }] })
  sheet.cylGripEnd({ changedTouches: [{ identifier: 1, clientY: -100 }] })
  assert.deepEqual(sheet.events.map((event) => event.name), ['reorder'])
  assert.deepEqual(sheetItems(b), ['t0', 't1', 't3', 't2', 't4'])
  assert.deepEqual(sheet.data.list.map((row) => row.id), ['t0', 't1', 't3', '', 't2', 't4'], 'the component and the bar hold the same order')
  assert.deepEqual(shape(b), ['t0', 't1', '+', 't2', 'more'], 'the bar waits for the sheet to go')
  sheet.cylDone()
  assert.deepEqual([b.data.cylSheetOpen, sheet.data.open], [false, false])
  assert.deepEqual(shape(b), ['t0', 't1', '+', 't3', 'more'])
  assert.deepEqual(selection(b), [], 'no select, reselect or other event for a reorder')
})

test('the template: the sheet is a sibling of the bar and the card, with the five bindings and the open expression', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const sheet = wxml.find(tree, (node) => node.tag === 'cyl-more-sheet')
  assert.ok(sheet, 'the bar draws a cyl-more-sheet')
  assert.equal(sheet.attrs.open, '{{cylSheetOpen && !tabBarHidden}}')
  assert.equal(sheet.attrs.items, '{{cylSheetItems}}')
  assert.equal(sheet.attrs.slots, '{{cylSheetSlots}}')
  assert.equal(sheet.attrs.reorderable, '{{cylSheetReorderable}}')
  assert.equal(sheet.attrs['can-restore'], '{{cylSheetCanRestore}}')
  assert.equal(sheet.attrs.strings, '{{cylSheetStrings}}')
  assert.equal(sheet.attrs['bind:close'], 'cylOnSheetClose')
  assert.equal(sheet.attrs['bind:choose'], 'cylOnSheetChoose')
  assert.equal(sheet.attrs['bind:reorder'], 'cylOnSheetReorder')
  assert.equal(sheet.attrs['bind:restore'], 'cylOnSheetRestore')
  const json = JSON.parse(fs.readFileSync(path.join(DIR, 'index.json'), 'utf8'))
  assert.equal(json.usingComponents['cyl-more-sheet'], '../cyl-more-sheet/index')
})

// [EN] The row of the current tab is selected for a screen reader (docs/More-Sheet.md, Accessibility): the bar hands the sheet which tab is selected, and the sheet follows a selection made while it is up (the app selects through the property or `cylSelectIdentifier`); tabs set again end the sheet, and the next one starts from the new selection.
// [CN] 当前 Tab 的行对读屏是「已选中」（docs/More-Sheet.md，Accessibility）：TabBar 告诉面板哪个 Tab 被选中，面板跟随它打开期间发生的选中（App 通过属性或 `cylSelectIdentifier` 选中）；Tab 被再次设置会结束面板，下一次从新的选中项开始。
const selectedRows = (b) => b.data.cylSheetItems.filter((item) => item.selected).map((item) => item.identifier)

test('the sheet marks the row of the selected tab, and follows a selection made while it is up', () => {
  const b = bar(5, {})
  openSheet(b)
  assert.deepEqual(selectedRows(b), ['t0'], 'only the current tab')
  b.setData({ selectedIdentifier: 't3' })
  assert.deepEqual(selectedRows(b), ['t3'], 'the app selects a folded tab while the sheet is up')
  assert.equal(b.data.cylSheetOpen, true, 'the sheet stays')
  b.cylSelectIdentifier('t1')
  assert.deepEqual(selectedRows(b), ['t1'], 'cylSelectIdentifier too')
  b.cylFollowSelection(b.cylModel.context || '', 't2')
  assert.deepEqual(selectedRows(b), ['t2'], 'a tap on another bar of the context, followed by this one without a render')
  b.cylSelectIdentifier('t1')
  b.cylOnSheetReorder({ detail: { from: 4, to: 1 } })
  assert.deepEqual(selectedRows(b), ['t1'], 'a move keeps the mark on the same tab')
  done(b)
  assert.deepEqual(b.data.cylSheetItems, [], 'nothing is kept when the sheet is gone')
})

test('tabs set again end the sheet; the next sheet marks the row of the selection of the new tabs', () => {
  const b = bar(5, {})
  openSheet(b)
  b.setData({ configuration: configuration(7, {}) })
  assert.equal(b.data.cylSheetOpen, false)
  b.setData({ selectedIdentifier: 't4' })
  openSheet(b)
  assert.deepEqual(selectedRows(b), ['t4'])
  assert.equal(b.data.cylSheetItems.length, 7)
})

test('the real sheet component draws aria-selected on the row of the selected tab only', () => {
  const b = bar(5, {})
  const { sheet } = wireSheet(b)
  openSheet(b)
  assert.deepEqual(sheet.data.list.filter((row) => row.selected).map((row) => row.id), ['t0'])
  b.setData({ selectedIdentifier: 't2' })
  assert.deepEqual(sheet.data.list.filter((row) => row.selected).map((row) => row.id), ['t2'], 'the sheet component follows')
  const source = fs.readFileSync(path.join(DIR, '..', 'cyl-more-sheet', 'index.wxml'), 'utf8')
  assert.match(source, /data-role="row"[^>]*aria-role="button" aria-selected="\{\{item\.selected\}\}"/, 'the row says it is selected as the bar\'s items and the card\'s rows do')
})

// [EN] The app may remove the bar inside its `reorder` handler: the bar then writes nothing more. [CN] App 可能在 `reorder` 处理中移除 TabBar：之后 TabBar 不再写任何数据。
test('a bar removed inside its reorder handler writes nothing after it', () => {
  const run = (act) => {
    const definition = cylLoad()
    const b = cylMount(definition, configuration(5, {}))
    openSheet(b)
    b.cylOnSheetReorder({ detail: { from: 4, to: 1 } })
    let late = null
    const trigger = b.triggerEvent
    b.triggerEvent = (name, detail) => {
      trigger.call(b, name, detail)
      if (name === 'reorder' && !late) {
        definition.lifetimes.detached.call(b)
        late = []
        b.setData = (patch) => late.push(Object.keys(patch))
      }
    }
    act(b)
    assert.deepEqual(late, [])
  }
  run((b) => b.cylOnSheetReorder({ detail: { from: 1, to: 4 } }))
  run((b) => b.cylOnSheetRestore())
  run((b) => { done(b); b.resetTabOrder() })
})
