/**
 * [EN] Tests of the built library (miniprogram_dist/index.js) with a fake wx and a fake canvas: loading, playing,
 *      several canvases, destroy and load again, path reading, and the issue fixes. Run: `npm test` after
 *      `npm run build`.
 * [CN] 使用模拟的 wx 与 canvas 测试构建产物（miniprogram_dist/index.js）：加载、播放、多个 canvas、销毁后再次加载、
 *      读取 path，以及各个 issue 的修复。运行：先 `npm run build`，再 `npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('fs')
const path = require('path')

const CYL_SAMPLE = path.join(__dirname, '..', '..', '..', 'Example', 'Classes', 'Other', 'LottieResources',
  'tab_home_animate.json')
const cylFiles = {}

global.wx = {
  getSystemInfoSync: () => ({pixelRatio: 3}),
  env: {USER_DATA_PATH: 'http://usr'},
  request({url, success, fail}) {
    setTimeout(() => {
      if (url.endsWith('/missing.json')) {
        success({statusCode: 404, data: ''})
      } else if (url.startsWith('https://')) {
        success({statusCode: 200, data: JSON.parse(fs.readFileSync(CYL_SAMPLE, 'utf8'))})
      } else {
        fail({errMsg: 'request:fail'})
      }
    }, 5)
  },
  getFileSystemManager: () => ({
    readFileSync(filePath) {
      if (filePath === '/assets/home.json' || filePath === 'http://usr/home.json') {
        return fs.readFileSync(CYL_SAMPLE, 'utf8')
      }
      throw new Error('no such file')
    },
    writeFileSync(filePath, data, encoding) {
      cylFiles[filePath] = {data, encoding}
    },
  }),
  createOffscreenCanvas: () => cylCanvas('offscreen'),
}

/**
 * [EN] A canvas node with a 2D context whose every method is a no-op, and a frame callback on a timer.
 * [CN] 一个 canvas 节点：2D context 的所有方法都是空操作，帧回调由定时器驱动。
 */
function cylCanvas(name) {
  const calls = {draw: 0, frames: 0}
  const context = new Proxy({}, {
    get(target, key) {
      if (key in target) {
        return target[key]
      }
      if (key === 'canvas') {
        return undefined
      }
      if (key === 'measureText') {
        return () => ({width: 10})
      }
      return () => {
        calls.draw += 1
      }
    },
    set(target, key, value) {
      target[key] = value
      return true
    },
  })
  const canvas = {
    name,
    width: 300,
    height: 300,
    calls,
    getContext: () => context,
    requestAnimationFrame(callback) {
      return setTimeout(() => {
        calls.frames += 1
        callback(Date.now())
      }, 4)
    },
    cancelAnimationFrame: (id) => clearTimeout(id),
    createImage() {
      const image = {}
      let source = ''
      Object.defineProperty(image, 'src', {get: () => source, set: (value) => { source = value }})
      return image
    },
  }
  return canvas
}

const lottie = require('../miniprogram_dist/index.js')
const cylAnimationData = () => JSON.parse(fs.readFileSync(CYL_SAMPLE, 'utf8'))
const cylWait = (ms) => new Promise((resolve) => setTimeout(resolve, ms))

/**
 * [EN] Waits until `condition()` is true, up to `timeout` ms, so timing on a busy machine does not fail a test.
 * [CN] 等待 `condition()` 为真，最多 `timeout` 毫秒，避免繁忙的机器上因时间不足而失败。
 */
async function cylWaitFor(condition, timeout = 1500) {
  const start = Date.now()
  while (!condition() && Date.now() - start < timeout) {
    await cylWait(10)
  }
  return condition()
}

function cylLoad(canvas, extra) {
  lottie.setup(canvas)
  return lottie.loadAnimation(Object.assign({
    loop: true,
    autoplay: true,
    animationData: cylAnimationData(),
    rendererSettings: {context: canvas.getContext('2d')},
  }, extra || {}))
}

test.after(() => setTimeout(() => process.exit(0), 10))

