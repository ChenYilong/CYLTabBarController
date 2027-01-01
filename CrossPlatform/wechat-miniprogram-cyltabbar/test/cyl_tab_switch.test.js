/**
 * [EN] Tests of the tab switch contract (the iOS `CYLTabBar` / `CYLAnimatedItemView` behaviour): a switch stops and resets every other
 *      tab first, then the selected tab plays, so a tab switched away from mid-animation never plays next to the new one and exactly one
 *      tab looks selected. Item level: cyl-animated-item (an engine that keeps playing on a seek, like SVGA and PAG). Container level:
 *      cyl-tab-bar `cylSyncLottie` in a small fake of the mini program `Component()` runtime. Run: `npm test`.
 * [CN] Tab 切换约定的测试（iOS 的 `CYLTabBar` / `CYLAnimatedItemView` 行为）：切换时先停止并重置其他所有 Tab，再播放选中的 Tab，
 *      因此动画途中被切走的 Tab 不会与新 Tab 同时播放，且只有一个 Tab 看起来是选中的。条目层：cyl-animated-item（使用跳转后仍继续播放的
 *      引擎，如 SVGA 与 PAG）。容器层：在模拟的小程序 `Component()` 运行时中测试 cyl-tab-bar 的 `cylSyncLottie`。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

function cylDefinition(relative) {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, relative)
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

function cylMountItem(properties, engine) {
  const definition = cylDefinition('../src/cyl-animated-item/index.js')
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  const observers = Object.entries(definition.observers).map(([keys, fn]) => ({ keys: keys.split(',').map((k) => k.trim()), fn }))
  const item = {
    data,
    setData(patch, callback) {
      Object.entries(patch).forEach(([key, value]) => {
        if (key.startsWith('m.')) this.data.m = { ...this.data.m, [key.slice(2)]: value }
        else this.data[key] = value
      })
      if (callback) callback()
    },
    selectComponent(id) { return id === '#cyl-animated-item-engine' ? engine : null },
    triggerEvent() {},
    set(patch) {
      this.setData(patch)
      observers.filter((o) => o.keys.some((k) => k in patch)).forEach((o) => o.fn.apply(this, o.keys.map((k) => this.data[k])))
    },
  }
  Object.assign(item, definition.methods)
  item.set(properties)
  return item
}

/** [EN] An engine like SVGA: a seek (`cylSetProgress`) does not stop playing, only `cylPause` does. [CN] 类似 SVGA 的引擎：跳转不会停止播放，只有 `cylPause` 会。 */
function cylSeekKeepsPlayingEngine() {
  const engine = { calls: [], playing: false }
  engine.cylPlayFromStart = () => { engine.calls.push('playFromStart'); engine.playing = true }
  engine.cylPause = () => { engine.calls.push('pause'); engine.playing = false }
  engine.cylSetProgress = (progress) => { engine.calls.push(`setProgress ${progress}`) }
  return engine
}

test('a tab that is no longer selected stops mid-animation and shows its resting frame', () => {
  const engine = cylSeekKeepsPlayingEngine()
  const item = cylMountItem({ animationUrl: 'a.svga', animationType: 'svga', autoplay: false, restingProgress: 0, selected: true }, engine)
  item.cylOnAnimationReady()
  item.playAnimation()
  assert.equal(engine.playing, true)
  item.set({ selected: false })
  assert.equal(engine.playing, false, 'the engine is stopped, a seek alone would have left it playing')
  assert.deepEqual(engine.calls.slice(-2), ['pause', 'setProgress 0'], 'stopped first, then the resting frame')
})

test('a play still waiting for the file is cancelled when the tab is deselected', () => {
  const engine = cylSeekKeepsPlayingEngine()
  const item = cylMountItem({ animationUrl: 'a.svga', animationType: 'svga', autoplay: false, selected: true }, engine)
  item.playAnimation()
  assert.equal(item.cylPendingPlay, true)
  item.set({ selected: false })
  assert.equal(item.cylPendingPlay, false)
  item.cylOnAnimationReady()
  assert.equal(engine.calls.includes('playFromStart'), false, 'the late `ready` of a deselected tab plays nothing')
})

