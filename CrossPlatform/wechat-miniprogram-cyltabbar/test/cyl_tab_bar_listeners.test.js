/**
 * [EN] The bar's listeners on the app (`wx.onThemeChange`, `onMemoryWarning`, `onAppHide`, `onAppRoute`, `onWindowResize`): all of them stubbed
 *      together, as in a real runtime, so a collision of the keyed cleanup callbacks would leak one. Each is registered once per bar and removed
 *      with the same function when the bar detaches; the three that close a card do so (app hide, route, window resize: the page's own
 *      `resize` does not reach a bar inside a custom-tab-bar). A missing API is skipped. Run: `npm test`.
 * [CN] TabBar 对 App 的监听（`wx.onThemeChange`、`onMemoryWarning`、`onAppHide`、`onAppRoute`、`onWindowResize`）：全部同时打桩，与真实运行时一致，因此带 key 的清理回调
 *      若发生冲突就会泄漏一个监听。每个监听每个 TabBar 只注册一次，TabBar detached 时以同一函数移除；会关闭卡片的三个（App 进入后台、路由、窗口尺寸变化：
 *      页面自己的 `resize` 传不到 custom-tab-bar 内的 TabBar）确实会关闭。缺失的 API 被跳过。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tap, moreKey } = require('./helpers/cyl_bar_harness')

const PAIRS = ['ThemeChange', 'MemoryWarning', 'AppHide', 'AppRoute', 'WindowResize']
function stubAll() {
  const registered = {}
  const removed = {}
  PAIRS.forEach((name) => {
    global.wx[`on${name}`] = (listener) => { (registered[name] = registered[name] || []).push(listener) }
    global.wx[`off${name}`] = (listener) => { (removed[name] = removed[name] || []).push(listener) }
  })
  return { registered, removed }
}

test('every listener is registered once and removed with the same function when the bar detaches', () => {
  const definition = cylLoad()
  const { registered, removed } = stubAll()
  const b = cylMount(definition, configuration(5, {}))
  PAIRS.forEach((name) => assert.equal((registered[name] || []).length, 1, `on${name}`))
  definition.lifetimes.detached.call(b)
  PAIRS.forEach((name) => assert.deepEqual(removed[name], registered[name], `off${name} with the listener that was registered`))
})

test('the window resize, the app going to the background and a route change close an open card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const { registered } = stubAll()
  ;['AppHide', 'AppRoute', 'WindowResize'].forEach((name) => {
    const b = cylMount(definition, configuration(5, {}))
    tap(b, moreKey(b))
    assert.equal(b.data.cylMoreOpen, true, name)
    const listener = registered[name][registered[name].length - 1]
    listener({ size: { windowWidth: 844, windowHeight: 390 } })
    assert.equal(b.data.cylMoreOpen, false, `${name} closes the card`)
  })
})

test('a runtime without the resize API is skipped, and the page\'s own resize still closes the card', () => {
  const definition = cylLoad()
  const b = cylMount(definition, configuration(5, {}))
  assert.equal(global.wx.onWindowResize, undefined)
  tap(b, moreKey(b))
  definition.pageLifetimes.resize.call(b, { windowWidth: 844, windowHeight: 390 })
  assert.equal(b.data.cylMoreOpen, false)
  assert.doesNotThrow(() => definition.lifetimes.detached.call(b))
})

test('a runtime that can listen but not stop listening detaches without error', () => {
  const definition = cylLoad()
  global.wx.onWindowResize = () => {}
  const b = cylMount(definition, configuration(5, {}))
  assert.doesNotThrow(() => definition.lifetimes.detached.call(b))
})
