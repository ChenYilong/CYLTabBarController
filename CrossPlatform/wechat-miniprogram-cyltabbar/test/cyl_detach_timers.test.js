/**
 * [EN] A detach leaves no timer behind (a stray timer of at most 500 ms would outlive the component): after each state that arms one (the swallow of the lift of
 *      a long press, a press waiting to be recovered, the no-op window after a recovery, the catcher of a card that fades, the long press timer), the bar's detach
 *      leaves none pending; the card's detach leaves none either, mid-fade or in the no-op window of a recovered row. Run: `npm test`.
 * [CN] detach 之后不留下任何计时器（最长 500 ms 的游离计时器会比组件活得更久）：在每个会设置计时器的状态之后（长按抬起后的吞掉、等待补回的按压、补回之后的空操作窗口、
 *      卡片淡出期间的拦截层、长按计时器），TabBar 的 detach 之后没有待触发的计时器；卡片的 detach 也一样，无论处于淡出中还是补回某行之后的空操作窗口。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tap, moreKey } = require('./helpers/cyl_bar_harness')
const { cardLoad, cardMount } = require('./helpers/cyl_card_harness')
const { fakeClock } = require('./helpers/cyl_fake_clock')

const at = (key) => ({ currentTarget: { dataset: { key } } })
const rowsConfig = (n) => ({ ...configuration(n, {}), CYLTabBarControllerTabBarItemsAttributes: configuration(n, {}).CYLTabBarControllerTabBarItemsAttributes.map((item) => ({ ...item, CYLTabBarItemLongPressItems: [{ identifier: 'r1', title: 'Row 1' }] })) })

function withClock(run) {
  const clock = fakeClock()
  clock.install()
  try { return run(clock) } finally { clock.restore() }
}

test('a bar that detaches while the swallow of a lift tap is armed leaves no timer', () => withClock((clock) => {
  const definition = cylLoad()
  const b = cylMount(definition, configuration(4, {}))
  b.cylOnTouchStart(at('t1'))
  clock.tick(600)
  b.cylOnTouchEnd(at('t1'))
  assert.ok(clock.pending().length > 0, 'the swallow timer is armed')
  definition.lifetimes.detached.call(b)
  assert.deepEqual(clock.pending(), [], 'no timer outlives the bar')
}))

test('a bar that detaches while a press waits to be recovered leaves no timer', () => withClock((clock) => {
  const definition = cylLoad()
  const b = cylMount(definition, configuration(4, {}))
  b.cylOnTouchStart(at('t1'))
  clock.tick(400)
  b.cylOnTouchEnd(at('t1'))
  assert.ok(clock.pending().length > 0, 'the recovery waits')
  definition.lifetimes.detached.call(b)
  assert.deepEqual(clock.pending(), [])
}))

test('a bar that detaches in the no-op window after a recovery leaves no timer', () => withClock((clock) => {
  const definition = cylLoad()
  const b = cylMount(definition, configuration(4, {}))
  b.cylOnTouchStart(at('t1'))
  clock.tick(400)
  b.cylOnTouchEnd(at('t1'))
  clock.tick(60)
  assert.ok(clock.pending().length > 0, 'the no-op window is open')
  definition.lifetimes.detached.call(b)
  assert.deepEqual(clock.pending(), [])
}))

test('a bar that detaches while a long press timer runs leaves no timer', () => withClock((clock) => {
  const definition = cylLoad()
  const b = cylMount(definition, configuration(4, {}))
  b.cylOnTouchStart(at('t1'))
  clock.tick(100)
  assert.ok(clock.pending().length > 0, 'the long press timer runs')
  definition.lifetimes.detached.call(b)
  assert.deepEqual(clock.pending(), [])
}))

test('a bar that detaches while a card fades and the catcher stays leaves no timer', () => withClock((clock) => {
  const definition = cylLoad()
  const b = cylMount(definition, rowsConfig(5))
  tap(b, moreKey(b))
  b.flushQueries()
  b.cylCloseMore()
  assert.ok(clock.pending().length > 0, 'the fade and the catcher backstop wait')
  definition.lifetimes.detached.call(b)
  assert.deepEqual(clock.pending(), [])
}))

test('a bar that detaches in the no-op window of a catcher recovery leaves no timer', () => withClock((clock) => {
  const definition = cylLoad()
  const b = cylMount(definition, rowsConfig(5))
  tap(b, moreKey(b))
  b.flushQueries()
  b.cylOnCatcherTouchStart({ currentTarget: { dataset: { key: 'catcher' } } })
  clock.tick(400)
  b.cylOnCatcherTouchEnd({ currentTarget: { dataset: { key: 'catcher' } } })
  clock.tick(60)
  definition.lifetimes.detached.call(b)
  assert.deepEqual(clock.pending(), [])
}))

const cardProps = {
  open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
  metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
  items: [{ key: 'a', title: 'A', image: 'a.png', kind: 'normal', enabled: true }],
}

test('a card that detaches while it fades out leaves no timer', () => withClock((clock) => {
  const definition = cardLoad()
  const card = cardMount(definition, cardProps)
  card.setData({ open: false })
  card.cylSync()
  assert.equal(card.data.closing, true)
  assert.ok(clock.pending().length > 0, 'the fade timer waits')
  definition.lifetimes.detached.call(card)
  assert.deepEqual(clock.pending(), [])
}))

test('a card that detaches in the no-op window of a recovered row leaves no timer', () => withClock((clock) => {
  const definition = cardLoad()
  const card = cardMount(definition, cardProps)
  const target = { currentTarget: { dataset: { key: 'a', role: 'row' } } }
  card.cylOnTouchStart(target)
  clock.tick(400)
  card.cylOnTouchEnd(target)
  clock.tick(60)
  assert.ok(clock.pending().length > 0, 'the no-op window is open')
  definition.lifetimes.detached.call(card)
  assert.deepEqual(clock.pending(), [])
}))
