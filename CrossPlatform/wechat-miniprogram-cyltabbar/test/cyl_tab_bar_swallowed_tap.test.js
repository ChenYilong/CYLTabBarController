/**
 * [EN] A tap WeChat swallowed. A host that binds `bind:longpress` on the bar makes WeChat fire its own native longpress at about 350 ms and send no
 *      `tap` after it, while the bar's own timer (`CYLTabBarControllerTabBarItemLongPressDuration`, 0.5 s) has not fired: a press held 355 to 500
 *      ms gave no select, no longpress, a red title. The bar recovers it: the touch ends unmoved after at least 340 ms and before the long press
 *      duration, and no `tap` has come since its touchstart: 60 ms later the bar acts as a tap, once. A real tap in between (or later) does not act
 *      twice; a hold of the long press duration or more keeps its behaviour (`longpress`, the tap swallowed); a move, a cancel or a touch that
 *      ends early recovers nothing. Run: `npm test`.
 * [CN] 被微信吞掉的 tap。宿主在 TabBar 上绑定 `bind:longpress` 时，微信在约 350 ms 触发自己的原生 longpress，且之后不再发送 `tap`，而 TabBar 自己的
 *      计时器（`CYLTabBarControllerTabBarItemLongPressDuration`，0.5 s）尚未触发：按住 355 到 500 ms 既没有 select、也没有 longpress，标题变红。TabBar 补回这次点击：
 *      触摸未移动、按住至少 340 ms 且不足长按时长就结束，且自 touchstart 起没有 `tap`：60 ms 后按点击处理，只处理一次。其间（或之后）真正的 tap 不会重复处理；
 *      按住达到长按时长的保持原行为（`longpress`，tap 被吞掉）；移动、取消或过早结束的触摸不补回任何点击。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { DIR, cylLoad, cylMount, configuration, tabs, tap, moreKey, cardTap } = require('./helpers/cyl_bar_harness')
const wxml = require('./helpers/wxml')

const names = (b) => b.events.map((event) => event.name)
const start = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const end = (b) => b.cylOnTouchEnd()
// [EN] The handler the template binds to `touchmove`, whatever its name. [CN] 模板绑定到 `touchmove` 的处理函数，无论其名称。
const slotNode = wxml.find(wxml.readTemplate(path.join(DIR, 'index.wxml')), (node) => 'bindtouchmove' in node.attrs)
const move = (b) => b[slotNode.attrs.bindtouchmove]({ touches: [{ clientX: 40, clientY: 800 }] })
const mount = (n = 4, plus = null, more) => {
  const definition = cylLoad()
  return { definition, b: cylMount(definition, configuration(n, plus, more)) }
}
const hold = (t, b, key, ms) => { start(b, key); t.mock.timers.tick(ms); end(b) }

test('a press held 400 ms with no tap from WeChat selects the tab once, 60 ms after the touch ends', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = mount()
  hold(t, b, 't1', 400)
  assert.deepEqual(names(b), [], 'not before the 60 ms')
  t.mock.timers.tick(59)
  assert.deepEqual(names(b), [])
  t.mock.timers.tick(1)
  assert.deepEqual(names(b), ['select'])
  assert.equal(b.data.selectedIdentifier, 't1')
  t.mock.timers.tick(2000)
  assert.deepEqual(names(b), ['select'], 'once')
})

test('the lower bound is 340 ms of hold and the upper bound the long press duration', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const [ms, expected] of [[100, []], [339, []], [340, ['select']], [499, ['select']], [500, ['longpress']], [800, ['longpress']]]) {
    const { b } = mount()
    hold(t, b, 't1', ms)
    t.mock.timers.tick(200)
    assert.deepEqual(names(b), expected, `a hold of ${ms} ms`)
  }
})

test('a native tap that arrives in the 60 ms acts once, and none follows', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = mount()
  hold(t, b, 't1', 400)
  t.mock.timers.tick(10)
  tap(b, 't1')
  t.mock.timers.tick(500)
  assert.deepEqual(names(b), ['select'])
})

test('a native tap that arrives after the recovery does not act twice', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = mount()
  hold(t, b, 't1', 400)
  t.mock.timers.tick(80)
  assert.deepEqual(names(b), ['select'])
  tap(b, 't1')
  assert.deepEqual(names(b), ['select'], 'a second select or a reselect would be a double tap')
  t.mock.timers.tick(2000)
  assert.deepEqual(names(b), ['select'])
})

test('the recovery leaves the next touch alone: a plain tap after it acts as a tap', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = mount()
  hold(t, b, 't1', 400)
  t.mock.timers.tick(80)
  start(b, 't1')
  end(b)
  tap(b, 't1')
  assert.deepEqual(names(b), ['select', 'reselect'])
  t.mock.timers.tick(2000)
  assert.deepEqual(names(b), ['select', 'reselect'])
})

test('a hold of 600 ms is a long press: `longpress`, no select, the tap that follows swallowed', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = mount()
  hold(t, b, 't1', 600)
  tap(b, 't1')
  t.mock.timers.tick(500)
  assert.deepEqual(names(b), ['longpress'])
  assert.equal(b.data.selectedIdentifier, 't0')
})

test('a hold with a move, or a cancelled touch, recovers nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const moved = mount().b
  start(moved, 't1')
  t.mock.timers.tick(200)
  move(moved)
  t.mock.timers.tick(200)
  end(moved)
  t.mock.timers.tick(500)
  assert.deepEqual(names(moved), [], 'moved')
  const cancelled = mount().b
  start(cancelled, 't1')
  t.mock.timers.tick(400)
  cancelled.cylOnTouchCancel()
  end(cancelled)
  t.mock.timers.tick(500)
  assert.deepEqual(names(cancelled), [], 'cancelled')
  const lateMove = mount().b
  start(lateMove, 't1')
  t.mock.timers.tick(400)
  end(lateMove)
  move(lateMove)
  t.mock.timers.tick(500)
  assert.deepEqual(names(lateMove), [], 'a move after the end, inside the 60 ms, cancels the recovery too')
})

test('a new touch within the 60 ms settles the first one at once, then starts its own', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = mount()
  hold(t, b, 't1', 400)
  t.mock.timers.tick(20)
  start(b, 't2')
  assert.deepEqual(names(b), ['select'], 'the first press acts when the second begins')
  t.mock.timers.tick(100)
  end(b)
  tap(b, 't2')
  assert.deepEqual(names(b), ['select', 'select'])
  assert.equal(b.data.selectedIdentifier, 't2')
})

test('the plus button: no page is one plustap, a page is one select', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const noPage = mount(4, { CYLTabBarItemPageIdentifier: '' }).b
  hold(t, noPage, 'plus', 400)
  t.mock.timers.tick(80)
  assert.deepEqual(names(noPage), ['plustap'])
  assert.equal(noPage.data.selectedIdentifier, 't0')
  const withPage = mount(4, {}).b
  hold(t, withPage, 'plus', 400)
  t.mock.timers.tick(80)
  assert.deepEqual(names(withPage), ['select'])
  assert.equal(withPage.events[0].detail.isPlusButton, true)
  t.mock.timers.tick(2000)
  assert.deepEqual([names(noPage), names(withPage)], [['plustap'], ['select']], 'once each')
})

test('with a card open the recovered tap only closes it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = mount(5, {})
  cardTap(b)
  assert.equal(b.data.cylMoreOpen, true)
  hold(t, b, 't1', 400)
  t.mock.timers.tick(80)
  assert.equal(b.data.cylMoreOpen, false, 'closed')
  assert.deepEqual(names(b), [], 'and nothing selected')
  assert.equal(b.data.selectedIdentifier, 't0')
})

test('a hold on More is the recovered tap: it opens the sheet, not the card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = mount(5, {})
  hold(t, b, moreKey(b), 400)
  t.mock.timers.tick(80)
  assert.deepEqual([b.data.cylSheetOpen, b.data.cylMoreOpen], [true, false])
  assert.deepEqual(names(b), [])
})

test('a bar that goes away takes the pending recovery with it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { definition, b } = mount()
  hold(t, b, 't1', 400)
  definition.lifetimes.detached.call(b)
  t.mock.timers.tick(500)
  assert.deepEqual(names(b), [])
})

test('the README says it', () => {
  const readme = fs.readFileSync(path.join(__dirname, '..', 'README.md'), 'utf8')
  assert.match(readme, /binds `longpress` on the bar no longer loses a tap held 350 to 500 ms/)
})

test('a tap that came before the touch ended leaves nothing to recover', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = mount()
  start(b, 't1')
  t.mock.timers.tick(400)
  tap(b, 't1')
  end(b)
  t.mock.timers.tick(500)
  assert.deepEqual(names(b), ['select'])
})

test('the recovery is once per touch: a second end of the same touch recovers nothing, and a touch after a move is judged by itself', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = mount()
  start(b, 't2')
  t.mock.timers.tick(400)
  move(b)
  end(b)
  t.mock.timers.tick(200)
  assert.deepEqual(names(b), [], 'a moved touch')
  hold(t, b, 't1', 400)
  t.mock.timers.tick(80)
  assert.deepEqual(names(b), ['select'], 'the next touch, unmoved, is recovered')
  end(b)
  t.mock.timers.tick(200)
  assert.deepEqual(names(b), ['select'], 'a second end of that touch does not act again')
})

test('a row chosen in a card right after a recovery still acts: it is no touch of the bar', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const b = cylMount(definition, configuration(9, {}))
  hold(t, b, 't1', 400)
  t.mock.timers.tick(80)
  assert.deepEqual(names(b), ['select'])
  b.cylToggleMore()
  assert.equal(b.data.cylMoreOpen, true)
  const row = b.data.cylMoreRows[0].key
  b.cylOnCardChoose({ detail: { key: row } })
  b.cylOnCardClosed()
  assert.deepEqual(names(b), ['select', 'select'])
  assert.equal(b.data.selectedIdentifier, row)
})