test('a tab that loops while unselected keeps looping (autoplay)', () => {
  const engine = cylSeekKeepsPlayingEngine()
  const item = cylMountItem({ animationUrl: 'a.svga', animationType: 'svga', autoplay: true, loop: true, selected: true }, engine)
  item.cylOnAnimationReady()
  item.set({ selected: false })
  assert.equal(engine.calls.includes('pause'), false)
})

test('Rive, which has no seek, is stopped through cylStop', () => {
  const calls = []
  const engine = { cylPause: () => calls.push('pause'), cylStop: () => calls.push('stop'), cylPlayFromStart: () => calls.push('play') }
  const item = cylMountItem({ animationUrl: 'a.riv', animationType: 'rive', autoplay: false, selected: true }, engine)
  item.cylOnAnimationReady()
  calls.length = 0
  item.set({ selected: false })
  assert.deepEqual(calls, ['pause', 'stop'])
})

function cylMountBar(identifiers, loopers) {
  const definition = cylDefinition('../src/cyl-tab-bar/index.js')
  const log = []
  const items = {}
  identifiers.forEach((id) => {
    items[`#cyl-item-${id}`] = {
      cylStopAnimation: () => log.push(`stop ${id}`),
      cylPlayAnimation: () => log.push(`play ${id}`),
    }
  })
  const bar = {
    cylModel: {
      context: 'test',
      items: identifiers.map((identifier) => ({ identifier, key: identifier, lottie: { loopsWhenUnselected: (loopers || []).includes(identifier) } })),
    },
    selectComponent: (id) => items[id] || null,
  }
  Object.assign(bar, definition.methods)
  return { bar, log }
}

test('tap A, then B during A\'s animation: A is stopped before B plays, and only B plays', () => {
  const { bar, log } = cylMountBar(['a', 'b', 'c'])
  bar.cylSyncLottie('a')
  bar.cylSyncLottie('b')
  assert.deepEqual(log, ['stop a', 'stop c', 'play b'], 'every other tab is stopped first, then the selected one plays')
})

test('two quick taps (A, B, A): the last selected tab plays and every other tab was stopped before each play', () => {
  const { bar, log } = cylMountBar(['a', 'b'])
  bar.cylSyncLottie('a')
  bar.cylSyncLottie('b')
  bar.cylSyncLottie('a')
  assert.deepEqual(log, ['stop a', 'play b', 'stop b', 'play a'])
})

test('a tab that loops while unselected is not stopped by a switch', () => {
  const { bar, log } = cylMountBar(['a', 'b', 'c'], ['c'])
  bar.cylSyncLottie('a')
  bar.cylSyncLottie('b')
  assert.deepEqual(log, ['stop a', 'play b'])
})

test('exactly one slot is selected after a switch (selection comes from one identifier)', () => {
  const definition = cylDefinition('../src/cyl-tab-bar/index.js')
  assert.equal(typeof definition.methods.cylSlot, 'function')
  const model = { isDark: false, items: ['a', 'b', 'c'].map((identifier) => ({ identifier, key: identifier, title: identifier, image: 'x.png', selectedImage: 'y.png' })) }
  const context = { cylModel: model, cylBadges: {}, cylCovers: {}, cylBadgeAttributes: {}, data: {}, ...definition.methods }
  const selectedCount = (selected) => model.items.filter((item) => context.cylSlot(item, selected).selected === true).length
  assert.equal(selectedCount('b'), 1)
  assert.equal(selectedCount('a'), 1)
})