test('exports, default export and no eval in the bundle (#2, #51, #56)', () => {
  assert.deepEqual(Object.keys(lottie.default).sort(),
    ['destroy', 'freeze', 'loadAnimation', 'setFrameInterval', 'setup', 'unfreeze'])
  const bundle = fs.readFileSync(path.join(__dirname, '..', 'miniprogram_dist', 'index.js'), 'utf8')
  assert.equal(/\beval\(/.test(bundle), false)
})

test('setup rejects a missing node or a null context (#32)', () => {
  assert.throws(() => lottie.setup(null), /canvas type="2d"/)
  assert.throws(() => lottie.setup({getContext: () => null}), /returned null/)
})

test('an animation plays on its canvas and stops after destroy', async () => {
  const canvas = cylCanvas('a')
  const animation = cylLoad(canvas)
  assert.ok(await cylWaitFor(() => canvas.calls.frames > 3 && animation.currentFrame > 0))
  animation.destroy()
  const frames = canvas.calls.frames
  await cylWait(40)
  assert.ok(canvas.calls.frames - frames <= 1)
})

test('load again after destroy works (#58, #13, #1)', async () => {
  const canvas = cylCanvas('b')
  cylLoad(canvas).destroy()
  const again = cylLoad(canvas)
  assert.ok(await cylWaitFor(() => again.currentFrame > 0))
  again.destroy()
})

test('several canvases play together, and destroying one keeps the other going (#16, #55)', async () => {
  const first = cylCanvas('first')
  const second = cylCanvas('second')
  const a = cylLoad(first)
  const b = cylLoad(second)
  assert.ok(await cylWaitFor(() => a.currentFrame > 0 && b.currentFrame > 0))
  const before = a.currentFrame
  b.destroy()
  assert.ok(await cylWaitFor(() => a.currentFrame !== before), 'the first animation keeps playing after the second canvas is gone')
  a.destroy()
})

test('global destroy() empties wrappers first (PR #17)', () => {
  const canvas = cylCanvas('c')
  cylLoad(canvas, {name: 'named'})
  assert.doesNotThrow(() => lottie.destroy('named'))
})

test('path: package file, network URL, HTTP error, zip (#15, #42, #47)', async () => {
  const canvas = cylCanvas('d')
  const local = cylLoad(canvas, {animationData: undefined, path: '/assets/home.json'})
  assert.ok(local.totalFrames > 0 || local.cylAnimation)
  local.destroy()
  // [EN] The DevTools user data folder is an http URL, read as a file. [CN] 开发者工具的用户数据目录是 http 地址，按文件读取。
  const userData = cylLoad(canvas, {animationData: undefined, path: 'http://usr/home.json'})
  assert.ok(userData.cylAnimation, 'read synchronously from the file system, not requested over the network')
  userData.destroy()

  let ready = false
  const remote = cylLoad(canvas, {animationData: undefined, path: 'https://example.com/home.json', autoplay: false})
  remote.addEventListener('DOMLoaded', () => {
    ready = true
  })
  assert.equal(remote.isLoaded, false)
  assert.ok(await cylWaitFor(() => ready))
  remote.destroy()

  let failure = null
  const missing = cylLoad(canvas, {animationData: undefined, path: 'https://example.com/missing.json'})
  missing.addEventListener('data_failed', (error) => {
    failure = error
  })
  await cylWaitFor(() => failure)
  assert.match(String(failure && failure.message), /404/)

  let zipError = null
  const zip = cylLoad(canvas, {animationData: undefined, path: 'https://example.com/a.zip'})
  zip.addEventListener('data_failed', (error) => {
    zipError = error
  })
  await cylWaitFor(() => zipError)
  assert.match(String(zipError && zipError.message), /zip/)
})

test('setFrameInterval accepts positive numbers only (#28)', () => {
  assert.doesNotThrow(() => lottie.setFrameInterval(33))
  assert.doesNotThrow(() => lottie.setFrameInterval(-1))
})

const colors = require('../src/cyl-lottie/cyl_lottie_colors')

test('cyl-lottie colors: keypaths with * and **, invalid colors, input unchanged', () => {
  assert.deepEqual(colors.cylLottieColor('#FF0000'), [1, 0, 0, 1])
  assert.deepEqual(colors.cylLottieColor('#00f8'), null)
  assert.deepEqual(colors.cylLottieColor('#0000FF80').map((v) => Math.round(v * 100) / 100), [0, 0, 1, 0.5])
  assert.equal(colors.cylMatches(['**', 'Fill 1'], ['Layer', 'Group', 'Fill 1']), true)
  assert.equal(colors.cylMatches(['Layer', '*', 'Fill 1'], ['Layer', 'Group', 'Fill 1']), true)
  assert.equal(colors.cylMatches(['Layer', 'Fill 1'], ['Layer', 'Group', 'Fill 1']), false)
  const data = cylAnimationData()
  const recolored = colors.cylApplyLottieColors(data, {'**.Color': '#FF0000', '**': '#00FF00'})
  assert.notEqual(recolored, data)
  const fills = []
  const walk = (shapes) => (shapes || []).forEach((shape) => {
    if (shape.ty === 'fl' || shape.ty === 'st') fills.push(shape.c.k)
    if (shape.ty === 'gr') walk(shape.it)
  })
  recolored.layers.forEach((layer) => walk(layer.shapes))
  assert.ok(fills.length > 0)
  assert.ok(fills.every((value) => JSON.stringify(value) === JSON.stringify([0, 1, 0, 1])))
  assert.equal(colors.cylApplyLottieColors(data, {}), data)
  assert.equal(colors.cylApplyLottieColors(data, {'**': 'red'}), data)
})

test('a text layer whose font is missing from fonts.list still plays (#38)', async () => {
  const data = cylAnimationData()
  data.layers.unshift({
    ddd: 0, ind: 99, ty: 5, nm: 'Text', sr: 1, ao: 0, ip: 0, op: data.op, st: 0, bm: 0,
    ks: {o: {a: 0, k: 100}, r: {a: 0, k: 0}, p: {a: 0, k: [30, 30, 0]}, a: {a: 0, k: [0, 0, 0]}, s: {a: 0, k: [100, 100, 100]}},
    t: {d: {k: [{s: {s: 12, f: 'Missing-Font', t: 'A', j: 0, tr: 0, lh: 14, ls: 0, fc: [0, 0, 0]}, t: 0}]},
      p: {}, m: {g: 1, a: {a: 0, k: [0, 0]}}, a: []},
  })
  delete data.fonts
  const canvas = cylCanvas('text')
  const animation = cylLoad(canvas, {animationData: data})
  assert.ok(await cylWaitFor(() => animation.currentFrame > 0))
  animation.destroy()
})

test('many speed changes in a row keep the animation running (#27)', async () => {
  const canvas = cylCanvas('speed')
  const animation = cylLoad(canvas)
  for (let index = 0; index < 500; index += 1) {
    animation.setSpeed((index % 7) + 0.25)
  }
  const before = animation.currentFrame
  assert.ok(await cylWaitFor(() => animation.currentFrame !== before))
  animation.destroy()
})

test('embedded images load from the canvas node even when context.canvas is another object (#31, #4, #36)', async () => {
  const canvas = cylCanvas('images')
  const realContext = canvas.getContext('2d')
  const context = new Proxy(realContext, {
    get(target, key) {
      return key === 'canvas' ? {width: 300, height: 300} : target[key]
    },
    set(target, key, value) {
      return key === 'canvas' ? true : Reflect.set(target, key, value)
    },
  })
  canvas.getContext = () => context
  // [EN] Like the base library's Image: `src` is an accessor on the prototype. [CN] 与基础库的 Image 一样：`src` 是原型上的访问器。
  class CYLFakeImage {
    constructor() {
      this.width = 1
      this.height = 1
      this.listeners = {}
      this.source = ''
    }
    addEventListener(name, callback) {
      this.listeners[name] = callback
    }
    get src() {
      return this.source
    }
    set src(value) {
      this.source = value
      setTimeout(() => this.listeners.load && this.listeners.load(), 1)
    }
  }
  canvas.createImage = () => new CYLFakeImage()
  const data = cylAnimationData()
  data.assets = (data.assets || []).concat({
    id: 'image_0', w: 1, h: 1, u: '', e: 1,
    p: 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  })
  data.layers.unshift({
    ddd: 0, ind: 98, ty: 2, nm: 'Image', refId: 'image_0', sr: 1, ao: 0, ip: 0, op: data.op, st: 0, bm: 0,
    ks: {o: {a: 0, k: 100}, r: {a: 0, k: 0}, p: {a: 0, k: [0, 0, 0]}, a: {a: 0, k: [0, 0, 0]}, s: {a: 0, k: [100, 100, 100]}},
  })
  lottie.setup(canvas)
  let loaded = false
  const animation = lottie.loadAnimation({loop: true, autoplay: true, animationData: data, rendererSettings: {context}})
  animation.addEventListener('DOMLoaded', () => {
    loaded = true
  })
  assert.ok(await cylWaitFor(() => loaded && animation.currentFrame > 0))
  assert.ok(Object.keys(cylFiles).some((file) => file.endsWith('.png')), 'the base64 image was written to a file')
  animation.destroy()
})

test('cyl-lottie reloads only when path / animationData / colors / fit really change', () => {
  // [EN] A host re-renders and sets the same values again (cyl-animated-item binds `colors`, an Object, on every render);
  //      reloading each time destroyed the animation about 30 times a second, so it never played.
  // [CN] 宿主重新渲染时会再次设置相同的值（cyl-animated-item 每次渲染都绑定 Object 类型的 `colors`）；每次都重新加载会让
  //      动画每秒被销毁约 30 次，从而永远不会播放。
  let definition = null
  global.Component = (options) => { definition = options }
  delete require.cache[require.resolve('../miniprogram_dist/cyl-lottie/index.js')]
  require('../miniprogram_dist/cyl-lottie/index.js')
  const observer = definition.observers['path, animationData, colors, fit']
  let loads = 0
  const component = Object.assign({}, definition.methods, {cylReady: true, cyl_load: () => { loads += 1 }})
  const data = {v: 1}
  observer.call(component, '/a.json', null, null, 'contain')
  observer.call(component, '/a.json', null, null, 'contain')
  observer.call(component, '/a.json', null, null, 'contain')
  assert.equal(loads, 1, 'the same values again do not reload')
  observer.call(component, '/a.json', null, {'**': '#ff0000'}, 'contain')
  observer.call(component, '/a.json', null, {'**': '#ff0000'}, 'contain')
  assert.equal(loads, 2, 'colors with the same content do not reload')
  observer.call(component, '/b.json', null, {'**': '#ff0000'}, 'contain')
  assert.equal(loads, 3, 'a new path reloads')
  observer.call(component, '', data, null, 'contain')
  observer.call(component, '', data, null, 'contain')
  observer.call(component, '', {v: 1}, null, 'contain')
  assert.equal(loads, 5, 'animationData compares by reference')
  observer.call(component, '', data, null, 'cover')
  assert.equal(loads, 6, 'a new fit reloads')
})

test('cyl-lottie plays again only when loop / autoplay / restingFrame really change', () => {
  // [EN] cyl-animated-item re-renders after each "complete" and sets the same values; play() then ran the finished
  //      animation from its last frame and "complete" came twice per pass.
  // [CN] cyl-animated-item 在每次 "complete" 之后重新渲染并设置相同的值；play() 会让已结束的动画从最后一帧再播放，每一遍收到两次 "complete"。
  let definition = null
  global.Component = (options) => { definition = options }
  delete require.cache[require.resolve('../miniprogram_dist/cyl-lottie/index.js')]
  require('../miniprogram_dist/cyl-lottie/index.js')
  const observer = definition.observers['loop, autoplay, restingFrame']
  let plays = 0
  const animation = {isLoaded: true, isPaused: true, setLoop() {}, play() { plays += 1 }}
  const component = Object.assign({}, definition.methods, {cylAnimation: animation, cyl_rest() {}, cyl_syncSnapshot() {}})
  component.cyl_playbackInputsChanged(false, true, 'last')
  observer.call(component, false, true, 'last')
  observer.call(component, false, true, 'last')
  assert.equal(plays, 0, 'the values the load applied, set again, do not play')
  observer.call(component, true, true, 'last')
  assert.equal(plays, 1, 'turning loop on plays')
  observer.call(component, true, true, 'last')
  assert.equal(plays, 1, 'the same values again do not play')
})

test('cyl-lottie loads the same inputs again after a failed load (a retry)', () => {
  let definition = null
  global.Component = (options) => { definition = options }
  delete require.cache[require.resolve('../miniprogram_dist/cyl-lottie/index.js')]
  require('../miniprogram_dist/cyl-lottie/index.js')
  const observer = definition.observers['path, animationData, colors, fit']
  let loads = 0
  const component = Object.assign({}, definition.methods, {
    cylReady: true,
    triggerEvent() {},
    cyl_load() { loads += 1; this.cylLoadFailed = false },
  })
  observer.call(component, 'https://x/a.json', null, null, 'contain')
  component.cyl_reportError({message: 'request:fail'})
  observer.call(component, 'https://x/a.json', null, null, 'contain')
  assert.equal(loads, 2, 'the failed file loads again')
  observer.call(component, 'https://x/a.json', null, null, 'contain')
  assert.equal(loads, 2, 'once loaded, the same file does not reload')
})

test('a speed of 0 or less returns the animation to the file\'s own speed (cyl-lottie component)', () => {
  let definition
  global.Component = (d) => { definition = d }
  const file = require.resolve('../miniprogram_dist/cyl-lottie/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const speeds = []
  const view = { cylAnimation: { setSpeed: (value) => speeds.push(value) } }
  for (const value of [2, 0, -1]) definition.observers.speed.call(view, value)
  for (const value of [2, 0]) definition.methods.cyl_setSpeed.call(view, value)
  assert.deepEqual(speeds, [2, 1, 1, 2, 1])
})
