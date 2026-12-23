/**
 * [EN] A bar that detaches in the middle of the fade of a chosen row delivers the choice at once (the card goes with the bar). The delivery runs
 *      the app's handler, which may throw; the cleanup of the bar (the touch and request timers, the three `wx` listeners, the live-bar registry,
 *      `onUnload`) must run all the same, so a throwing handler leaves no listener behind. Run: `npm test`.
 * [CN] 在选中某行的淡出中途被移除的 TabBar 会立即送达该选择（卡片随 TabBar 一起消失）。送达会运行 App 的处理函数，它可能抛出异常；TabBar 的清理（触摸与请求的定时器、
 *      三个 `wx` 监听器、存活 TabBar 注册表、`onUnload`）无论如何都必须执行，因此抛出异常的处理函数不会留下监听器。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tap, moreKey } = require('./helpers/cyl_bar_harness')
const { wireCard } = require('./helpers/cyl_card_wiring')

test('a handler that throws while the choice is delivered at detach leaves every listener released and the bar unloaded', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const added = { hide: [], route: [], resize: [] }
  const removed = { hide: [], route: [], resize: [] }
  const definition = cylLoad()
  Object.assign(global.wx, {
    onAppHide: (l) => added.hide.push(l), offAppHide: (l) => removed.hide.push(l),
    onAppRoute: (l) => added.route.push(l), offAppRoute: (l) => removed.route.push(l),
    onWindowResize: (l) => added.resize.push(l), offWindowResize: (l) => removed.resize.push(l),
  })
  const b = cylMount(definition, configuration(5, {}))
  const { card } = wireCard(b)
  tap(b, moreKey(b))
  card.cylOnRow({ currentTarget: { dataset: { key: 't3' } } })
  const emit = b.triggerEvent
  b.triggerEvent = (name, detail) => { emit(name, detail); throw new Error('the app\'s handler failed') }
  assert.throws(() => definition.lifetimes.detached.call(b), /handler failed/)
  assert.deepEqual([removed.hide, removed.route, removed.resize], [added.hide, added.route, added.resize], 'every listener is removed')
  assert.equal(b.cylLifecycle.isDetached, true, 'the lifecycle is unloaded')
  assert.deepEqual(b.events.map((event) => event.name), ['select'], 'the choice was delivered once')
})

test('a bar whose handler does not throw detaches as before: choice first, then the cleanup', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const b = cylMount(definition, configuration(5, {}))
  const { card } = wireCard(b)
  tap(b, moreKey(b))
  card.cylOnRow({ currentTarget: { dataset: { key: 't3' } } })
  definition.lifetimes.detached.call(b)
  assert.deepEqual(b.events.map((event) => event.name), ['select'])
  assert.equal(b.cylLifecycle.isDetached, true)
  t.mock.timers.tick(1000)
  assert.deepEqual(b.events.map((event) => event.name), ['select'], 'and nothing later')
})