test('a bar shown after a tap draws the tapped tab at once, not its own stale selection', () => {
  const definition = cylDefinition('../src/cyl-tab-bar/index.js')
  assert.equal(typeof definition.pageLifetimes.show, 'function')
  const sent = []
  const model = { context: 'flicker', items: [{ identifier: 'a', key: 'a' }, { identifier: 'b', key: 'b' }] }
  const tapped = { cylModel: model, cylSelectedKey: 'a', data: { selectedIdentifier: 'a', selectedIndex: 0 }, setData(patch) { sent.push(patch) }, ...definition.methods }
  tapped.cylLongPressed = false
  tapped.cylTapRecovery = { tap: () => false }
  tapped.cylRecordTap = () => {}
  tapped.cylPlayTapAnimation = () => {}
  tapped.cylPlayTabButtonTapFeedback = () => {}
  tapped.triggerEvent = () => {}
  tapped.data.cylSlots = [{ key: 'a' }, { key: 'b' }]
  tapped.data.loggedIn = true
  model.loginRequiredIdentifiers = []
  tapped.cylOnTap({ type: 'tap', currentTarget: { dataset: { key: 'b' } } })
  const cached = { cylModel: model, cylSelectedKey: 'a', data: { selectedIdentifier: 'a', selectedIndex: 0 }, setData(patch) { sent.push(patch) }, ...definition.methods }
  definition.pageLifetimes.show.call(cached)
  assert.deepEqual(sent[sent.length - 1], { selectedIdentifier: 'b', selectedIndex: 1, cylLensAnimated: false }, 'the shown page draws its lens at once')
})

test('every live bar follows a tap before its page is shown, so the page never shows the previous tab first', () => {
  // [EN] Each tab page has its own bar, and a cached page is drawn before its JavaScript runs: pageLifetimes.show and onShow
  //      come a frame too late. So the tap itself selects the tab in every live bar of the same context, before wx.switchTab.
  // [CN] 每个 Tab 页面都有自己的 TabBar，被缓存的页面在其 JavaScript 运行前就已绘制：pageLifetimes.show 与 onShow 晚了一帧。
  //      因此点击本身在同一上下文的所有存活 TabBar 中选中该 Tab，早于 wx.switchTab。
  global.wx = { getSystemInfoSync: () => ({ theme: 'light' }), getAppBaseInfo: () => ({ theme: 'light' }) }
  const definition = cylDefinition('../src/cyl-tab-bar/index.js')
  const model = { context: 'live', items: [{ identifier: 'home', key: 'home' }, { identifier: 'message', key: 'message' }], loginRequiredIdentifiers: [] }
  const other = { context: 'other', items: [{ identifier: 'home', key: 'home' }, { identifier: 'message', key: 'message' }], loginRequiredIdentifiers: [] }
  const mount = (barModel) => {
    const bar = { cylModel: barModel, cylSelectedKey: 'home', sent: [], data: { selectedIdentifier: 'home', selectedIndex: 0, loggedIn: true, cylSlots: [{ key: 'home' }, { key: 'message' }] } }
    Object.assign(bar, definition.methods)
    bar.setData = (patch) => { bar.sent.push(patch); Object.assign(bar.data, patch) }
    bar.cylRender = () => {}
    bar.cylPlayTapAnimation = () => {}
    bar.cylPlayTabButtonTapFeedback = () => {}
    bar.triggerEvent = (name) => { bar.sent.push({ event: name, cachedSelection: cached.data.selectedIdentifier }) }
    bar.cylLongPressed = false
    definition.lifetimes.attached.call(bar)
    return bar
  }
  const shown = mount(model)
  const cached = mount(model)
  const unrelated = mount(other)
  shown.cylOnTap({ type: 'tap', currentTarget: { dataset: { key: 'message' } } })
  assert.equal(cached.data.selectedIdentifier, 'message', 'the cached page bar already selects the tapped tab')
  assert.deepEqual(shown.sent.find((patch) => patch.event === 'select'), { event: 'select', cachedSelection: 'message' },
    'before the select event that makes the app call wx.switchTab')
  assert.equal(unrelated.data.selectedIdentifier, 'home', 'a bar of another configuration context is left alone')
  definition.lifetimes.detached.call(cached)
  shown.cylOnTap({ type: 'tap', currentTarget: { dataset: { key: 'home' } } })
  assert.equal(cached.data.selectedIdentifier, 'message', 'a detached bar is not updated')
  ;[shown, unrelated].forEach((bar) => definition.lifetimes.detached.call(bar))
  delete global.wx
})
