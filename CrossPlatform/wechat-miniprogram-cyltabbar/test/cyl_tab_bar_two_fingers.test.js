/**
 * [EN] Two fingers on the bar (docs/Tab-Card.md, Limits of the Mini Program code): only the last finger that landed counts for the recovery of a swallowed tap, by its identifier, on a
 *      slot and on the catcher (a first finger that slid off "More", or whose long press fired, does not act when a second finger rests and the first lifts); a finished long press on "More"
 *      is still held by its own finger when a second finger lands on another item (its lift opens no sheet); a long press timer that fires under an open sheet starts no long press; a
 *      Restore that arrives after the sheet closed does nothing. Run: `npm test`.
 * [CN] TabBar 上的两根手指（docs/Tab-Card.md，Limits of the Mini Program code）：被吞掉的 tap 的补回只认最后落下的那根手指（按其标识），槽位与捕获层都是如此（滑出「More」的第一根手指，
 *      或其长按已触发的第一根手指，在第二根手指停住、第一根抬起时不执行动作）；「More」上已完成的长按在第二根手指落在其他项上时仍由它自己的手指持有（其抬起不打开面板）；
 *      在打开的面板下触发的长按计时器不开始长按；面板关闭之后才到的「还原」什么也不做。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey, cardTap } = require('./helpers/cyl_bar_harness')
const { PROPOSED_DEFAULT_KEY } = require('../src/cyl-utils/cyl_more_sheet_session')

// [EN] The recovery waits 60 ms for a tap; the flag that swallows the tap of a long press lives 400 ms. [CN] 补回等待 tap 60 ms；吞掉长按之后 tap 的标记存活 400 ms。
const WAIT = 60
const CYL_SWALLOW = 400
const ITEMS = () => [{ identifier: 'first', title: 'First item' }]
const names = (b) => b.events.map((event) => event.name)
const finger = (id, key, extra) => ({ currentTarget: { dataset: { key } }, changedTouches: [{ identifier: id, clientX: 100, clientY: 700 }], touches: [{ identifier: id, clientX: 100, clientY: 700 }], ...extra })
const both = (first, second, key) => ({ currentTarget: { dataset: { key } }, changedTouches: [{ identifier: second, clientX: 300, clientY: 700 }], touches: [{ identifier: first, clientX: 100, clientY: 700 }, { identifier: second, clientX: 300, clientY: 700 }] })
const moreBar = (options) => cylMount(cylLoad(), configuration(5, {}), undefined, options)
const pressBar = () => cylMount(cylLoad(), { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }, undefined, { defer: true })

test('two fingers: a first finger that slid off More does not open the sheet when a second finger rests and the first lifts', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  const more = moreKey(b)
  b.cylOnTouchStart(finger(1, more))
  t.mock.timers.tick(30)
  b.cylOnTouchMove({ touches: [{ identifier: 1, clientX: 100, clientY: 640 }] })
  b.cylOnTouchStart(both(1, 2, 't1'))
  t.mock.timers.tick(345)
  b.cylOnTouchEnd(finger(1, more))
  t.mock.timers.tick(200)
  assert.equal(b.data.cylSheetOpen, false, 'no sheet')
  assert.deepEqual(names(b), [])
})

test('two fingers: a first finger whose long press fired does not select its tab when a second finger rests and the first lifts', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  b.cylOnTouchStart(finger(1, 't3'))
  t.mock.timers.tick(510)
  assert.deepEqual(names(b), ['longpress'])
  b.cylOnTouchStart(both(1, 2, 't1'))
  t.mock.timers.tick(345)
  b.cylOnTouchEnd(finger(1, 't3'))
  t.mock.timers.tick(200)
  assert.deepEqual(names(b), ['longpress'], 'the lift of the long press is no select')
})

test('a tap of another finger on another item is its own while a long press is held: it selects, it is not swallowed', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  b.cylOnTouchStart(finger(1, 't3'))
  t.mock.timers.tick(510)
  assert.deepEqual(names(b), ['longpress'])
  b.cylOnTouchStart(both(1, 2, 't1'))
  b.cylOnTouchEnd(finger(2, 't1'))
  tap(b, 't1')
  assert.deepEqual(b.events.filter((event) => event.name === 'select').map((event) => event.detail.identifier), ['t1'])
})

test('two fingers: on the catcher only the last finger counts', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar({ defer: true })
  cardTap(b)
  b.flushQueries()
  assert.equal(b.data.cylMoreOpen, true)
  b.cylOnCatcherTouchStart(finger(1, 'catcher'))
  b.cylOnCatcherTouchMove()
  b.cylOnCatcherTouchStart(finger(2, 'catcher'))
  t.mock.timers.tick(345)
  b.cylOnCatcherTouchEnd(finger(1, 'catcher'))
  t.mock.timers.tick(200)
  assert.equal(b.data.cylMoreOpen, true, 'the lift of the first finger closes nothing')
  b.cylOnCatcherTouchEnd(finger(2, 'catcher'))
  t.mock.timers.tick(WAIT)
  assert.equal(b.data.cylMoreOpen, false, 'the last finger closes it')
})

test('a finished long press on More is held by its own finger: a second finger on another item does not turn its lift into a tap on More', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar({ defer: true })
  const more = moreKey(b)
  b.cylOnTouchStart(finger(1, more))
  t.mock.timers.tick(510)
  assert.deepEqual(names(b), ['longpress'], 'the frame is still being measured')
  b.cylOnTouchStart(both(1, 2, 't1'))
  b.cylOnTouchEnd(finger(1, more))
  tap(b, more)
  assert.equal(b.data.cylSheetOpen, false, 'its lift opens no sheet')
  b.flushQueries()
  assert.equal(b.data.cylMoreOpen, true, 'the card the long press asked for opens')
  // [EN] Without a second finger a later tap on More is a tap again. [CN] 没有第二根手指时，之后对 More 的点击又是点击。
  b.cylCloseMore()
  b.cylOnTouchStart(finger(1, 't1'))
  b.cylOnTouchEnd(finger(1, 't1'))
  t.mock.timers.tick(CYL_SWALLOW)
  tap(b, more)
  assert.equal(b.data.cylSheetOpen, true)
})

test('a long press timer that fires under an open sheet starts no long press and no card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = pressBar()
  const more = moreKey(b)
  b.cylOnTouchStart(finger(1, more))
  t.mock.timers.tick(80)
  b.cylOnTouchEnd(finger(1, more))
  t.mock.timers.tick(5)
  b.cylOnTouchStart(finger(2, 't1'))
  t.mock.timers.tick(15)
  tap(b, more)
  assert.equal(b.data.cylSheetOpen, true, 'the late tap on More opened the sheet')
  t.mock.timers.tick(700)
  b.flushQueries()
  assert.deepEqual(names(b), [], 'no longpress under the sheet')
  assert.equal(b.data.cylPressOpen, false, 'no card under the sheet')
})

test('a Restore that arrives after the sheet closed does nothing: the saved order and the bar stay as Done left them', () => {
  const definition = cylLoad()
  global.wx.setStorageSync(PROPOSED_DEFAULT_KEY, JSON.stringify(['t0', 't2', 't3', 't1', 't4']))
  const b = cylMount(definition, configuration(5, {}))
  tap(b, moreKey(b))
  b.cylOnSheetClose({ detail: { route: 'done' } })
  const shown = b.data.cylSlots.map((slot) => slot.key)
  b.cylOnSheetRestore()
  assert.equal(global.wx.cylTestStorage.stored.has(PROPOSED_DEFAULT_KEY), true, 'the saved order stays')
  assert.deepEqual(b.events.filter((event) => event.name === 'reorder'), [], 'nothing is reported')
  assert.deepEqual(b.data.cylSlots.map((slot) => slot.key), shown)
})
