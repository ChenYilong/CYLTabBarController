/**
 * [EN] The item against the real method names of the engine packages (cyl-lottie / cyl-pag / cyl-rive / cyl-svga): the fake engine
 *      has exactly the methods of each package's component, so a name the item calls and no engine has cannot pass. Run: `npm test`.
 * [CN] 用引擎包（cyl-lottie / cyl-pag / cyl-rive / cyl-svga）的真实方法名测试条目：假引擎只有各引擎包组件实际拥有的方法，
 *      因此条目调用了任何引擎都没有的名字时无法通过。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')
const Module = require('node:module')

function cylDefinition(file) {
  let definition
  global.Component = (d) => { definition = d }
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

/**
 * [EN] The packages' runtimes (lottie-web, libpag, Rive, the SVGA reader) need the mini program, so each `require` of a bundled
 *      runtime is answered with an empty object; only the component's own method names are read.
 * [CN] 各包的运行时（lottie-web、libpag、Rive、SVGA 解析）依赖小程序环境，因此对内置运行时的 `require` 返回空对象；
 *      这里只读取组件自身的方法名。
 */
function cylPackageEngine(name) {
  const file = path.join(__dirname, `../../${name}-miniprogram/miniprogram_dist/cyl-${name}/index.js`)
  const load = Module._load
  Module._load = function (request, parent, ...rest) {
    if (parent && parent.filename === file && /\/(index\.js|libpag\.js|canvas_advanced\.js|cyl_svga_[a-z]+\.js)$/.test(request)) return {}
    return load.call(this, request, parent, ...rest)
  }
  let definition
  try {
    definition = cylDefinition(file)
  } finally {
    Module._load = load
  }
  const calls = []
  const engine = { calls }
  Object.keys(definition.methods).forEach((method) => {
    engine[method] = (...args) => {
      calls.push([method, ...args])
      return method === 'cyl_animation' ? { totalFrames: 30 } : undefined
    }
  })
  return engine
}

