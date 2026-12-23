/**
 * [EN] A long press on "More" (docs/Tab-Card.md, Behavior): the bar emits `longpress` for More too, with the detail of a tab and `isMore: true`, `index: -1`,
 *      `identifier: ''` and the More title, and then opens the card of the folded tabs. It selects nothing and opens no sheet, and the lift that follows
 *      (the tap of the finished press) opens no sheet and closes no card. A plain tap on More opens the More sheet. Run: `npm test`.
 * [CN] 长按「More」（docs/Tab-Card.md，Behavior）：TabBar 对 More 同样发出 `longpress`，详情为 Tab 的详情加上 `isMore: true`、`index: -1`、`identifier: ''` 与 More 的标题，
 *      然后打开折叠 Tab 的卡片。它不选中任何项，不打开面板；随后的抬起（已完成长按的 tap）不打开面板，也不关闭卡片。对 More 的普通点击打开 More 面板。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey, cardTap } = require('./helpers/cyl_bar_harness')

const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const names = (b) => b.events.map((event) => event.name)
const mount = (strings, options) => cylMount(cylLoad(), { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 1 ? { longPressItems: [{ identifier: 'a', title: 'A' }] } : {})) }, strings ? { strings } : undefined, options)

test('a long press on More emits longpress with the detail of a tab plus isMore and opens the card of the folded tabs; its lift opens no sheet and closes no card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount(undefined, { defer: true })
  press(b, moreKey(b))
  t.mock.timers.tick(499)
  assert.deepEqual(names(b), [], 'not before the long press duration')
  t.mock.timers.tick(1)
  assert.deepEqual(names(b), ['longpress'])
  assert.equal(b.cylQueryQueue.length > 0, true, 'the card asks for the frame of More')
  b.flushQueries()
  assert.equal(b.data.cylMoreOpen, true, 'the card of the folded tabs is open')
  assert.deepEqual(b.data.cylCardRows.map((row) => row.identifier), ['t3', 't4'])
  b.cylOnTouchEnd()
  tap(b, moreKey(b))
  assert.equal(b.data.cylMoreOpen, true, 'the lift of the press does not close the card')
  assert.equal(b.cylOrdering().isOpen(), false, 'the lift of the press opens no sheet')
  assert.deepEqual(names(b), ['longpress'], 'nothing is selected')
})

test('the More detail has the fields of a tab\'s, with isMore true, index -1, an empty identifier and the More title', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount()
  press(b, 't0')
  t.mock.timers.tick(500)
  b.cylOnTouchEnd()
  press(b, moreKey(b))
  t.mock.timers.tick(500)
  const [tab, more] = b.events.map((event) => event.detail)
  assert.equal(tab.isMore, undefined, 'a tab\'s detail is unchanged')
  assert.deepEqual(Object.keys(more).sort(), [...Object.keys(tab), 'isMore'].sort())
  assert.deepEqual([more.isMore, more.index, more.identifier, more.title, more.isPlusButton], [true, -1, '', 'More', false])
  assert.equal(more.context, tab.context)
})

test('the More title in the detail is the localized one', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount({ More: 'Mehr' })
  press(b, moreKey(b))
  t.mock.timers.tick(500)
  assert.equal(b.events[0].detail.title, 'Mehr')
})

test('a touch on More that ends early is a tap that opens the sheet, not a long press; a cancelled hold swallows nothing later', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount()
  press(b, moreKey(b))
  t.mock.timers.tick(200)
  b.cylOnTouchEnd()
  t.mock.timers.tick(1000)
  assert.deepEqual(names(b), [])
  tap(b, moreKey(b))
  assert.equal(b.cylOrdering().isOpen(), true, 'a tap opens the sheet')
  assert.equal(b.data.cylMoreOpen, false, 'and no card')
  b.cylFinishSheet('done')
  press(b, moreKey(b))
  t.mock.timers.tick(600)
  b.cylCloseMore()
  b.cylOnTouchCancel()
  tap(b, moreKey(b))
  assert.equal(b.cylOrdering().isOpen(), true, 'a cancelled touch clears the flag: the next tap opens the sheet')
})

test('while a card is open a hold on More starts no long press', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount()
  cardTap(b)
  assert.equal(b.data.cylMoreOpen, true)
  press(b, moreKey(b))
  t.mock.timers.tick(2000)
  assert.deepEqual(names(b), [])
})

test('only the lift of the long press on More is swallowed: a later tap with no touchstart (a reader activation) closes the card, the next opens the sheet', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount(undefined, { defer: true })
  press(b, moreKey(b))
  t.mock.timers.tick(500)
  b.flushQueries()
  b.cylOnTouchEnd()
  tap(b, moreKey(b))
  assert.equal(b.data.cylMoreOpen, true, 'the lift is swallowed')
  tap(b, moreKey(b))
  assert.equal(b.data.cylMoreOpen, false, 'the next tap, with no touch before it, is a plain tap: it closes the card')
  tap(b, moreKey(b))
  assert.equal(b.cylOrdering().isOpen(), true, 'and the one after opens the sheet')
})
