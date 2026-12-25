/**
 * [EN] Pins of the bar's touch handling that no test held before, each one a change of the source that left the suite green: the swallow of a long press's lift tap lasts
 *      500 ms (not 60) and does not hold for a call that is no tap, in each of its three places; a cancelled touch ends the long press timer; a tap on a bar that
 *      detached does nothing; the slot of the template carries its key; a tap animation does not take the place of a listener's cleanup; the no-op window of a
 *      recovery is 500 ms (a tap 450 ms after is a no-op, 550 and 2000 ms after are taps); a More that is asked for and never answered unlocks after 1 s, not before.
 *      Run: `npm test`.
 * [CN] TabBar 触摸处理中此前没有测试守住的几处，每一处都是改动源码后套件仍为绿色的情形：吞掉长按抬起 tap 的时长是 500 ms（不是 60）、对不是 tap 的调用不生效（三处各自如此）；
 *      被取消的触摸会结束长按计时；已 detached 的 TabBar 上的点击什么也不做；模板的槽位带着自己的 key；点击动画不会取代监听的清理；补回之后的空操作窗口是 500 ms
 *      （其后 450 ms 的 tap 是空操作，550 与 2000 ms 之后的是 tap）；被请求而从未应答的 More 在 1 s 后解锁，而不是更早。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey, DIR, cardTap } = require('./helpers/cyl_bar_harness')
const wxml = require('./helpers/wxml')

const ITEMS = () => [{ identifier: 'first', title: 'First item' }]
const at = (key) => ({ currentTarget: { dataset: { key } } })
const names = (b) => b.events.map((event) => event.name)
const open = (b) => [b.data.cylMoreOpen, b.data.cylPressOpen]
const plain = () => { const definition = cylLoad(); return { definition, b: cylMount(definition, configuration(4, {})) } }
const moreBar = () => cylMount(cylLoad(), configuration(5, {}), undefined, { defer: true })
const pressBar = () => cylMount(cylLoad(), { ...configuration(4, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }, undefined, { defer: true })
const hold = (t, b, key, ms) => { b.cylOnTouchStart(at(key)); t.mock.timers.tick(ms); b.cylOnTouchEnd(at(key)) }

test('the tap that follows the lift of a long press is swallowed for 500 ms: a tap 450 ms after is swallowed, one 550 ms after selects', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const [after, expected] of [[70, ['longpress']], [450, ['longpress']], [550, ['longpress', 'select']]]) {
    const { b } = plain()
    hold(t, b, 't1', 600)
    t.mock.timers.tick(after)
    tap(b, 't1')
    assert.deepEqual(names(b), expected, `${after} ms after the lift`)
  }
})

test('the swallow is for a tap only, in each of its places: the plain tab, the long press card and More', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const call = (b, key) => b.cylOnTap({ type: 'programmatic', currentTarget: { dataset: { key } } })
  const tab = plain().b
  hold(t, tab, 't1', 600)
  call(tab, 't1')
  assert.deepEqual(names(tab), ['longpress', 'select'], 'the plain tab: a call that is no tap selects')
  const press = pressBar()
  hold(t, press, 't1', 600)
  press.flushQueries()
  assert.equal(press.data.cylPressOpen, true)
  call(press, 't1')
  assert.deepEqual(open(press), [false, false], 'the long press card: a call that is no tap closes it, as a tap on another item would')
  const more = moreBar()
  hold(t, more, moreKey(more), 600)
  call(more, moreKey(more))
  more.flushQueries()
  assert.deepEqual([open(more), more.data.cylSheetOpen], [[false, false], true], 'More: a call that is no tap is not swallowed: it opens the sheet and drops the card the hold asked for')
})

test('a cancelled touch ends the long press: no longpress, no card, and no swallow', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = pressBar()
  b.cylOnTouchStart(at('t1'))
  t.mock.timers.tick(100)
  b.cylOnTouchCancel()
  t.mock.timers.tick(600)
  b.flushQueries()
  assert.deepEqual([names(b), open(b)], [[], [false, false]])
  tap(b, 't1')
  assert.deepEqual(names(b), ['select'], 'the next tap is a tap')
})

test('after detached a tap does nothing', () => {
  const { definition, b } = plain()
  definition.lifetimes.detached.call(b)
  tap(b, 't2')
  assert.deepEqual(names(b), [])
})

test('every slot of the template carries the key of its tab: a tap and a touch know which slot they are on', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const slot = wxml.find(tree, (node) => node.attrs['wx:for'] === '{{cylSlots}}')
  assert.equal(slot.attrs['data-key'], '{{item.key}}')
  assert.deepEqual([slot.attrs.bindtap, slot.attrs.bindtouchstart, slot.attrs.bindtouchend], ['cylOnTap', 'cylOnTouchStart', 'cylOnTouchEnd'])
})

test('a tap animation does not take the place of the listener cleanups: each listener is removed again, also after a tap that played one', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const registered = {}
  ;['AppRoute', 'AppHide', 'WindowResize'].forEach((name) => {
    registered[name] = []
    global.wx[`on${name}`] = (fn) => registered[name].push(fn)
    global.wx[`off${name}`] = (fn) => { registered[name] = registered[name].filter((candidate) => candidate !== fn) }
  })
  const b = cylMount(definition, { ...configuration(4, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(4, () => ({ CYLTabBarItemTabButtonTapAnimation: 'rotation' })) }, undefined, { stubs: false })
  tap(b, 't1')
  t.mock.timers.tick(10)
  assert.ok(b.cylAnimationTimer, 'a tap animation timer was set')
  definition.lifetimes.detached.call(b)
  assert.deepEqual(Object.fromEntries(Object.entries(registered).map(([name, list]) => [name, list.length])), { AppRoute: 0, AppHide: 0, WindowResize: 0 })
})

test('the no-op window of a recovery is 500 ms: a tap 450 ms after it is a no-op, 550 and 2000 ms after it are taps', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const [after, expected] of [[450, ['select']], [550, ['select', 'reselect']], [2000, ['select', 'reselect']]]) {
    const { b } = plain()
    hold(t, b, 't1', 400)
    t.mock.timers.tick(60)
    t.mock.timers.tick(after)
    tap(b, 't1')
    assert.deepEqual(names(b), expected, `${after} ms after the recovery`)
  }
})

test('a More that is asked for and never answered is locked until 1 s: a tap at 700 ms asks nothing, one after 1 s asks again', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = moreBar()
  cardTap(b)
  assert.equal(b.cylQueryQueue.length, 1)
  t.mock.timers.tick(700)
  cardTap(b)
  assert.equal(b.cylQueryQueue.length, 1, 'still locked at 700 ms')
  t.mock.timers.tick(301)
  cardTap(b)
  assert.equal(b.cylQueryQueue.length, 2, 'unlocked after 1 s')
})
