/**
 * [EN] The parts of the More sheet that came after its first draft (run in the WeChat DevTools simulator, unverified on a device; the spoken result of the reader steps could not be run there): the two heights (it opens medium; the grabber
 *      and a swipe on the head change it; a swipe down on the medium sheet dismisses), the lock of the first row, the two reader steps of each movable row (earlier and later,
 *      across the divider, refused where the model refuses), the debug line of a plain list (off in the source), and dark mode and right to left as read from the
 *      stylesheet and the template (no physical margin, padding or alignment; a dark blue and red). Run: `npm test`.
 * [CN] More 面板在初稿之后加入的部分（已在微信开发者工具模拟器中运行，尚未在真机上验证；读屏步进的朗读结果无法在该模拟器中运行）：两种高度（打开时为中；抓手与头部滑动可改变；在中等高度下滑则关闭）、第一行的锁、每个可移动行的两个读屏步进
 *      （前移与后移，可越过分隔行，模型拒绝之处同样拒绝）、普通列表的调试日志（源码中为关闭），以及从样式表与模板读出的深色模式与从右到左（没有物理的 margin、padding 或对齐；深色的蓝与红）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { bar, tap, moreKey } = require('./helpers/cyl_bar_harness')
const { wireSheet } = require('./helpers/cyl_sheet_wiring')
const { CYL_MORE_SHEET_DEBUG, cylMoreSheetPlainMessage } = require('../src/cyl-more-sheet/cyl_more_sheet_debug')

const DIR = path.join(__dirname, '..', 'src', 'cyl-more-sheet')
const wxml = fs.readFileSync(path.join(DIR, 'index.wxml'), 'utf8').replace(/\s+/g, ' ')
const wxss = fs.readFileSync(path.join(DIR, 'index.wxss'), 'utf8')

function load() {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(DIR, 'index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

function mount(properties) {
  const definition = load()
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  Object.assign(data, properties)
  const events = []
  const sheet = {
    data, events, definition,
    setData(patch) { Object.assign(this.data, patch) },
    triggerEvent(name, detail) { events.push({ name, detail }) },
    ...definition.methods,
  }
  sheet.cylBuild()
  return sheet
}

const items = ['A', 'B', 'C', 'D', 'E', 'F'].map((identifier) => ({ identifier, title: `Tab ${identifier}` }))
const open = (extra) => mount({ open: true, items, slots: 3, locked: 1, ...extra })
const start = (y) => ({ changedTouches: [{ identifier: 7, clientY: y }] })
const end = (y) => ({ changedTouches: [{ identifier: 7, clientY: y }] })
const step = (index, delta) => ({ currentTarget: { dataset: { index, step: delta } } })
const moves = (sheet) => sheet.events.filter((event) => event.name === 'reorder').map((event) => [event.detail.from, event.detail.to])

test('the sheet opens medium, the grabber switches the height, and every opening starts medium again', () => {
  const sheet = open()
  assert.equal(sheet.data.detent, 'medium')
  sheet.cylGrabberTap()
  assert.equal(sheet.data.detent, 'large')
  sheet.cylGrabberTap()
  assert.equal(sheet.data.detent, 'medium')
  sheet.cylGrabberTap()
  sheet.definition.observers.open.call(sheet, false)
  assert.equal(sheet.data.detent, 'large', 'closing leaves it as it is')
  sheet.definition.observers.open.call(sheet, true)
  assert.equal(sheet.data.detent, 'medium')
})

test('a swipe on the head: up makes it large, down makes it medium, down on the medium sheet dismisses; a short swipe or a lone end does nothing', () => {
  const sheet = open()
  sheet.cylHeadStart(start(300)); sheet.cylHeadEnd(end(240))
  assert.equal(sheet.data.detent, 'large')
  sheet.cylHeadStart(start(300)); sheet.cylHeadEnd(end(200))
  assert.equal(sheet.data.detent, 'large', 'up on the large sheet')
  sheet.cylHeadStart(start(200)); sheet.cylHeadEnd(end(280))
  assert.equal(sheet.data.detent, 'medium')
  assert.deepEqual(sheet.events, [])
  sheet.cylHeadStart(start(200)); sheet.cylHeadEnd(end(220))
  sheet.cylHeadEnd(end(400))
  assert.deepEqual([sheet.data.detent, sheet.events], ['medium', []])
  sheet.cylHeadStart(start(200)); sheet.cylHeadEnd(end(280))
  assert.deepEqual(sheet.events, [{ name: 'close', detail: { route: 'dismiss' } }])
})

test('the template: the height classes, the grabber as a button that names the other height, the head that hears the swipe', () => {
  assert.match(wxml, /\{\{detent === 'large' \? 'cyl-sheet-large' : 'cyl-sheet-medium'\}\}/)
  assert.match(wxml, /<view class="cyl-sheet-head" bindtouchstart="cylHeadStart" bindtouchend="cylHeadEnd" bindtouchcancel="cylHeadCancel" catchtouchmove="cylNoop">/)
  assert.match(wxml, /class="cyl-sheet-grabber" data-id="cyl\.moreSheet\.grabber" data-role="grabber" data-key="grabber" aria-role="button" aria-label="\{\{detent === 'large' \? strings\.Collapse : strings\.Expand\}\}" bindtap="cylGrabberTap"/)
  assert.ok(wxml.indexOf('cyl-sheet-head') < wxml.indexOf('cyl-sheet-grabber') && wxml.indexOf('cyl-sheet-bar') < wxml.indexOf('cyl-sheet-explainer'), 'the grabber and the title bar are in the head')
  assert.match(wxss, /\.cyl-sheet-medium \{ height: 60%; \}/)
  assert.match(wxss, /\.cyl-sheet-large \{ height: 92%; \}/)
  assert.doesNotMatch(wxss.match(/\.cyl-sheet \{[^}]*\}/)[0], /height:/, 'the height comes from the class')
})

test('the first row has a lock (drawn in CSS, hidden from the reader) before its pinned text', () => {
  const sheet = open()
  assert.equal(sheet.data.list[0].kind, 'locked')
  assert.match(wxml, /<view wx:if="\{\{item\.kind === 'locked'\}\}" class="cyl-sheet-lock" aria-hidden="true"><view class="cyl-sheet-lock-shackle"><\/view><view class="cyl-sheet-lock-body"><\/view><\/view>/)
  assert.ok(wxml.indexOf('cyl-sheet-lock"') < wxml.indexOf('cyl-sheet-pinned'), 'the lock comes before the text')
  assert.match(wxss, /\.cyl-sheet-lock \{/)
  assert.match(wxss, /\.cyl-sheet-lock-body \{/)
})

test('a reader step moves a row one place, across the divider, and the model refuses the rest', () => {
  const sheet = open()
  assert.deepEqual(sheet.data.list.map((row) => row.kind), ['locked', 'bar', 'bar', 'split', 'folded', 'folded', 'folded'])
  sheet.cylStep(step(2, 1))
  sheet.cylStep(step(4, -1))
  assert.deepEqual(moves(sheet), [[2, 4], [4, 2]], 'later across the divider, earlier across it')
  sheet.cylStep(step(1, 1))
  sheet.cylStep(step(5, -1))
  sheet.cylStep(step(6, 1))
  sheet.events.length = 0
  sheet.cylStep(step(1, -1))
  sheet.cylStep(step(0, 1))
  sheet.cylStep(step(3, 1))
  sheet.cylStep(step(2, 0))
  sheet.cylStep(step(9, 1))
  assert.deepEqual(moves(sheet), [], 'above the locked row, the locked row, the divider, no step, no row')
  sheet.cylGripStart({ currentTarget: { dataset: { index: 5 } }, changedTouches: [{ identifier: 1, clientY: 0 }] })
  sheet.cylStep(step(2, 1))
  assert.deepEqual(moves(sheet), [], 'not while a row is dragged')
})

test('a plain list has no step', () => {
  const sheet = open({ reorderable: false })
  assert.ok(sheet.data.list.every((row) => !row.movable))
  sheet.cylStep(step(0, 1))
  sheet.cylStep(step(1, -1))
  assert.deepEqual(moves(sheet), [])
})

test('the template: a row and its two steps are named by their tab\'s key, not by their place in the list', () => {
  assert.match(wxml, /data-index="\{\{index\}\}" data-role="row" data-key="\{\{item\.key\}\}"/)
})

test('the template: two clipped buttons after each movable row, named by the row and the step', () => {
  assert.match(wxml, /<block wx:if="\{\{item\.movable\}\}"> <view class="cyl-sheet-step cyl-sheet-step-up [^"]*" data-id="cyl\.moreSheet\.up\.\{\{item\.id\}\}" data-index="\{\{index\}\}" data-step="-1" data-role="up" data-key="\{\{item\.key\}\}" aria-role="button" aria-label="\{\{item\.label\}\}, \{\{strings\.MoveUp\}\}" aria-disabled="\{\{!item\.canMoveUp\}\}" bindtap="cylStep"/)
  assert.match(wxml, /data-id="cyl\.moreSheet\.down\.\{\{item\.id\}\}" data-index="\{\{index\}\}" data-step="1" data-role="down" data-key="\{\{item\.key\}\}" aria-role="button" aria-label="\{\{item\.label\}\}, \{\{strings\.MoveDown\}\}" aria-disabled="\{\{!item\.canMoveDown\}\}" bindtap="cylStep"/)
  assert.ok(wxml.indexOf('cyl-sheet-grip') < wxml.indexOf('cyl-sheet-step'), 'the steps come after the row')
  const rule = wxss.match(/\.cyl-sheet-step \{[^}]*\}/)[0]
  assert.match(rule, /width: 1px;/)
  assert.match(rule, /height: 1px;/)
  assert.match(rule, /clip-path: inset\(50%\);/)
  assert.doesNotMatch(rule, /display: none|visibility: hidden|opacity: 0/, 'not hidden from a screen reader')
})

test('the bar gives the sheet the four new texts, by its localization table or in English', () => {
  const b = bar(5, {})
  assert.deepEqual([b.data.cylSheetStrings.Expand, b.data.cylSheetStrings.Collapse, b.data.cylSheetStrings.MoveUp, b.data.cylSheetStrings.MoveDown], ['Expand', 'Collapse', 'Move up', 'Move down'])
  b.setData({ strings: { ExpandSheet: 'Aufklappen', CollapseSheet: 'Zuklappen', MoveUp: 'Nach oben', MoveDown: 'Nach unten' } })
  assert.deepEqual([b.data.cylSheetStrings.Expand, b.data.cylSheetStrings.Collapse, b.data.cylSheetStrings.MoveUp, b.data.cylSheetStrings.MoveDown], ['Aufklappen', 'Zuklappen', 'Nach oben', 'Nach unten'])
})

test('the real sheet on the bar: a reader step moves the row and Done applies it', () => {
  const b = bar(5, {})
  const { sheet } = wireSheet(b)
  tap(b, moreKey(b))
  sheet.cylStep(step(4, -1))
  assert.deepEqual(b.data.cylSheetItems.map((item) => item.identifier), ['t0', 't1', 't3', 't2', 't4'])
  sheet.cylDone()
  assert.deepEqual(b.data.cylSlots.map((slot) => slot.key).filter((key) => key.startsWith('t')), ['t0', 't1', 't3'])
})

test('the debug line of a plain list: off in the source, and with it on it says why for each plain list and for no other', () => {
  assert.equal(CYL_MORE_SHEET_DEBUG.log, false, 'never committed on')
  assert.equal(cylMoreSheetPlainMessage(''), '')
  assert.match(cylMoreSheetPlainMessage('off'), /the More sheet cannot reorder: reordering is off\./)
  assert.match(cylMoreSheetPlainMessage('identifiers'), /every tab needs its own explicit identifier\./)
  const lines = []
  const log = console.log
  console.log = (line) => lines.push(line)
  try {
    const quiet = bar(5, {}, { moreSheetReorderingEnabled: false })
    tap(quiet, moreKey(quiet))
    assert.deepEqual(lines, [], 'the switch is off')
    CYL_MORE_SHEET_DEBUG.log = true
    const off = bar(5, {}, { moreSheetReorderingEnabled: false })
    tap(off, moreKey(off))
    const ok = bar(5, {})
    tap(ok, moreKey(ok))
    assert.deepEqual(lines, [cylMoreSheetPlainMessage('off')], 'a reorderable sheet says nothing')
  } finally {
    CYL_MORE_SHEET_DEBUG.log = false
    console.log = log
  }
})

test('right to left and dark mode, read from the stylesheet: no physical margin, padding or alignment; the dark blue and red; the dark class on the sheet', () => {
  const code = wxss.replace(/\/\*[\s\S]*?\*\//g, '')
  assert.doesNotMatch(code, /margin-(left|right)|padding-(left|right)|text-align:\s*(left|right)|float:\s*(left|right)/)
  assert.match(code, /\.cyl-sheet-icon \{[^}]*margin-inline-end: 12px;/)
  assert.match(code, /\.cyl-sheet-dark \.cyl-sheet-button \{ color: #0a84ff; \}/)
  assert.match(code, /\.cyl-sheet-dark \.cyl-sheet-dot \{ background: #ff453a; \}/)
  assert.match(wxml, /\{\{isDark \? 'cyl-sheet-dark' : 'cyl-sheet-light'\}\}/)
  assert.match(code, /\.cyl-sheet-row \{[^}]*flex-direction: row;/, 'a row is laid out from the start: the icon first, the grip last, in either direction')
  assert.match(code, /\.cyl-sheet-lead, \.cyl-sheet-trail \{ flex: 1;/)
})

test('the title bar grows with the text size: a minimum height of 44 px, never a fixed one (the English "Restore order" wraps at the largest sizes)', () => {
  const rule = wxss.match(/\.cyl-sheet-bar \{[^}]*\}/)[0]
  assert.match(rule, /min-height: 44px/)
  assert.doesNotMatch(rule.replace('min-height', ''), /[^-]height: 44px/)
})