function cylMountItem(properties, engine) {
  const definition = cylDefinition(path.join(__dirname, '../src/cyl-animated-item/index.js'))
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

const CYL_ENGINES = [['lottie', 'a.json'], ['pag', 'a.pag'], ['rive', 'a.riv'], ['svga', 'a.svga']]

CYL_ENGINES.forEach(([type, url]) => {
  test(`cyl-${type}: play, pause, resume, play at an offset and deselect reach the engine`, () => {
    const engine = cylPackageEngine(type)
    const item = cylMountItem({ animationUrl: url, animationType: type, autoplay: false, selected: true }, engine)
    item.cylOnAnimationReady()
    const reached = (action) => { engine.calls.length = 0; action(); return engine.calls.map((call) => call[0]) }
    assert.ok(reached(() => item.playAnimation()).includes('cyl_playFromStart'), 'play')
    assert.deepEqual(reached(() => item.pauseAnimation()), ['cyl_pause'], 'pause')
    assert.deepEqual(reached(() => item.resumeAnimation()), ['cyl_play'], 'resume')
    engine.calls.length = 0
    item.cylPlayFromStart(0.4)
    assert.deepEqual(engine.calls, [['cyl_playFromStart', 0.4]], 'the tab bar continues from an offset')
    assert.ok(reached(() => item.cylStop()).includes('cyl_stop'), 'stop')
    item.playAnimation()
    const deselected = reached(() => item.set({ selected: false }))
    assert.equal(deselected[0], 'cyl_pause', 'halted first')
    assert.ok(deselected.length > 1, `then rested: ${deselected}`)
  })
})

test('a tab asked to play before its engine is ready plays from the start when ready, and does not jump to the last frame', () => {
  // [EN] The first visit of a tab page: the bar asks the new item to continue a playback, the engine is still loading, and the
  //      ready handler used to rest the selected tab on its last frame over that play.
  // [CN] 首次访问 Tab 页面：TabBar 要求新条目接续播放，引擎仍在加载，而就绪处理之前会让选中的 Tab 停到末帧，盖掉这次播放。
  const engine = cylPackageEngine('lottie')
  const item = cylMountItem({ animationUrl: 'a.json', animationType: 'lottie', autoplay: false, selected: true }, engine)
  item.cylPlayFromStart(0.4)
  assert.deepEqual(engine.calls, [], 'nothing is asked of an engine that is not ready')
  item.cylOnAnimationReady()
  assert.deepEqual(engine.calls, [['cyl_playFromStart']], 'played from the first frame; the frames before ready were never seen')
})

const cylSeeks = (engine) => engine.calls.filter(([name]) => ['cyl_goToAndStop', 'cyl_rest', 'cyl_setProgress'].includes(name))

test('a tab item that becomes selected waits on its first frame for the play: no last frame flashes before it', () => {
  const engine = cylPackageEngine('lottie')
  const item = cylMountItem({ animationUrl: 'a.json', animationType: 'lottie', autoplay: false, selected: false, playsWhenSelected: true }, engine)
  item.cylOnAnimationReady()
  engine.calls.length = 0
  item.set({ selected: true })
  assert.equal(item.data.m.restingFrame, 'first', 'the engine is not given the last frame to rest on')
  assert.deepEqual(cylSeeks(engine).filter((call) => call[1] !== 0), [], 'no seek to the last frame')
  engine.calls.length = 0
  item.cylPlayFromStart(0)
  assert.deepEqual(engine.calls, [['cyl_playFromStart', 0]])
  assert.equal(item.data.m.restingFrame, 'last', 'after the play it rests on the last frame again')
})

test('selected from the start, or without playsWhenSelected, a selected item still rests on the last frame', () => {
  const launched = cylMountItem({ animationUrl: 'a.json', animationType: 'lottie', autoplay: false, selected: true, playsWhenSelected: true }, cylPackageEngine('lottie'))
  launched.cylOnAnimationReady()
  assert.equal(launched.data.m.restingFrame, 'last')
  const alone = cylMountItem({ animationUrl: 'a.json', animationType: 'lottie', autoplay: false, selected: false }, cylPackageEngine('lottie'))
  alone.cylOnAnimationReady()
  alone.set({ selected: true })
  assert.equal(alone.data.m.restingFrame, 'last')
})

test('a deselected tab item that never got its play does not keep waiting', () => {
  const item = cylMountItem({ animationUrl: 'a.json', animationType: 'lottie', autoplay: false, selected: false, playsWhenSelected: true }, cylPackageEngine('lottie'))
  item.cylOnAnimationReady()
  item.set({ selected: true })
  item.set({ selected: false })
  assert.equal(item.data.cylAwaitingPlay, false)
})

test('cyl-tab-bar-item asks its icon to wait for the play', () => {
  const template = require('node:fs').readFileSync(path.join(__dirname, '../src/cyl-tab-bar-item/index.wxml'), 'utf8')
  assert.match(template, /<cyl-animated-item[\s\S]*?plays-when-selected="\{\{true\}\}"/)
})

test('a new tab item whose play waits for the engine loads on its first frame, not the last one', () => {
  const engine = cylPackageEngine('lottie')
  const item = cylMountItem({ animationUrl: 'a.json', animationType: 'lottie', autoplay: false, selected: true, playsWhenSelected: true }, engine)
  item.cylPlayFromStart(0)
  assert.equal(item.data.m.restingFrame, 'first', 'the engine loads and rests on the first frame')
  item.cylOnAnimationReady()
  assert.deepEqual(engine.calls.filter(([name]) => name === 'cyl_playFromStart'), [['cyl_playFromStart']])
  assert.equal(item.data.m.restingFrame, 'last')
})

test('the same values given again, as every re-render of the bar does, leave a playing animation alone', () => {
  // [EN] The mini program runs a property observer whenever the parent sets the property, also with an unchanged value (seen in the
  //      DevTools simulator: after each play every icon of the bar was sent to its resting frame again, the playing one to its last).
  // [CN] 父组件每次设置属性时小程序都会运行 observer，值未变化时也一样（开发者工具模拟器中可见：每次播放后 TabBar 的每个图标又被
  //      发送到静止帧，正在播放的图标被停到末帧）。
  const engine = cylPackageEngine('lottie')
  const item = cylMountItem({ animationUrl: 'a.json', animationType: 'lottie', autoplay: false, selected: false, playsWhenSelected: true }, engine)
  item.cylOnAnimationReady()
  item.set({ selected: true })
  item.cylPlayFromStart(0)
  engine.calls.length = 0
  item.set({ selected: true })
  item.set({ selected: true, restingProgress: 0, showsLastFrameWhenSelected: false })
  assert.deepEqual(engine.calls, [])
  item.set({ selected: false })
  assert.equal(engine.calls[0][0], 'cyl_pause', 'a real change still halts')
})
