/**
 * [EN] The `cyl-more-sheet` component (docs/More-Sheet.md "Anatomy" and "Reordering") in the fake runtime: the rows
 *      (locked first row without a grip, bar rows, the divider as a header, folded rows), a plain list without identifiers or with reordering
 *      off, a tap that closes first and then chooses, the drag of a grip through the model's `target`, a drop on its own place that reports
 *      nothing, Done and the veil, and the template (no grip on the locked row, the badge dot before the grip, Restore only while the order
 *      differs, the explainer only with a drag). Run in the WeChat DevTools simulator, unverified on a device. Run: `npm test`.
 * [CN] `cyl-more-sheet` 组件（docs/More-Sheet.md「Anatomy」与「Reordering」）在模拟运行时中：各行（固定的第一行没有拖动柄、
 *      栏上的行、作为标题的分隔行、折叠行）、没有标识或关闭排序时的普通列表、先关闭再选择的点击、经模型 `target` 的拖动柄拖动、落在原位的拖动
 *      不报告、「完成」与遮罩，以及模板（固定行没有拖动柄、角标圆点在拖动柄之前、只在顺序不同时才有「还原」、只有可拖动时才有说明）。
 *      已在微信开发者工具模拟器中运行，尚未在真机上验证。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const DIR = path.join(__dirname, '..', 'src', 'cyl-more-sheet')

function load() {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(DIR, 'index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

function mount(definition, properties) {
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  Object.assign(data, properties)
  const events = []
  const sheet = {
    data, events,
    setData(patch) { Object.assign(this.data, patch) },
    triggerEvent(name, detail) { events.push({ name, detail }) },
    ...definition.methods,
  }
  sheet.cylBuild()
  return sheet
}

const items = ['A', 'B', 'C', 'D', 'E', 'F'].map((identifier) => ({ identifier, title: `Tab ${identifier}`, showsDot: identifier === 'E' }))
const open = (extra) => mount(load(), { open: true, items, slots: 3, locked: 1, ...extra })
// [EN] The events of one finger (identifier 1): where it begins, moves and lifts. [CN] 一根手指（identifier 为 1）的事件：开始、移动与抬起。
const touch = (y) => ({ touches: [{ identifier: 1, clientY: y }], currentTarget: { dataset: {} } })
const at = (index) => ({ currentTarget: { dataset: { index } }, touches: [{ identifier: 1, clientY: 0 }], changedTouches: [{ identifier: 1, clientY: 0 }] })
const lift = (y = 0) => ({ changedTouches: [{ identifier: 1, clientY: y }] })

test('the list has a locked first row, the bar rows, the divider and the folded rows; only the movable rows have a grip', () => {
  const sheet = open()
  assert.deepEqual(sheet.data.list.map((r) => r.kind), ['locked', 'bar', 'bar', 'split', 'folded', 'folded', 'folded'])
  assert.deepEqual(sheet.data.list.map((r) => Boolean(r.movable)), [false, true, true, false, true, true, true])
  assert.deepEqual([sheet.data.list[3].key, sheet.data.list[3].id], ['cyl-sheet-divider', ''], 'the divider has its own key; its text comes from the strings in the template')
})

test('a plain list holds the folded tabs only: no grip, no divider; also with reordering off', () => {
  for (const extra of [{ reorderable: false }]) {
    const sheet = open(extra)
    assert.deepEqual(sheet.data.list.map((r) => r.id), ['D', 'E', 'F'])
    assert.ok(sheet.data.list.every((r) => !r.movable && r.kind === 'folded'))
  }
})

test('a tap on a row closes first and then chooses; the divider is not a choice', () => {
  const sheet = open()
  sheet.cylRowTap(at(3))
  assert.deepEqual(sheet.events, [])
  sheet.cylRowTap(at(5))
  assert.deepEqual(sheet.events, [{ name: 'close', detail: { route: 'choose' } }, { name: 'choose', detail: { identifier: 'E', position: 4 } }])
})

test('a plain list of tabs with no or a repeated identifier shows each tab by its place and chooses by it', () => {
  const titled = (ids) => ['Home', 'Search', 'Cart', 'News', 'Me'].map((title, i) => ({ identifier: ids[i], title }))
  for (const ids of [[undefined, undefined, undefined, undefined, undefined], ['', '', '', '', ''], ['A', 'B', 'C', 'D', 'D'], ['A', 'B', 'C', 'B', 'E'], ['A', 'B', 'C', 'D', 'E']]) {
    const sheet = mount(load(), { open: true, items: titled(ids), slots: 3, locked: 1, reorderable: false })
    assert.deepEqual(sheet.data.list.map((row) => row.title), ['News', 'Me'], JSON.stringify(ids))
    sheet.cylRowTap(at(0))
    sheet.cylRowTap(at(1))
    assert.deepEqual(sheet.events.filter((e) => e.name === 'choose').map((e) => e.detail.position), [3, 4], `${JSON.stringify(ids)}: the owner gets the place`)
  }
})

test('Done and the veil end the sheet by their own route', () => {
  const sheet = open()
  sheet.cylDone()
  sheet.cylDismiss()
  assert.deepEqual(sheet.events.map((e) => e.detail.route), ['done', 'dismiss'])
})

test('a drag of a folded row up past a bar row reports the place the model gives; a short drag reports nothing', () => {
  const sheet = open()
  sheet.cylGripStart(at(4))
  sheet.cylGripMove(touch(-100))
  assert.equal(sheet.data.dragTo, 2)
  sheet.cylGripEnd(lift())
  assert.deepEqual(sheet.events, [{ name: 'reorder', detail: { from: 4, to: 2 } }])
  const rest = open()
  rest.cylGripStart(at(4))
  rest.cylGripMove(touch(5))
  rest.cylGripEnd(lift())
  assert.deepEqual(rest.events, [])
  assert.equal(rest.data.dragFrom, -1)
})

test('the locked row and the divider cannot be dragged; a drag never goes above the locked row', () => {
  const sheet = open()
  sheet.cylGripStart(at(0))
  sheet.cylGripStart(at(3))
  assert.equal(sheet.data.dragFrom, -1)
  sheet.cylGripStart(at(4))
  sheet.cylGripMove(touch(-500))
  assert.equal(sheet.data.dragTo, 1)
})

test('a tap during a drag chooses nothing', () => {
  const sheet = open()
  sheet.cylGripStart(at(4))
  sheet.cylRowTap(at(5))
  assert.deepEqual(sheet.events, [])
})

test('the template: no grip on a locked row, the dot before the grip, Restore only while the order differs, the explainer only with a drag', () => {
  const wxml = fs.readFileSync(path.join(DIR, 'index.wxml'), 'utf8').replace(/\s+/g, ' ')
  assert.match(wxml, /wx:if="\{\{item\.movable && !reader\}\}" class="cyl-sheet-grip"/)
  assert.ok(wxml.indexOf('cyl-sheet-dot') < wxml.indexOf('cyl-sheet-grip'), 'the dot is drawn before the grip, so it never takes its place')
  assert.match(wxml, /wx:if="\{\{reorderable && canRestore\}\}"/)
  assert.match(wxml, /<view wx:if="\{\{reorderable\}\}" class="cyl-sheet-explainer"/)
  assert.match(wxml, /aria-role="dialog" aria-modal="true"/)
  assert.match(wxml, /class="cyl-sheet-divider"[^>]*aria-role="heading"/)
})
