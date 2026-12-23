/**
 * [EN] A long press on "More", as built (docs/Tab-Card.md, Behavior and PlusButton-Symmetry.md, E23: to change when the More sheet lands,
 *      when it is to open the folded-tab card): the bar emits `longpress` for More too, with the detail of a tab and `isMore: true`, `index: -1`, `identifier: ''` and the More title;
 *      no card opens, and the lift that follows (the tap of the finished press) opens none either. A plain tap on More still opens its card.
 *      This is the behaviour as built; it is to change when the More sheet lands (a long press on More is then to open the folded-tab card).
 *      Run: `npm test`.
 * [CN] 长按「More」的当前实现（docs/Tab-Card.md Behavior 与 PlusButton-Symmetry.md E23：More 弹层落地后将改变，届时将打开折叠 Tab 的卡片）：TabBar 对 More 同样
 *      发出 `longpress`，详情为 Tab 的详情加上 `isMore: true`、`index: -1`、`identifier: ''` 与 More 的标题；不打开卡片，之后的抬起（已完成长按的 tap）也不会打开卡片。
 *      对 More 的普通点击仍会打开其卡片。这是当前的实现；More 弹层落地后将改变（长按 More 将打开折叠 Tab 的卡片）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey } = require('./helpers/cyl_bar_harness')

const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const names = (b) => b.events.map((event) => event.name)
const mount = (strings, options) => cylMount(cylLoad(), { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 1 ? { longPressItems: [{ identifier: 'a', title: 'A' }] } : {})) }, strings ? { strings } : undefined, options)

test('a long press on More, as built, emits longpress with the detail of a tab plus isMore, opens no card, and its lift opens none', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount(undefined, { defer: true })
  press(b, moreKey(b))
  t.mock.timers.tick(499)
  assert.deepEqual(names(b), [], 'not before the long press duration')
  t.mock.timers.tick(1)
  assert.deepEqual(names(b), ['longpress'])
  assert.deepEqual(b.data.cylMoreOpen || b.data.cylPressOpen, false, 'no card')
  b.cylOnTouchEnd()
  tap(b, moreKey(b))
  assert.deepEqual([b.data.cylMoreOpen, b.data.cylPressOpen], [false, false], 'the lift of the press opens no More card')
  assert.deepEqual(b.cylQueryQueue, [], 'and asks for no frame')
  press(b, moreKey(b))
  b.cylOnTouchEnd()
  tap(b, moreKey(b))
  b.flushQueries()
  assert.equal(b.data.cylMoreOpen, true, 'the next plain tap opens it')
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

test('a touch on More that ends early is a tap, not a long press; a held touch that slides off swallows nothing later', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount()
  press(b, moreKey(b))
  t.mock.timers.tick(200)
  b.cylOnTouchEnd()
  t.mock.timers.tick(1000)
  assert.deepEqual(names(b), [])
  tap(b, moreKey(b))
  assert.equal(b.data.cylMoreOpen, true)
  b.cylCloseMore()
  press(b, moreKey(b))
  t.mock.timers.tick(600)
  b.cylOnTouchCancel()
  tap(b, moreKey(b))
  assert.equal(b.data.cylMoreOpen, true, 'a cancelled touch clears the flag: the next tap opens the card')
})

test('while a card is open a hold on More starts no long press', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount()
  tap(b, moreKey(b))
  assert.equal(b.data.cylMoreOpen, true)
  press(b, moreKey(b))
  t.mock.timers.tick(2000)
  assert.deepEqual(names(b), [])
})

test('only the lift of the long press on More is swallowed: a later tap with no touchstart (a reader activation) opens the card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount(undefined, { defer: true })
  press(b, moreKey(b))
  t.mock.timers.tick(500)
  b.cylOnTouchEnd()
  tap(b, moreKey(b))
  b.flushQueries()
  assert.equal(b.data.cylMoreOpen, false, 'the lift is swallowed')
  tap(b, moreKey(b))
  b.flushQueries()
  assert.equal(b.data.cylMoreOpen, true, 'the next tap, with no touch before it, is a plain tap')
})
