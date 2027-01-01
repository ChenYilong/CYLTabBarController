/**
 * [EN] The More sheet while a row is held and with a screen reader (docs/More-Sheet.md): the list scrolls by itself within 48 px of an edge in the direction the
 *      finger moved, the rows in between make room, a drag whose finger is gone does not lock the list, and the reader steps are real buttons at their row while a
 *      reader is on. Run: `npm test`.
 * [CN] 按住某行时与读屏开启时的「More」面板（docs/More-Sheet.md）：手指沿移动方向进入边缘 48 px 时列表自动滚动，中间的行让位，手指已消失的拖动不会锁住列表，
 *      读屏开启时步进是位于该行处的真正按钮。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const wxml = require('./helpers/wxml')
const { declarations } = require('./helpers/wxss')
const { fakeClock } = require('./helpers/cyl_fake_clock')

const DIR = path.join(__dirname, '..', 'src', 'cyl-more-sheet')
const items = ['A', 'B', 'C', 'D', 'E', 'F', 'G'].map((identifier) => ({ identifier, title: `Tab ${identifier}` }))
// [EN] A list of 332 px at y 421, as the medium sheet of a 753 px page shows 7 tabs (rows 6 x 56 + 44, safe area 34). [CN] y 421 处高 332 px 的列表，即 753 px 页面的中等面板显示 7 个 Tab。
const VIEW = { top: 421, height: 332 }
const SAFE = 34
const MAX = 6 * 56 + 56 + 44 + SAFE - VIEW.height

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
  Object.assign(data, { open: true, items, slots: 3, locked: 1 }, properties)
  const events = []
  const writes = []
  const sheet = {
    data, events, writes, definition,
    setData(patch) { writes.push(patch); Object.assign(this.data, patch) },
    triggerEvent(name, detail) { events.push({ name, detail }) },
    createSelectorQuery() {
      const picked = []
      const query = {
        select(selector) { picked.push(selector); return query },
        boundingClientRect() { return query },
        exec(callback) { callback(picked.map((selector) => (selector === '.cyl-sheet-list' ? VIEW : { height: SAFE }))) },
      }
      return query
    },
    ...definition.methods,
  }
  definition.lifetimes.attached.call(sheet)
  return sheet
}

const finger = (identifier, clientY) => ({ identifier, clientY })
const begin = (sheet, index, y, id = 1, others = []) => sheet.cylGripStart({ currentTarget: { dataset: { index } }, changedTouches: [finger(id, y)], touches: [...others, finger(id, y)] })
const move = (sheet, y, id = 1) => sheet.cylGripMove({ touches: [finger(id, y)] })
const lift = (sheet, y, id = 1) => sheet.cylGripEnd({ changedTouches: [finger(id, y)] })
function withClock(run) {
  const clock = fakeClock()
  clock.install()
  try { return run(clock) } finally { clock.restore() }
}

test('a row held at the bottom edge scrolls the list to its end and can be dropped on the last row', () => withClock((clock) => {
  const sheet = mount()
  begin(sheet, 1, 505)
  move(sheet, 740)
  clock.tick(2000)
  assert.equal(sheet.data.scrollTop, MAX, 'the list stops at its end')
  assert.equal(sheet.data.dragOffset, 235 + MAX, 'the finger\'s way plus the list\'s way')
  assert.equal(sheet.data.dragTo, sheet.data.list.length - 1)
  assert.deepEqual(clock.pending(), [], 'no timer while nothing can scroll')
  lift(sheet, 740)
  assert.deepEqual(sheet.events, [{ name: 'reorder', detail: { from: 1, to: 7 } }])
}))

test('the list scrolls back at the top edge, only the way the finger moved, and not for a still press', () => withClock((clock) => {
  const sheet = mount()
  sheet.cylOnScroll({ detail: { scrollTop: 100 } })
  begin(sheet, 5, 740)
  clock.tick(500)
  assert.equal(sheet.data.scrollTop, 100, 'a still press scrolls nothing')
  move(sheet, 736)
  clock.tick(500)
  assert.equal(sheet.data.scrollTop, 100, 'upwards at the bottom edge scrolls nothing')
  move(sheet, 440)
  clock.tick(32)
  assert.equal(sheet.data.scrollTop, 84, '8 px every 16 ms')
  clock.tick(2000)
  assert.equal(sheet.data.scrollTop, 0)
}))

test('47 px from an edge scrolls, 49 px does not', () => withClock((clock) => {
  const sheet = mount()
  begin(sheet, 1, 505)
  move(sheet, VIEW.top + VIEW.height - 49)
  clock.tick(100)
  assert.equal(sheet.data.scrollTop, 0)
  move(sheet, VIEW.top + VIEW.height - 47)
  clock.tick(16)
  assert.equal(sheet.data.scrollTop, 8)
}))

test('the drop, a cancel, close, a new set of rows, Restore and a detach stop the scrolling', () => {
  const ends = {
    drop: (sheet) => lift(sheet, 740),
    cancel: (sheet) => sheet.cylGripCancel({ changedTouches: [finger(1, 740)] }),
    close: (sheet) => { sheet.data.open = false; sheet.definition.observers.open.call(sheet, false) },
    rows: (sheet) => { sheet.data.items = items.slice(0, 6); sheet.cylBuild() },
    restore: (sheet) => sheet.cylRestore(),
    detach: (sheet) => sheet.definition.lifetimes.detached.call(sheet),
  }
  Object.entries(ends).forEach(([name, end]) => withClock((clock) => {
    const sheet = mount()
    begin(sheet, 1, 505)
    move(sheet, 740)
    assert.equal(clock.pending().length, 1, `${name}: scrolling`)
    end(sheet)
    assert.deepEqual(clock.pending(), [], name)
  }))
})

test('the list keeps its place for the next drag and starts at the top when opened again', () => withClock((clock) => {
  const sheet = mount()
  begin(sheet, 1, 505)
  move(sheet, 740)
  clock.tick(32)
  lift(sheet, 740)
  begin(sheet, 2, 600)
  assert.equal(sheet.data.scrollTop, 16)
  lift(sheet, 600)
  sheet.definition.observers.open.call(sheet, true)
  assert.equal(sheet.data.scrollTop, 0)
}))

test('a new drag replaces one whose finger is gone, and a cancel without touches ends a drag', () => {
  const sheet = mount()
  begin(sheet, 4, 600, 1)
  begin(sheet, 2, 560, 2, [finger(1, 600)])
  assert.equal(sheet.data.dragFrom, 4, 'the first finger is still down')
  begin(sheet, 2, 560, 2)
  assert.equal(sheet.data.dragFrom, 2, 'the first finger is gone')
  begin(sheet, 5, 700, 2)
  assert.equal(sheet.data.dragFrom, 5, 'the same identifier again is a new touch')
  sheet.cylGripCancel({ changedTouches: [] })
  assert.equal(sheet.data.dragFrom, -1)
  begin(sheet, 2, 560, 3)
  assert.equal(sheet.data.dragFrom, 2)
})

test('the rows and the divider between the old and the new place shift by one row', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  for (const name of ['cyl-sheet-divider', 'cyl-sheet-row']) {
    const node = wxml.find(tree, (n) => (n.attrs.class || '').split(/\s+/).includes(name))
    assert.ok(node.attrs.style.includes("dragFrom < index && index <= dragTo ? 'transform: translateY(-' + rowHeight + 'px);'"), name)
    assert.ok(node.attrs.style.includes("index < dragFrom && dragTo <= index ? 'transform: translateY(' + rowHeight + 'px);'"), name)
  }
  const list = wxml.find(tree, (n) => n.tag === 'scroll-view')
  assert.deepEqual([list.attrs['scroll-y'], list.attrs['scroll-top'], list.attrs.bindscroll], ['{{true}}', '{{scrollTop}}', 'cylOnScroll'], 'WeChat applies scroll-top only while the list scrolls')
})

test('a step with nowhere to go is marked disabled', () => {
  const movable = mount().data.list.filter((row) => row.movable)
  assert.deepEqual(movable.map((row) => [row.canMoveUp, row.canMoveDown]), [[false, true], ...Array(4).fill([true, true]), [true, false]])
})

test('the steps are two buttons in place of the grip while a screen reader is on', () => {
  for (const [wxApi, expected] of [[undefined, false], [{}, false], [{ checkIsOpenAccessibility: ({ success }) => success({ open: true }) }, true],
    [{ checkIsOpenAccessibility: ({ success }) => success({ open: false }) }, false], [{ checkIsOpenAccessibility: ({ fail }) => fail() }, false]]) {
    global.wx = wxApi
    const sheet = mount()
    sheet.definition.observers.open.call(sheet, true)
    assert.equal(sheet.data.reader, expected)
  }
  let answer
  global.wx = { checkIsOpenAccessibility: ({ success }) => { answer = success } }
  const sheet = mount()
  sheet.definition.observers.open.call(sheet, true)
  sheet.definition.lifetimes.detached.call(sheet)
  answer({ open: true })
  assert.equal(sheet.data.reader, false, 'a late answer of a detached sheet writes nothing')
  delete global.wx

  const template = fs.readFileSync(path.join(DIR, 'index.wxml'), 'utf8')
  assert.match(template, /class="cyl-sheet-entry \{\{reader && item\.movable \? 'cyl-sheet-entry-reader' : ''\}\}"/)
  const style = path.join(DIR, 'index.wxss')
  assert.equal(declarations(style, '.cyl-sheet-entry').position, 'relative', 'the steps are at their row')
  const step = declarations(style, '.cyl-sheet-entry-reader .cyl-sheet-step')
  assert.deepEqual([step.width, step.top, step.bottom, step['clip-path']], ['44px', '0', '0', 'none'])
})
