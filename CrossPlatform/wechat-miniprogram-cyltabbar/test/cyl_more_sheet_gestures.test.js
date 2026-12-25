/**
 * [EN] The touches of the More sheet (the taps ran in the WeChat DevTools simulator, MP11; the step buttons, a hold on Restore order of 340 to 499 ms, two fingers and the page scroll behind the sheet could not be run there; unverified on a device; docs/More-Sheet.md): a tap that WeChat swallowed under a host `bind:longpress` is recovered on every
 *      control of the sheet, as on the card (veil, grabber, Done, Restore, a row, a reader step), and a swipe on a control is no tap; a tap on a grip does nothing (it is a drag handle, a reader uses
 *      the steps); a drag follows the finger that began on its grip and survives a refresh of the same rows (a badge), while any other change of the rows, opening, closing, Restore or a cancel
 *      ends it; the head swipe follows its own finger; the veil, the head and the explainer keep the page behind from scrolling. Run: `npm test`.
 * [CN] More 面板的触摸（点击已在微信开发者工具模拟器中运行，MP11；读屏步进按钮、「还原」上 340 至 499 毫秒的按住、双指与面板后页面的滚动无法在该模拟器中运行；尚未在真机上验证；docs/More-Sheet.md）：宿主 `bind:longpress` 下被微信吞掉的 tap 在面板的每个控件上都会补回，与卡片相同（遮罩、抓手、「完成」、「还原」、行、读屏步进），
 *      控件上的滑动不是点击；点击拖动柄什么也不做（它只是拖动手柄，读屏使用步进）；拖动跟随在其拖动柄上开始的那根手指，并在同样的行刷新（角标）时保持，而行的任何其他变化、打开、关闭、
 *      「还原」或取消都会结束它；头部滑动跟随自己的手指；遮罩、头部与说明使其后的页面不滚动。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const wxml = require('./helpers/wxml')
const { HOLD_MS, WAIT_MS } = require('../src/cyl-utils/cyl_tap_recovery')

const DIR = path.join(__dirname, '..', 'src', 'cyl-more-sheet')
const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
const nodeOf = (test_) => wxml.find(tree, test_)

function load() {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(DIR, 'index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

// [EN] A sheet as the runtime builds it: the properties' defaults, the given values, then `attached`. [CN] 运行时创建的面板：属性默认值、给定的值，然后是 `attached`。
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
  definition.lifetimes.attached.call(sheet)
  return sheet
}

const items = ['A', 'B', 'C', 'D', 'E', 'F'].map((identifier) => ({ identifier, title: `Tab ${identifier}` }))
const open = (extra) => mount({ open: true, items, slots: 3, locked: 1, canRestore: true, ...extra })
const names = (sheet) => sheet.events.map((event) => event.name)
// [EN] The events of a finger: `at` is the control it is on (role and key as the template names them). [CN] 一根手指的事件：`at` 是它所在的控件（角色与 key 与模板中的名称相同）。
// [EN] A row and its steps are named by their tab's key and also carry their place in the list (`index`) and the step. [CN] 行及其步进以所属 Tab 的 key 命名，同时带有它们在列表中的位置（`index`）与步进。
const on = (role, key, index = key) => ({ currentTarget: { dataset: { role, key: String(key), index: String(index), ...(role === 'up' ? { step: '-1' } : role === 'down' ? { step: '1' } : {}) } } })
const realTap = (role, key, index) => ({ type: 'tap', ...on(role, key, index) })
// [EN] The handler the template binds to each role. [CN] 模板为每个角色绑定的处理函数。
const HANDLER = { veil: 'cylDismiss', grabber: 'cylGrabberTap', done: 'cylDone', restore: 'cylRestore', row: 'cylRowTap', up: 'cylStep', down: 'cylStep' }
const finger = (id, y) => ({ identifier: id, clientY: y })
const grip = (index) => ({ currentTarget: { dataset: { index } } })

// [EN] Every control that taps, with what a tap on it does. [CN] 每个会响应点击的控件，以及点击它的结果。
const CONTROLS = [
  ['the veil', 'veil', 'veil', (sheet) => assert.deepEqual(sheet.events, [{ name: 'close', detail: { route: 'dismiss' } }])],
  ['the grabber', 'grabber', 'grabber', (sheet) => assert.equal(sheet.data.detent, 'large')],
  ['Done', 'done', 'done', (sheet) => assert.deepEqual(sheet.events, [{ name: 'close', detail: { route: 'done' } }])],
  ['Restore', 'restore', 'restore', (sheet) => assert.deepEqual(sheet.events, [{ name: 'restore', detail: {} }])],
  ['a row', 'row', 'E', (sheet) => assert.deepEqual(sheet.events, [{ name: 'close', detail: { route: 'choose' } }, { name: 'choose', detail: { identifier: 'E', position: 4 } }]), 5],
  ['a step up', 'up', 'E', (sheet) => assert.deepEqual(sheet.events, [{ name: 'reorder', detail: { from: 5, to: 4 } }]), 5],
  ['a step down', 'down', 'D', (sheet) => assert.deepEqual(sheet.events, [{ name: 'reorder', detail: { from: 4, to: 5 } }]), 4],
]

for (const [name, role, key, check, index = key] of CONTROLS) {
  test(`${name}: a tap that WeChat swallowed under a host longpress is recovered once; the real tap that follows does nothing; a moved touch is no tap`, (t) => {
    t.mock.timers.enable({ apis: ['setTimeout'] })
    const sheet = open()
    // The hold: touchstart, 340 ms, touchend, no tap, 60 ms.
    sheet.cylOnTouchStart(on(role, key, index))
    t.mock.timers.tick(HOLD_MS)
    sheet.cylOnTouchEnd(on(role, key, index))
    assert.deepEqual(sheet.events, [], 'the recovery waits for the real tap first')
    t.mock.timers.tick(WAIT_MS)
    check(sheet)
    // [EN] The real tap that follows (the control's own handler) does nothing: the state is the same. [CN] 随后的真实点击（该控件自己的处理函数）什么也不做：状态不变。
    const count = sheet.events.length
    sheet[HANDLER[role]](realTap(role, key, index))
    assert.equal(sheet.events.length, count, 'the late real tap sent nothing')
    check(sheet)
    // [EN] The same hold with a move in it is no tap: no event, the height stays medium. [CN] 同样的按住但中间有移动，则不是点击：没有事件，高度保持 medium。
    const moved = open()
    moved.cylOnTouchStart(on(role, key, index))
    t.mock.timers.tick(HOLD_MS)
    moved.cylOnTouchMove()
    moved.cylOnTouchEnd(on(role, key, index))
    t.mock.timers.tick(WAIT_MS * 3)
    assert.deepEqual(moved.events, [], 'a moved touch is no tap')
    assert.equal(moved.data.detent, 'medium')
  })
}

test('a real tap that comes late (after the recovery) is a no-op, the tap of another control is not', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const sheet = open()
  sheet.cylOnTouchStart(on('done', 'done'))
  t.mock.timers.tick(HOLD_MS)
  sheet.cylOnTouchEnd(on('done', 'done'))
  t.mock.timers.tick(WAIT_MS)
  assert.deepEqual(names(sheet), ['close'])
  sheet.cylDone(realTap('done', 'done'))
  assert.deepEqual(names(sheet), ['close'], 'the late real tap of the recovered control does nothing')
  sheet.cylDone(realTap('done', 'done'))
  assert.deepEqual(names(sheet), ['close', 'close'], 'the next tap of it acts')
})

test('a hold with a move is no tap and is not recovered; a short tap is the real tap, not a recovery; a cancelled touch recovers nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const sheet = open()
  sheet.cylOnTouchStart(on('done', 'done'))
  t.mock.timers.tick(HOLD_MS)
  sheet.cylOnTouchMove()
  sheet.cylOnTouchEnd(on('done', 'done'))
  t.mock.timers.tick(WAIT_MS * 3)
  assert.deepEqual(sheet.events, [], 'a slow swipe over Done')
  sheet.cylOnTouchStart(on('done', 'done'))
  t.mock.timers.tick(HOLD_MS)
  sheet.cylOnTouchCancel()
  sheet.cylOnTouchEnd(on('done', 'done'))
  t.mock.timers.tick(WAIT_MS * 3)
  assert.deepEqual(sheet.events, [], 'a cancelled touch')
  sheet.cylOnTouchStart(on('done', 'done'))
  t.mock.timers.tick(100)
  sheet.cylOnTouchEnd(on('done', 'done'))
  sheet.cylDone(realTap('done', 'done'))
  t.mock.timers.tick(WAIT_MS * 3)
  assert.deepEqual(names(sheet), ['close'], 'one tap, one close')
})

test('a sheet that is down or gone recovers nothing: closing ends a held touch, and a detached sheet has no timer left', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const sheet = open()
  sheet.cylOnTouchStart(on('done', 'done'))
  t.mock.timers.tick(HOLD_MS)
  sheet.cylOnTouchEnd(on('done', 'done'))
  sheet.definition.observers.open.call(sheet, false)
  sheet.setData({ open: false })
  t.mock.timers.tick(WAIT_MS * 3)
  assert.deepEqual(sheet.events, [], 'closed while the recovery waited')
  const gone = open()
  gone.cylOnTouchStart(on('done', 'done'))
  t.mock.timers.tick(HOLD_MS)
  gone.cylOnTouchEnd(on('done', 'done'))
  gone.definition.lifetimes.detached.call(gone)
  t.mock.timers.tick(WAIT_MS * 3)
  assert.deepEqual(gone.events, [], 'detached while the recovery waited')
  gone.cylOnTouchStart(on('done', 'done'))
  assert.deepEqual(gone.events, [], 'a detached sheet takes no touch')
})

test('the template: every control that taps has its role, its key and the four touch handlers; the veil catches touchmove and calls the recovery', () => {
  const touch = { bindtouchstart: 'cylOnTouchStart', bindtouchend: 'cylOnTouchEnd', bindtouchcancel: 'cylOnTouchCancel' }
  const controls = [
    ['veil', { bindtap: 'cylDismiss' }], ['grabber', { bindtap: 'cylGrabberTap' }], ['restore', { bindtap: 'cylRestore' }], ['done', { bindtap: 'cylDone' }],
    ['row', { bindtap: 'cylRowTap' }], ['up', { bindtap: 'cylStep' }], ['down', { bindtap: 'cylStep' }],
  ]
  for (const [role, taps] of controls) {
    const node = nodeOf((n) => n.attrs && n.attrs['data-role'] === role)
    assert.ok(node, `a control with the role ${role}`)
    for (const [attr, handler] of Object.entries({ ...taps, ...touch })) {
      assert.equal(node.attrs[attr], handler, `${role}: ${attr}`)
    }
    assert.ok(node.attrs['data-key'], `${role}: a key`)
    if (role === 'veil') {
      assert.equal(node.attrs.catchtouchmove, 'cylOnTouchMove')
    } else {
      assert.equal(node.attrs.bindtouchmove, 'cylOnTouchMove', `${role}: a move ends the recovery`)
    }
  }
  assert.doesNotMatch(fs.readFileSync(path.join(DIR, 'index.wxml'), 'utf8'), /catchlongpress|bindlongpress/, 'a longpress handler would make WeChat drop the tap')
})

test('a tap on a grip does nothing: it catches its tap, is no button for a reader, and the row it sits in is not chosen', () => {
  const gripNode = nodeOf((n) => n.attrs && n.attrs.catchtouchstart === 'cylGripStart')
  assert.equal(gripNode.attrs.catchtap, 'cylNoop', 'the tap does not reach the row')
  assert.equal(gripNode.attrs['aria-hidden'], 'true')
  assert.equal(gripNode.attrs['aria-role'], undefined)
  assert.equal(gripNode.attrs['aria-label'], undefined)
  const rowNode = nodeOf((n) => n.attrs && n.attrs['data-role'] === 'row')
  assert.equal(rowNode.attrs.bindtap, 'cylRowTap')
  // The tap of a touch on the grip goes to the grip first and stops there.
  const sheet = open()
  const reaches = (start) => (start.attrs.catchtap ? [start.attrs.catchtap] : [start.attrs.bindtap, rowNode.attrs.bindtap].filter(Boolean))
  reaches(gripNode).forEach((name) => sheet[name](realTap('row', 4)))
  sheet.cylGripStart({ ...grip(4), changedTouches: [finger(1, 0)] })
  sheet.cylGripEnd({ changedTouches: [finger(1, 0)] })
  reaches(gripNode).forEach((name) => sheet[name]({ type: 'tap', currentTarget: { dataset: { index: 4 } } }))
  assert.deepEqual(sheet.events, [], 'the touch and the tap of a grip choose nothing and close nothing')
})

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// The drag
// ---------------------------------------------------------------------------------------------------------------------------------------------------

const begin = (sheet, index, id = 1, y = 0) => sheet.cylGripStart({ ...grip(index), changedTouches: [finger(id, y)], touches: [finger(id, y)] })
const move = (sheet, touches) => sheet.cylGripMove({ touches })
const lift = (sheet, id = 1, y = 0) => sheet.cylGripEnd({ changedTouches: [finger(id, y)] })

test('a drag follows the finger that began on its grip: a second finger starts nothing, moves nothing and lifts nothing', () => {
  const sheet = open()
  begin(sheet, 4, 1, 100)
  // [EN] The first finger is still down, so both are in `touches`. [CN] 第一根手指仍按着，因此两根都在 `touches` 中。
  sheet.cylGripStart({ ...grip(5), changedTouches: [finger(2, 300)], touches: [finger(1, 100), finger(2, 300)] })
  assert.equal(sheet.data.dragFrom, 4, 'the second finger started no drag')
  move(sheet, [finger(2, 900), finger(1, 0)])
  assert.equal(sheet.data.dragOffset, -100, 'the offset is the first finger\'s, whatever the order of touches')
  move(sheet, [finger(2, 900)])
  assert.equal(sheet.data.dragOffset, -100, 'a move of the other finger alone moves nothing')
  lift(sheet, 2, 900)
  assert.equal(sheet.data.dragFrom, 4, 'the other finger lifting does not drop')
  assert.deepEqual(sheet.events, [])
  lift(sheet, 1, 0)
  assert.deepEqual(names(sheet), ['reorder'], 'its own finger drops')
  assert.equal(sheet.events[0].detail.from, 4)
})

test('a finger resting elsewhere does not kill a drag: the touch list holds every finger, the drag reads its own', () => {
  const sheet = open()
  sheet.cylGripStart({ ...grip(4), changedTouches: [finger(5, 400)], touches: [finger(3, 700), finger(5, 400)] })
  move(sheet, [finger(3, 700), finger(5, 300)])
  assert.equal(sheet.data.dragOffset, -100)
  assert.equal(sheet.data.dragTo, 2)
})

test('opening or closing ends a held drag, a head touch and a recovery that waits, so a touchend that never came cannot lock the sheet', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const opening of [true, false]) {
    const sheet = open()
    begin(sheet, 4)
    sheet.cylHeadStart({ changedTouches: [finger(9, 300)] })
    sheet.cylOnTouchStart(on('done', 'done'))
    t.mock.timers.tick(HOLD_MS)
    sheet.cylOnTouchEnd(on('done', 'done'))
    sheet.definition.observers.open.call(sheet, opening)
    assert.equal(sheet.data.dragFrom, -1, `the drag ends (open ${opening})`)
    t.mock.timers.tick(WAIT_MS * 3)
    assert.deepEqual(sheet.events, [], 'and the recovery that waited does not act')
    begin(sheet, 5)
    assert.equal(sheet.data.dragFrom, 5, 'the next drag starts')
    sheet.cylHeadStart({ changedTouches: [finger(8, 300)] })
    sheet.cylHeadEnd({ changedTouches: [finger(8, 200)] })
    assert.equal(sheet.data.detent, 'large', 'the next swipe works')
  }
})

test('the head swipe follows its own finger: a second finger that begins is ignored, and a lift of another finger ends nothing; a cancel forgets it', () => {
  const sheet = open()
  sheet.cylHeadStart({ changedTouches: [finger(1, 300)] })
  sheet.cylHeadStart({ changedTouches: [finger(2, 100)] })
  sheet.cylHeadEnd({ changedTouches: [finger(2, 100)] })
  assert.deepEqual([sheet.data.detent, sheet.events], ['medium', []], 'the second finger ends no swipe')
  sheet.cylHeadEnd({ changedTouches: [finger(1, 200)] })
  assert.equal(sheet.data.detent, 'large', 'the first finger\'s swipe up')
  sheet.cylHeadStart({ changedTouches: [finger(1, 200)] })
  sheet.cylHeadCancel({ changedTouches: [finger(1, 200)] })
  sheet.cylHeadEnd({ changedTouches: [finger(1, 400)] })
  assert.deepEqual([sheet.data.detent, sheet.events], ['large', []], 'a cancelled touch ends no swipe')
})

test('a drag cancelled by the system drops nothing: the row goes back, nothing is reported', () => {
  const sheet = open()
  begin(sheet, 4)
  move(sheet, [finger(1, -100)])
  assert.equal(sheet.data.dragTo, 2)
  sheet.cylGripCancel({ changedTouches: [finger(1, -100)] })
  assert.deepEqual([sheet.data.dragFrom, sheet.data.dragTo, sheet.data.dragOffset], [-1, -1, 0])
  lift(sheet, 1, -100)
  assert.deepEqual(sheet.events, [], 'a lift that follows reports nothing')
  assert.equal(nodeOf((n) => n.attrs && n.attrs.catchtouchstart === 'cylGripStart').attrs.catchtouchcancel, 'cylGripCancel')
  assert.equal(nodeOf((n) => n.attrs && n.attrs.catchtouchstart === 'cylGripStart').attrs.catchtouchend, 'cylGripEnd')
  const other = open()
  begin(other, 4)
  other.cylGripCancel({ changedTouches: [finger(2, 0)] })
  assert.equal(other.data.dragFrom, 4, 'the cancel of another finger does not end it')
})

const refreshed = (sheet, patch) => {
  sheet.setData({ items: sheet.data.items.map((item, index) => ({ ...item, ...(patch[index] || {}) })) })
  sheet.cylBuild()
}

test('the same rows again (a badge, a title) keep the drag: the held row stays held and the drop is reported once', () => {
  const sheet = open()
  begin(sheet, 4)
  move(sheet, [finger(1, -100)])
  refreshed(sheet, { 1: { showsDot: true }, 3: { title: 'Renamed' } })
  assert.deepEqual([sheet.data.dragFrom, sheet.data.dragTo, sheet.data.dragOffset], [4, 2, -100], 'the drag data stays')
  assert.equal(sheet.data.list[4].title, 'Renamed', 'the list is refreshed')
  assert.equal(sheet.data.list[1].showsDot, true)
  move(sheet, [finger(1, -101)])
  assert.equal(sheet.data.dragOffset, -101)
  lift(sheet, 1, -101)
  assert.deepEqual(sheet.events, [{ name: 'reorder', detail: { from: 4, to: 2 } }])
})

test('any other change of the rows ends the drag cleanly: a lift or a move after it reports nothing', () => {
  const changes = [
    ['a tab removed', (sheet) => { sheet.setData({ items: sheet.data.items.slice(0, 5) }); sheet.cylBuild() }],
    ['the tabs in another order', (sheet) => { sheet.setData({ items: [...sheet.data.items.slice(0, 1), ...sheet.data.items.slice(1).reverse()] }); sheet.cylBuild() }],
    ['the slots', (sheet) => { sheet.setData({ slots: 4 }); sheet.cylBuild() }],
    ['a plain list', (sheet) => { sheet.setData({ reorderable: false }); sheet.cylBuild() }],
    ['the text size', (sheet) => { sheet.setData({ fontScale: 1.5 }); sheet.cylBuild() }],
  ]
  for (const [name, change] of changes) {
    const sheet = open()
    begin(sheet, 4)
    move(sheet, [finger(1, -100)])
    change(sheet)
    assert.deepEqual([sheet.data.dragFrom, sheet.data.dragTo, sheet.data.dragOffset], [-1, -1, 0], name)
    move(sheet, [finger(1, -101)])
    lift(sheet, 1, -101)
    assert.deepEqual(sheet.events, [], `${name}: nothing is reported`)
  }
})

test('Restore ends a drag that is held (the list is about to change)', () => {
  const sheet = open()
  begin(sheet, 4)
  move(sheet, [finger(1, -100)])
  sheet.cylRestore(realTap('restore', 'restore'))
  assert.deepEqual(names(sheet), ['restore'])
  assert.equal(sheet.data.dragFrom, -1)
  lift(sheet, 1, -100)
  assert.deepEqual(names(sheet), ['restore'])
})

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// The page behind
// ---------------------------------------------------------------------------------------------------------------------------------------------------

test('the veil, the head and the explainer catch touchmove, so a swipe on them does not scroll the page behind; the list still scrolls', () => {
  const veil = nodeOf((n) => n.attrs && n.attrs['data-role'] === 'veil')
  assert.equal(veil.attrs.catchtouchmove, 'cylOnTouchMove')
  const head = nodeOf((n) => n.attrs && n.attrs.class === 'cyl-sheet-head')
  assert.deepEqual([head.attrs.catchtouchmove, head.attrs.bindtouchstart, head.attrs.bindtouchend], ['cylNoop', 'cylHeadStart', 'cylHeadEnd'], 'the swipe needs only the start and the end')
  const explainer = nodeOf((n) => n.attrs && /cyl-sheet-explainer/.test(n.attrs.class || ''))
  assert.equal(explainer.attrs.catchtouchmove, 'cylNoop')
  const list = nodeOf((n) => n.tag === 'scroll-view')
  assert.equal(Object.keys(list.attrs).some((name) => /^catch/.test(name)), false, 'nothing catches the move on the list')
  const sheetNode = nodeOf((n) => n.attrs && n.attrs['data-id'] === 'cyl.moreSheet')
  assert.equal(Object.keys(sheetNode.attrs).some((name) => /^catch/.test(name)), false, 'nor on the whole sheet')
  open().cylNoop()
})

test('a swipe over the veil is no tap, however slow: the recovery is cancelled by its touchmove', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const sheet = open()
  sheet.cylOnTouchStart(on('veil', 'veil'))
  t.mock.timers.tick(HOLD_MS)
  sheet.cylOnTouchMove()
  sheet.cylOnTouchEnd(on('veil', 'veil'))
  t.mock.timers.tick(WAIT_MS * 3)
  assert.deepEqual(sheet.events, [])
})

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// [EN] Two fingers, a named row, a held head swipe. [CN] 两根手指、以 key 命名的行、被持有的头部滑动。
// ---------------------------------------------------------------------------------------------------------------------------------------------------

// [EN] A touch event of one finger on a control, with the finger's identifier. [CN] 一根手指在某个控件上的触摸事件，带有该手指的标识。
const fingerOn = (id, role, key, index) => ({ ...on(role, key, index), changedTouches: [{ identifier: id, clientY: 300 }], touches: [{ identifier: id, clientY: 300 }] })

test('two fingers: a first finger that scrolled the list is not recovered when a second finger rests on a row and the first lifts', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const sheet = open()
  sheet.cylOnTouchStart(fingerOn(1, 'row', 'B', 1))
  sheet.cylOnTouchMove()
  sheet.cylOnTouchStart(fingerOn(2, 'row', 'C', 2))
  t.mock.timers.tick(345)
  sheet.cylOnTouchEnd(fingerOn(1, 'row', 'B', 1))
  t.mock.timers.tick(WAIT_MS * 3)
  assert.deepEqual(sheet.events, [], 'a row that was scrolled is not chosen')
})

test('two fingers: a swipe on the grabber is not undone when a second finger rests on Done and the first lifts', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const sheet = open()
  const swipe = { ...fingerOn(1, 'grabber', 'grabber'), changedTouches: [{ identifier: 1, clientY: 240 }] }
  sheet.cylHeadStart(fingerOn(1, 'grabber', 'grabber'))
  sheet.cylOnTouchStart(fingerOn(1, 'grabber', 'grabber'))
  sheet.cylOnTouchMove()
  sheet.cylOnTouchStart(fingerOn(2, 'done', 'done'))
  t.mock.timers.tick(345)
  sheet.cylOnTouchEnd(swipe)
  sheet.cylHeadEnd(swipe)
  assert.equal(sheet.data.detent, 'large', 'the swipe made the sheet large')
  t.mock.timers.tick(WAIT_MS * 3)
  assert.equal(sheet.data.detent, 'large', 'and the recovery of the grabber does not switch it back')
  assert.deepEqual(sheet.events, [])
})

test('a recovered step or row is found again by its tab: the list changed since the touch began', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const swapLast = (sheet) => {
    const list = sheet.data.list.slice()
    ;[list[4], list[5]] = [list[5], list[4]]
    sheet.data.list = list
  }
  // [EN] The step of tab E was at 5 when the touch began; E is at 4 when the hold is recovered. [CN] 触摸开始时 E 的步进在 5，补回时 E 在 4。
  const step = open()
  step.cylOnTouchStart(on('up', 'E', 5))
  swapLast(step)
  t.mock.timers.tick(HOLD_MS)
  step.cylOnTouchEnd(on('up', 'E', 5))
  t.mock.timers.tick(WAIT_MS)
  assert.deepEqual(step.events, [{ name: 'reorder', detail: { from: 4, to: 2 } }], 'the row of E, wherever it is now (the step jumps the divider)')
  const row = open()
  row.cylOnTouchStart(on('row', 'D', 4))
  swapLast(row)
  t.mock.timers.tick(HOLD_MS)
  row.cylOnTouchEnd(on('row', 'D', 4))
  t.mock.timers.tick(WAIT_MS)
  assert.deepEqual(row.events.map((event) => event.name), ['close', 'choose'])
  assert.equal(row.events[1].detail.identifier, 'D', 'the pressed tab is chosen, not the one that moved into its place')
  for (const role of ['row', 'up', 'down']) {
    const gone = open()
    gone.cylOnTouchStart(on(role, 'Z', 4))
    t.mock.timers.tick(HOLD_MS)
    gone.cylOnTouchEnd(on(role, 'Z', 4))
    t.mock.timers.tick(WAIT_MS)
    assert.deepEqual(gone.events, [], `${role}: a row that is gone does nothing`)
  }
})

test('a head swipe that was held by a finger whose touchend never came does not block the next one', () => {
  const sheet = open()
  sheet.cylHeadStart({ changedTouches: [{ identifier: 1, clientY: 500 }], touches: [{ identifier: 1, clientY: 500 }] })
  // [EN] The first finger is gone (Restore went under it): a new finger starts on the head. [CN] 第一根手指已经消失（「还原」在它下面消失了）：新的手指在头部开始。
  sheet.cylHeadStart({ changedTouches: [{ identifier: 2, clientY: 500 }], touches: [{ identifier: 2, clientY: 500 }] })
  sheet.cylHeadEnd({ changedTouches: [{ identifier: 2, clientY: 400 }], touches: [] })
  assert.equal(sheet.data.detent, 'large', 'the swipe up works')
  // [EN] A second finger that lands while the first is still down is ignored, as before. [CN] 第一根手指仍按着时落下的第二根手指仍被忽略。
  const held = open()
  held.cylHeadStart({ changedTouches: [{ identifier: 1, clientY: 500 }], touches: [{ identifier: 1, clientY: 500 }] })
  held.cylHeadStart({ changedTouches: [{ identifier: 2, clientY: 100 }], touches: [{ identifier: 1, clientY: 500 }, { identifier: 2, clientY: 100 }] })
  held.cylHeadEnd({ changedTouches: [{ identifier: 1, clientY: 400 }], touches: [{ identifier: 2, clientY: 100 }] })
  assert.equal(held.data.detent, 'large', 'the first finger keeps its swipe')
})
