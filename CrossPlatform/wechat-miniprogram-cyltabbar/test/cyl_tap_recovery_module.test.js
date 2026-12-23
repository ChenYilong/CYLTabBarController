/**
 * [EN] The module of the swallowed-tap recovery (`src/cyl-utils/cyl_tap_recovery.js`) on its own, and the places the bar and the card must leave to it: nothing acts for an
 *      owner that is gone or closing, a late real tap on the veil is a no-op as on a row, a move or a cancel after the lift still drops the recovery, and a detached card takes
 *      nothing. Run: `npm test`.
 * [CN] 被吞掉的 tap 的补回模块（`src/cyl-utils/cyl_tap_recovery.js`）本身，以及 TabBar 与卡片必须交给它的几处：所有者已消失或正在关闭时不做任何事、遮罩上迟到的真实 tap 与行上一样是空操作、
 *      抬起之后的移动或取消仍会放弃补回、已 detached 的卡片不接受任何输入。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { CylTapRecovery, HOLD_MS, WAIT_MS, NOOP_MS } = require('../src/cyl-utils/cyl_tap_recovery')
const { cardLoad, cardMount } = require('./helpers/cyl_card_harness')
const { cylLoad, cylMount, configuration } = require('./helpers/cyl_bar_harness')

test('the constants are the bounds of the doc: 340 ms of hold, 60 ms of waiting, 500 ms of no-op', () => {
  assert.deepEqual([HOLD_MS, WAIT_MS, NOOP_MS], [340, 60, 500])
})

test('the module acts once for an active owner and never for an inactive one', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const acted = []
  let active = true
  const recovery = new CylTapRecovery((key) => acted.push(key), () => active)
  recovery.begin('a'); t.mock.timers.tick(400); recovery.end('a'); t.mock.timers.tick(60)
  assert.deepEqual(acted, ['a'])
  active = false
  recovery.begin('b'); t.mock.timers.tick(400); recovery.end('b'); t.mock.timers.tick(200)
  assert.deepEqual(acted, ['a'], 'an owner that is not active when the touch ends')
  active = true
  recovery.begin('c'); t.mock.timers.tick(400); recovery.end('c')
  active = false
  t.mock.timers.tick(200)
  assert.deepEqual(acted, ['a'], 'an owner that stops being active in the 60 ms')
})

test('the module: the lift key wins, the start key is the fallback, and abort drops a pending recovery', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const acted = []
  const recovery = new CylTapRecovery((key) => acted.push(key))
  recovery.begin('a'); t.mock.timers.tick(400); recovery.end('b'); t.mock.timers.tick(60)
  recovery.begin('a'); t.mock.timers.tick(400); recovery.end(); t.mock.timers.tick(60)
  assert.deepEqual(acted, ['b', 'a'])
  recovery.begin('c'); t.mock.timers.tick(400); recovery.end('c'); recovery.abort(); t.mock.timers.tick(200)
  assert.deepEqual(acted, ['b', 'a'])
})

const card = () => cardMount(cardLoad(), {
  open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
  metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
  items: [{ key: 'a', title: 'First item', image: 'a.png', kind: 'normal', enabled: true }],
})
const names = (c) => c.events.map((event) => event.name)
const at = (key) => ({ currentTarget: { dataset: { key, role: key === 'veil' || key === 'close' ? key : 'row' } } })

test('a late real tap on the veil does not close the card a second time', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const c = card()
  c.cylOnTouchStart(at('veil')); t.mock.timers.tick(400); c.cylOnTouchEnd(at('veil')); t.mock.timers.tick(60)
  assert.deepEqual(names(c), ['close'])
  c.cylOnVeil({ type: 'tap', ...at('veil') })
  assert.deepEqual(names(c), ['close'], 'the late tap is a no-op')
})

test('a move or a cancel after the lift, in the 60 ms, drops the recovery', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const handler of ['cylOnTouchMove', 'cylOnTouchCancel']) {
    const c = card()
    c.cylOnTouchStart(at('a')); t.mock.timers.tick(400); c.cylOnTouchEnd(at('a'))
    c[handler]()
    t.mock.timers.tick(200)
    assert.deepEqual(names(c), [], handler)
  }
})

test('a detached card takes no touch and recovers nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cardLoad()
  const c = cardMount(definition, { open: true, anchor: { x: 100, y: 700, width: 78, height: 48 }, metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 }, items: [{ key: 'a', title: 'First item', image: 'a.png', kind: 'normal', enabled: true }] })
  c.cylOnTouchStart(at('a')); t.mock.timers.tick(400); c.cylOnTouchEnd(at('a'))
  definition.lifetimes.detached.call(c)
  t.mock.timers.tick(200)
  assert.deepEqual(names(c), [], 'a recovery waiting at detach')
  c.cylOnTouchStart(at('a')); t.mock.timers.tick(400); c.cylOnTouchEnd(at('a')); t.mock.timers.tick(200)
  assert.deepEqual(names(c), [], 'a touch after detach')
})

test('a bar whose model is gone in the 60 ms recovers nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), configuration(4, null))
  b.cylOnTouchStart(at('t1')); t.mock.timers.tick(400); b.cylOnTouchEnd()
  b.cylModel = null
  const before = b.events.length
  t.mock.timers.tick(200)
  assert.equal(b.events.length, before)
})

// ---------------------------------------------------------------------------------------------------------------------------------------------------
// [EN] Two fingers: only the last finger that landed counts, by its identifier, in the module and in the card. [CN] 两根手指：只有最后落下的那根手指按其标识计数，模块与卡片都是如此。
// ---------------------------------------------------------------------------------------------------------------------------------------------------

test('the module: only the last finger that landed counts; the lift of another finger acts for nothing; a caller without identifiers acts as before', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { touchId } = require('../src/cyl-utils/cyl_tap_recovery')
  assert.equal(touchId({ changedTouches: [{ identifier: 7 }], touches: [{ identifier: 3 }] }), 7)
  assert.equal(touchId({ touches: [{ identifier: 3 }] }), 3)
  assert.equal(touchId({}), undefined)
  assert.equal(touchId(undefined), undefined)
  const acted = []
  const recovery = new CylTapRecovery((key) => acted.push(key))
  recovery.begin('a', 1); recovery.begin('b', 2); t.mock.timers.tick(400)
  recovery.end('a', 1); t.mock.timers.tick(200)
  assert.deepEqual(acted, [], 'the first finger lifts: nothing')
  recovery.end('b', 2); t.mock.timers.tick(60)
  assert.deepEqual(acted, ['b'], 'the last finger acts for its own control')
  recovery.begin('c'); t.mock.timers.tick(400); recovery.end('c', 5); t.mock.timers.tick(60)
  assert.deepEqual(acted, ['b', 'c'], 'a start without an identifier takes any lift')
  recovery.begin('d', 1); t.mock.timers.tick(400); recovery.end('d'); t.mock.timers.tick(60)
  assert.deepEqual(acted, ['b', 'c', 'd'], 'a lift without an identifier takes any start')
})

test('the card: a first finger that moved is not recovered when a second finger rests and the first lifts; the last finger still acts', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const c = card()
  const finger = (key, id) => ({ ...at(key), changedTouches: [{ identifier: id }], touches: [{ identifier: id }] })
  c.cylOnTouchStart(finger('a', 1))
  c.cylOnTouchMove()
  c.cylOnTouchStart(finger('close', 2))
  t.mock.timers.tick(345)
  c.cylOnTouchEnd(finger('a', 1))
  t.mock.timers.tick(200)
  assert.deepEqual(names(c), [], 'the lift of the moved finger chooses nothing')
  c.cylOnTouchEnd(finger('close', 2))
  t.mock.timers.tick(60)
  assert.deepEqual(names(c), ['close'], 'the last finger acts for its own control')
})
