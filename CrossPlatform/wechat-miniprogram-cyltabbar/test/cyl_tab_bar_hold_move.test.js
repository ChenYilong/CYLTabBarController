/**
 * [EN] A finger that slides a little during a long press (docs/Tab-Card.md, Behavior): a move of less than 10 px from where the touch began, on both axes, keeps the long press (iOS allows 10 pt), so a
 *      hold on "More" still opens the card of the folded tabs and its lift opens no sheet, and a hold on a tab with rows still opens its card; a longer move ends it, a call with no event ends it as
 *      before, and any touchmove ends the recovery of a swallowed tap. "More" that goes away during the hold sends no `longpress`, as a tab that goes away sends none. Run: `npm test`.
 * [CN] 长按期间手指轻微滑动（docs/Tab-Card.md，Behavior）：相对触摸起点在两个方向上移动不足 10 px 时长按保持有效（iOS 允许 10 pt），因此按住「More」仍会打开折叠 Tab 的卡片，其抬起不打开面板，
 *      按住有行的 Tab 仍会打开它的卡片；移动更远则结束长按，不带事件的调用与以前一样结束长按，任何 touchmove 都会结束被吞掉的 tap 的补回。按住期间「More」消失时不发出 `longpress`，
 *      与消失的 Tab 相同。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey } = require('./helpers/cyl_bar_harness')

const names = (b) => b.events.map((event) => event.name)
const mount = (properties, options) => cylMount(cylLoad(), { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 1 ? { longPressItems: [{ identifier: 'a', title: 'A' }] } : {})) }, properties, options)
const at = (key, x, y, id = 1) => ({ currentTarget: { dataset: { key } }, changedTouches: [{ identifier: id, clientX: x, clientY: y }], touches: [{ identifier: id, clientX: x, clientY: y }] })
const slide = (x, y, id = 1) => ({ touches: [{ identifier: id, clientX: x, clientY: y }] })

test('a hold on More with a slide of 1 px opens the card, not the sheet; the lift opens no sheet', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount(undefined, { defer: true })
  b.cylOnTouchStart(at(moreKey(b), 100, 700))
  t.mock.timers.tick(100)
  b.cylOnTouchMove(slide(101, 700))
  t.mock.timers.tick(400)
  assert.deepEqual(names(b), ['longpress'])
  b.flushQueries()
  assert.equal(b.data.cylMoreOpen, true, 'the card of the folded tabs')
  b.cylOnTouchEnd()
  tap(b, moreKey(b))
  assert.equal(b.cylOrdering().isOpen(), false, 'the lift of the long press opens no sheet')
  assert.equal(b.data.cylMoreOpen, true)
})

test('a slide of 9 px on both axes keeps the long press, of 10 px on either axis ends it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const cases = [[109, 709, true], [91, 691, true], [110, 700, false], [100, 710, false], [90, 700, false], [100, 690, false]]
  for (const [x, y, kept] of cases) {
    const b = mount()
    b.cylOnTouchStart(at('t1', 100, 700))
    t.mock.timers.tick(100)
    b.cylOnTouchMove(slide(x, y))
    t.mock.timers.tick(500)
    assert.deepEqual(names(b), kept ? ['longpress'] : [], `${x},${y}`)
  }
})

test('the distance is from where the touch began, not from the last move: small steps that add up end the long press', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount()
  b.cylOnTouchStart(at('t1', 100, 700))
  for (const x of [104, 108, 112]) {
    t.mock.timers.tick(50)
    b.cylOnTouchMove(slide(x, 700))
  }
  t.mock.timers.tick(600)
  assert.deepEqual(names(b), [])
})

test('only the finger that began the touch counts: a move of another finger far away does not end it, a call with no event ends it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const other = mount()
  other.cylOnTouchStart(at('t1', 100, 700, 1))
  other.cylOnTouchMove({ touches: [{ identifier: 1, clientX: 100, clientY: 700 }, { identifier: 2, clientX: 300, clientY: 100 }] })
  t.mock.timers.tick(600)
  assert.deepEqual(names(other), ['longpress'])
  const none = mount()
  none.cylOnTouchStart(at('t1', 100, 700))
  none.cylOnTouchMove()
  t.mock.timers.tick(600)
  assert.deepEqual(names(none), [], 'no event, no way to tell: it ends, as before')
  const bare = mount()
  bare.cylOnTouchStart({ currentTarget: { dataset: { key: 't1' } } })
  bare.cylOnTouchMove(slide(105, 700))
  t.mock.timers.tick(600)
  assert.deepEqual(names(bare), [], 'a touch with no position cannot be compared: it ends')
})

test('a hold with another finger first: the other finger far away is not the finger of the hold, whatever its place in the list', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount()
  b.cylOnTouchStart(at('t1', 100, 700, 1))
  b.cylOnTouchMove({ touches: [{ identifier: 2, clientX: 300, clientY: 100 }, { identifier: 1, clientX: 100, clientY: 700 }] })
  t.mock.timers.tick(600)
  assert.deepEqual(names(b), ['longpress'])
})

test('any touchmove still ends the recovery of a swallowed tap, however small', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount()
  b.cylOnTouchStart(at(moreKey(b), 100, 700))
  t.mock.timers.tick(345)
  b.cylOnTouchMove(slide(101, 700))
  b.cylOnTouchEnd()
  t.mock.timers.tick(100)
  assert.equal(b.cylOrdering().isOpen(), false, 'a touch that moved is no tap: no sheet from a recovery')
  assert.deepEqual(names(b), [])
})

test('More that goes away during the hold sends no longpress, as a tab that goes away sends none', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount()
  b.cylOnTouchStart(at(moreKey(b), 100, 700))
  t.mock.timers.tick(200)
  b.setData({ hiddenIdentifiers: ['t4'] })
  assert.equal(b.data.cylSlots.some((slot) => slot.isMore), false, 'the bar has no More now')
  t.mock.timers.tick(400)
  assert.deepEqual(names(b), [])
  const tab = mount()
  tab.cylOnTouchStart(at('t1', 100, 700))
  t.mock.timers.tick(200)
  tab.setData({ hiddenIdentifiers: ['t1'] })
  t.mock.timers.tick(400)
  assert.deepEqual(names(tab), [])
})
