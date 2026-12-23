/**
 * [EN] The no-op window of the swallowed-tap recovery (`src/cyl-utils/cyl_tap_recovery.js`): a real tap that still comes after the recovery acted does nothing,
 *      also when a new touch began meanwhile, after a route change, and when the host's handler threw; it is meant for the control that was recovered, not for every
 *      control; a hold that ended, was cancelled or was exceeded leaves nothing behind for the next touch. The same on the bar and on the card. Run: `npm test`.
 * [CN] 被吞掉的 tap 的补回所开启的空操作窗口（`src/cyl-utils/cyl_tap_recovery.js`）：补回已动作之后才到的真实 tap 什么也不做，即使其间已开始新的触摸、发生了路由变化、
 *      或宿主的处理函数抛出了异常；它只针对被补回的那个控件，而不是所有控件；已结束、被取消或已超过长按的按住不会给下一次触摸留下任何东西。TabBar 与卡片都一样。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { CylTapRecovery, NOOP_MS } = require('../src/cyl-utils/cyl_tap_recovery')
const { cardLoad, cardMount } = require('./helpers/cyl_card_harness')
const { cylLoad, cylMount, configuration, tap } = require('./helpers/cyl_bar_harness')

const recovery = (acted, extra) => new CylTapRecovery((key) => { acted.push(key); if (extra) extra(key) })
const press = (r, t, key, ms) => { r.begin(key); t.mock.timers.tick(ms); r.end(key) }

test('begin runs the recovery it finds and keeps the no-op window that recovery opened', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const acted = []
  const r = recovery(acted)
  press(r, t, 'a', 345)
  t.mock.timers.tick(30)
  r.begin('b')
  assert.deepEqual(acted, ['a'], 'the new touch runs the pending recovery')
  t.mock.timers.tick(50)
  assert.equal(r.tap('a'), true, 'the late real tap of the first touch does nothing')
  t.mock.timers.tick(400)
  r.end('b')
  t.mock.timers.tick(60)
  assert.deepEqual(acted, ['a', 'b'], 'the late tap was not the tap of the new touch: that one is still recovered')
})

test('the no-op window is for the control that was recovered, once', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const acted = []
  const r = recovery(acted)
  press(r, t, 'a', 400)
  t.mock.timers.tick(60)
  assert.deepEqual(acted, ['a'])
  assert.equal(r.tap('b'), false, 'a tap on another control acts')
  assert.equal(r.tap('a'), true, 'the control that was recovered')
  assert.equal(r.tap('a'), false, 'the window is used up')
})

test('the no-op window ends after NOOP_MS: a tap just inside is a no-op, one just after is a tap', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const [after, expected] of [[NOOP_MS - 10, true], [NOOP_MS + 10, false]]) {
    const r = recovery([])
    press(r, t, 'a', 400)
    t.mock.timers.tick(60)
    t.mock.timers.tick(after)
    assert.equal(r.tap('a'), expected, `${after} ms after the recovery`)
  }
})

test('a handler that throws still leaves the no-op window, and begin still starts the new touch', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const acted = []
  let boom = true
  const r = recovery(acted, () => { if (boom) { boom = false; throw new Error('host') } })
  press(r, t, 'a', 400)
  assert.throws(() => t.mock.timers.tick(60), /host/)
  assert.equal(r.tap('a'), true, 'the late real tap does not act twice')
  boom = true
  press(r, t, 'c', 400)
  t.mock.timers.tick(20)
  assert.throws(() => r.begin('d'), /host/)
  t.mock.timers.tick(400)
  r.end('d')
  t.mock.timers.tick(60)
  assert.deepEqual(acted, ['a', 'c', 'd'], 'the touch that began while the handler threw is recovered')
})

test('abort ends the touch and drops a pending recovery but keeps the no-op window; dispose ends everything', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const acted = []
  const r = recovery(acted)
  press(r, t, 'a', 400)
  t.mock.timers.tick(60)
  r.abort()
  assert.equal(r.tap('a'), true, 'a route change does not let the late real tap act')
  r.begin('b')
  t.mock.timers.tick(400)
  r.abort()
  r.end('b')
  t.mock.timers.tick(200)
  assert.deepEqual(acted, ['a'], 'a touch aborted in the hold recovers nothing')
  press(r, t, 'c', 400)
  t.mock.timers.tick(60)
  r.dispose()
  assert.equal(r.tap('c'), false, 'dispose ends the window too')
  press(r, t, 'd', 400)
  r.dispose()
  t.mock.timers.tick(200)
  assert.deepEqual(acted, ['a', 'c'], 'and the pending recovery')
})

test('a hold left over from an earlier touch never reaches the next one', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const acted = []
  const r = recovery(acted)
  r.begin('a'); t.mock.timers.tick(500); r.exceed(); r.end('a')
  press(r, t, 'b', 400)
  t.mock.timers.tick(60)
  assert.deepEqual(acted, ['b'], 'a long press does not stop the recovery of every later hold')
  const third = []
  const r3 = recovery(third)
  r3.begin('a'); t.mock.timers.tick(200); r3.begin('b'); t.mock.timers.tick(145); r3.end('b'); t.mock.timers.tick(100)
  assert.deepEqual(third, [], 'the first touch\'s hold timer does not make the second one reach 340 ms')
  const fourth = []
  const r4 = recovery(fourth)
  r4.begin('a'); t.mock.timers.tick(400); r4.cancel(); r4.begin('b'); t.mock.timers.tick(10); r4.end('b'); t.mock.timers.tick(100)
  assert.deepEqual(fourth, [], 'a cancelled hold does not count for the next touch')
  const fifth = []
  const r5 = recovery(fifth)
  r5.begin('a'); t.mock.timers.tick(100); r5.end('a'); t.mock.timers.tick(300); r5.end('a'); t.mock.timers.tick(100)
  assert.deepEqual(fifth, [], 'the hold timer of a touch that ended stops')
})

const at = (key) => ({ currentTarget: { dataset: { key } } })
function listeners() {
  const registered = {}
  ;['AppRoute', 'AppHide', 'WindowResize'].forEach((name) => {
    registered[name] = []
    global.wx[`on${name}`] = (fn) => registered[name].push(fn)
    global.wx[`off${name}`] = (fn) => { registered[name] = registered[name].filter((candidate) => candidate !== fn) }
  })
  return registered
}
const selects = (b) => b.events.filter((event) => event.name === 'select').map((event) => event.detail.identifier)

test('the bar: a touch that starts in the 60 ms keeps the no-op window of the recovery it ran', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), configuration(4, {}))
  b.cylOnTouchStart(at('t1')); t.mock.timers.tick(345); b.cylOnTouchEnd(at('t1'))
  t.mock.timers.tick(30)
  b.cylOnTouchStart(at('t2'))
  t.mock.timers.tick(50)
  tap(b, 't1')
  assert.deepEqual(b.events.map((event) => event.name), ['select'], 'select of t1 once, no reselect')
  t.mock.timers.tick(400)
  b.cylOnTouchEnd(at('t2'))
  t.mock.timers.tick(60)
  assert.deepEqual(selects(b), ['t1', 't2'], 'the second touch is recovered as well')
})

test('the bar: a route change after a recovery does not let the late real tap act, and a tap on another tab does', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const registered = listeners()
  const b = cylMount(definition, configuration(4, {}))
  b.cylOnTouchStart(at('t1')); t.mock.timers.tick(400); b.cylOnTouchEnd(at('t1')); t.mock.timers.tick(60)
  registered.AppRoute.forEach((fn) => fn({}))
  t.mock.timers.tick(40)
  tap(b, 't1')
  assert.deepEqual(b.events.map((event) => event.name), ['select'], 'the late tap of the recovered tab')
  tap(b, 't2')
  assert.deepEqual(selects(b), ['t1', 't2'], 'a tap on another tab')
})

test('the bar: a host handler that throws in the recovery does not leave the next touch half started', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), configuration(4, {}))
  const original = b.triggerEvent
  let boom = true
  b.triggerEvent = (name, detail) => { original.call(b, name, detail); if (boom && name === 'select') { boom = false; throw new Error('host') } }
  b.cylOnTouchStart(at('t1')); t.mock.timers.tick(400); b.cylOnTouchEnd(at('t1')); t.mock.timers.tick(20)
  assert.throws(() => b.cylOnTouchStart(at('t2')), /host/)
  t.mock.timers.tick(400)
  b.cylOnTouchEnd(at('t2'))
  t.mock.timers.tick(60)
  assert.deepEqual(selects(b), ['t1', 't2'])
})

const open = (extra) => ({
  open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
  metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
  items: [{ key: 'a', title: 'First item', image: 'a.png', kind: 'normal', enabled: true }, { key: 'b', title: 'Second item', image: 'b.png', kind: 'normal', enabled: true }],
  ...extra,
})
const control = (key) => ({ currentTarget: { dataset: { role: 'row', key } } })
const chosen = (card) => card.events.filter((event) => event.name === 'choose').map((event) => event.detail.key)

test('the card: a touch that starts in the 60 ms keeps the no-op window of the recovery it ran', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const card = cardMount(cardLoad(), open())
  card.cylOnTouchStart(control('a')); t.mock.timers.tick(345); card.cylOnTouchEnd(control('a'))
  t.mock.timers.tick(30)
  card.cylOnTouchStart(control('b'))
  assert.deepEqual(chosen(card), ['a'])
  t.mock.timers.tick(50)
  card.cylOnRow({ type: 'tap', ...control('a') })
  assert.deepEqual(chosen(card), ['a'], 'the late real tap of the first touch does nothing')
  t.mock.timers.tick(400)
  card.cylOnTouchEnd(control('b'))
  t.mock.timers.tick(60)
  assert.deepEqual(chosen(card), ['a', 'b'])
})

test('the card: a touch that began on a card that has closed recovers nothing on the card that opens next', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const card = cardMount(cardLoad(), open())
  card.cylOnTouchStart(control('a'))
  t.mock.timers.tick(400)
  card.setData({ open: false })
  t.mock.timers.tick(400)
  card.setData({ open: true })
  card.cylOnTouchEnd(control('a'))
  t.mock.timers.tick(200)
  assert.deepEqual(chosen(card), [], 'a lift with no touchstart on this card')
})

// [EN] A touch on the same control that starts in the 60 ms keeps the window for the late native tap of the first touch, but not for its own tap: once it has ended,
//      the tap that follows is its own and acts.
// [CN] 在 60 ms 内于同一控件开始的触摸，会为第一次触摸迟到的原生 tap 保留窗口，但不会为自己的 tap 保留：它结束之后到来的 tap 是它自己的，要执行。
test('a touch on the same control that starts in the 60 ms: the late tap of the first touch is a no-op, the tap of the new touch is not', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const acted = []
  const r = recovery(acted)
  press(r, t, 'a', 400)
  t.mock.timers.tick(30)
  r.begin('a')
  assert.deepEqual(acted, ['a'])
  t.mock.timers.tick(20)
  assert.equal(r.tap('a'), true, 'the late tap of the first touch, during the new touch')
  r.end('a')
  assert.equal(r.tap('a'), false, 'the tap of the new touch acts')
})

test('a touch on the same control that ends before any late tap comes: its own tap is not swallowed by the window', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const acted = []
  const r = recovery(acted)
  press(r, t, 'a', 400)
  t.mock.timers.tick(30)
  r.begin('a')
  t.mock.timers.tick(50)
  r.end('a')
  assert.equal(r.tap('a'), false, 'its own tap acts')
  assert.deepEqual(acted, ['a'], 'a short touch is no recovery')
})

test('the bar: a second touch on the same tab within 60 ms of a recovered hold gives its own tap', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), configuration(4, {}))
  b.cylOnTouchStart(at('t1')); t.mock.timers.tick(400); b.cylOnTouchEnd(at('t1'))
  t.mock.timers.tick(30)
  b.cylOnTouchStart(at('t1'))
  t.mock.timers.tick(50)
  b.cylOnTouchEnd(at('t1'))
  tap(b, 't1')
  assert.deepEqual(b.events.map((event) => event.name).slice(0, 2), ['select', 'reselect'], 'the recovered hold selects, the own tap of the second touch reselects')
})

// [EN] A host handler that throws inside the recovery that a new touch runs must not cost that touch its long press; one that detaches the bar there leaves a bar that emits nothing.
// [CN] 宿主处理函数在新触摸所执行的补回中抛出异常，不能让这次触摸丢失长按；若它在那里使 TabBar detached，则 TabBar 不再发出任何事件。
test('the bar: a host handler that throws in the recovery does not cost the next touch its long press', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), configuration(4, {}))
  const original = b.triggerEvent
  let boom = true
  b.triggerEvent = (name, detail) => { original.call(b, name, detail); if (boom && name === 'select') { boom = false; throw new Error('host') } }
  b.cylOnTouchStart(at('t1')); t.mock.timers.tick(400); b.cylOnTouchEnd(at('t1')); t.mock.timers.tick(20)
  assert.throws(() => b.cylOnTouchStart(at('t2')), /host/)
  t.mock.timers.tick(600)
  assert.deepEqual(b.events.map((event) => `${event.name}:${event.detail.identifier}`), ['select:t1', 'longpress:t2'], 'the held touch is a long press')
})

test('the bar: a host handler that detaches the bar in the recovery leaves a bar that emits no long press', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const b = cylMount(definition, configuration(4, {}))
  const original = b.triggerEvent
  b.triggerEvent = (name, detail) => { original.call(b, name, detail); if (name === 'select') { definition.lifetimes.detached.call(b) } }
  b.cylOnTouchStart(at('t1')); t.mock.timers.tick(400); b.cylOnTouchEnd(at('t1')); t.mock.timers.tick(20)
  b.cylOnTouchStart(at('t2'))
  t.mock.timers.tick(600)
  assert.deepEqual(b.events.map((event) => `${event.name}:${event.detail.identifier}`), ['select:t1'], 'a detached bar emits no long press')
})

// [EN] The no-op window is for a real tap of the recovered touch: a select that the bar makes itself (a row of the More card, a key) is no such tap and acts.
// [CN] 空操作窗口只针对被补回的那次触摸的真实 tap：TabBar 自己发起的选中（More 卡片的行、按键）不是这样的 tap，照常执行。
test('the bar: a programmatic select of the recovered tab, or a call without a tap event, is not swallowed by the window', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), configuration(4, {}))
  b.cylOnTouchStart(at('t1')); t.mock.timers.tick(400); b.cylOnTouchEnd(at('t1')); t.mock.timers.tick(60)
  tap(b, 't2')
  b.cylOnTap({ type: 'tap', synthetic: true, currentTarget: { dataset: { key: 't1' } } })
  assert.deepEqual(selects(b), ['t1', 't2', 't1'], 'a row of the card that selects the recovered tab back acts')
  const c = cylMount(cylLoad(), configuration(4, {}))
  c.cylOnTouchStart(at('t1')); t.mock.timers.tick(400); c.cylOnTouchEnd(at('t1')); t.mock.timers.tick(60)
  c.cylOnTap({ currentTarget: { dataset: { key: 't1' } } })
  assert.deepEqual(c.events.map((event) => event.name), ['select', 'reselect'], 'a call with no tap event acts')
})
