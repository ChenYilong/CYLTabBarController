'use strict'

// [EN] Lottie one-color tint (iOS reference): under the automatic rendering mode a one-color Lottie is drawn in the icon's color, a multi-color one keeps
//      its colors, the host's own keypath colors win on the keypaths they name, and PAG and SVGA never change color. Detection reads the file once per URL.
// [CN] Lottie 单色着色（iOS 参考）：自动渲染模式下，单色 Lottie 以图标颜色绘制，多色的保持自身颜色；宿主为 keypath 指定的颜色优先；PAG、SVGA 从不改色。
//      检测每个 URL 只读取一次文件。
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const model = require('../src/cyl-animated-item/cyl_animated_item_model')
const { cylLottieColorKind } = require('../src/cyl-animated-item/cyl_one_color_detector')

const fixture = (name) => fs.readFileSync(path.join(__dirname, 'fixtures', name), 'utf8')
const ONE = fixture('lottie_camera_one_color.json')
const MULTI = fixture('lottie_multi_color.json')

/**
 * [EN] The methods of the animated item, loaded with a stub `Component` (as in cyl_tint_rendering.test.js). Loading again resets its cache.
 * [CN] 动画条目的方法，用桩 `Component` 载入（与 cyl_tint_rendering.test.js 相同）。再次载入会重置其缓存。
 */
function itemDefinition() {
  let definition
  global.Component = (options) => { definition = options }
  global.wx = { getSystemInfoSync: () => ({ theme: 'light' }), getAppBaseInfo: () => ({ theme: 'light' }) }
  const file = path.join(__dirname, '../src/cyl-animated-item/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

/**
 * [EN] An item instance on a plain object: `setData` writes `data`; `files` maps a path to the text `cylReadBytes` returns for it.
 * [CN] 普通对象上的条目实例：`setData` 写入 `data`；`files` 把路径映射为 `cylReadBytes` 对该路径返回的文本。
 */
function item(data, files = {}) {
  const definition = itemDefinition()
  const self = {
    ...definition.methods, // [EN] The stubs below replace the real cylUpdate / cylReadBytes / setData. [CN] 下面的桩替换真实的 cylUpdate / cylReadBytes / setData。
    data: { animationRenderingMode: '', animationTint: '', animationData: null, animationColorKind: '', ...data },
    reads: [],
    renders: 0,
    setData(patch, done) {
      Object.assign(this.data, patch)
      if (done) done()
    },
    cylUpdate() {
      this.renders += 1
    },
    cylReadBytes(url, done) {
      this.reads.push(url)
      done(files[url] === undefined ? null : new TextEncoder().encode(files[url]).buffer)
    },
  }
  return { self, definition }
}

test('a hex or rgb() tint becomes the hex color the Lottie engine takes', () => {
  assert.equal(model.cylAnimatedItemLottieHex('rgb(0,136,255)'), '#0088FF')
  assert.equal(model.cylAnimatedItemLottieHex('rgba(0, 0, 0, 0.5)'), '#00000080')
  assert.equal(model.cylAnimatedItemLottieHex('#07c160'), '#07c160')
  assert.equal(model.cylAnimatedItemLottieHex('#FFF'), '#FFF')
  assert.equal(model.cylAnimatedItemLottieHex('red'), '', 'a named color is not used')
  assert.equal(model.cylAnimatedItemLottieHex(''), '')
})

test('the Lottie colors: the tint under the host colors, a host keypath wins, no tint leaves the host colors as they are', () => {
  assert.deepEqual(model.cylAnimatedItemLottieColors(null, 'rgb(0,0,0)'), { '**': '#000000' })
  const host = { 'Icon_Discovery_Normal.**.Color': '#7F7F7F' }
  const colors = model.cylAnimatedItemLottieColors(host, '#FF0000')
  assert.deepEqual(Object.keys(colors), ['**', 'Icon_Discovery_Normal.**.Color'], 'the tint comes first, so the keypath after it overrides it')
  assert.equal(colors['Icon_Discovery_Normal.**.Color'], '#7F7F7F')
  assert.equal(model.cylAnimatedItemLottieColors(host, ''), host, 'no tint: the host object itself')
  assert.equal(model.cylAnimatedItemLottieColors(null, ''), null, 'no tint, no host colors: the file keeps its colors')
})

test('a one-color Lottie is drawn in the icon color under the automatic mode; a multi-color one keeps its colors', () => {
  assert.equal(cylLottieColorKind(ONE), 'one')
  assert.equal(cylLottieColorKind(MULTI), 'multi')
  const tinted = model.cylAnimatedItemModel({ animationUrl: 'a.json', animationColorKind: 'one' })
  assert.equal(tinted.animationTint, 'rgb(0,0,0)')
  assert.deepEqual(tinted.lottieColors, { '**': '#000000' })
  assert.equal(model.cylAnimatedItemModel({ animationUrl: 'a.json', animationColorKind: 'multi' }).lottieColors, null)
  assert.equal(model.cylAnimatedItemModel({ animationUrl: 'a.json', animationColorKind: 'one', animationRenderingMode: 'alwaysOriginal' }).lottieColors, null)
})

test('a selected one-color Lottie takes the selected icon color; an explicit tint wins over the automatic rule', () => {
  const selected = model.cylAnimatedItemModel({ animationUrl: 'a.json', animationColorKind: 'one', selected: true, selectedIconTint: '#07C160' })
  assert.deepEqual(selected.lottieColors, { '**': '#07C160' })
  assert.deepEqual(model.cylAnimatedItemModel({ animationUrl: 'a.json', animationTint: '#FF8800' }).lottieColors, { '**': '#FF8800' })
})

test('the host colors reach the engine unchanged when the tint is unset (the demo keeps its colors)', () => {
  const colors = { 'Icon_Discovery_Normal.**.Color': '#7F7F7F' }
  assert.equal(model.cylAnimatedItemModel({ animationUrl: 'a.json', colors, animationColorKind: 'multi' }).lottieColors, colors)
})

test('PAG and SVGA are never recolored by the automatic rule', () => {
  assert.equal(model.cylAnimatedItemModel({ animationUrl: 'a.pag', animationColorKind: 'one', animationRenderingMode: 'alwaysTemplate' }).lottieColors, null)
  assert.equal(model.cylAnimatedItemModel({ animationUrl: 'a.svga', animationColorKind: 'one' }).lottieColors, null)
})

test('inline Lottie data is read at once: a one-color file sets the kind and reads nothing', () => {
  const { self } = item({ animationData: JSON.parse(ONE) })
  self.cylDetectColorKind({ animationType: 'lottie', animationPath: '' })
  assert.equal(self.data.animationColorKind, 'one')
  assert.deepEqual(self.reads, [])
  assert.equal(self.renders, 1, 'a changed kind renders again')
  const multi = item({ animationData: JSON.parse(MULTI) }).self
  multi.cylDetectColorKind({ animationType: 'lottie', animationPath: '' })
  assert.equal(multi.data.animationColorKind, 'multi')
})

test('a Lottie file is read once per URL, and its kind follows the file', () => {
  const { self } = item({}, { '/a/one.json': ONE, '/a/multi.json': MULTI })
  self.cylDetectColorKind({ animationType: 'lottie', animationPath: '/a/one.json' })
  assert.equal(self.data.animationColorKind, 'one')
  assert.deepEqual(self.reads, ['/a/one.json'])
  self.cylDetectColorKind({ animationType: 'lottie', animationPath: '/a/one.json' })
  assert.deepEqual(self.reads, ['/a/one.json'], 'the second call uses the cache')
  self.cylDetectColorKind({ animationType: 'lottie', animationPath: '/a/multi.json' })
  assert.equal(self.data.animationColorKind, 'multi')
})

test('a Lottie with an explicit tint, or the alwaysOriginal mode, is not read', () => {
  const tinted = item({ animationTint: '#FF8800' }, { '/a/one.json': ONE }).self
  tinted.cylDetectColorKind({ animationType: 'lottie', animationPath: '/a/one.json' })
  assert.deepEqual(tinted.reads, [])
  assert.equal(tinted.data.animationColorKind, '')
  const original = item({ animationRenderingMode: 'alwaysOriginal' }, { '/a/one.json': ONE }).self
  original.cylDetectColorKind({ animationType: 'lottie', animationPath: '/a/one.json' })
  assert.deepEqual(original.reads, [])
})

test('a file that cannot be read is unknown: the file keeps its colors', () => {
  const { self } = item({}, {})
  self.cylDetectColorKind({ animationType: 'lottie', animationPath: '/a/missing.json' })
  assert.equal(self.data.animationColorKind, 'unknown')
})

test('a changed colors property renders the item again, so the engine gets the new map', () => {
  const { self, definition } = item({})
  definition.observers.colors.call(self)
  assert.equal(self.renders, 1)
})

test('the Lottie engine line takes the composed colors from the model; the Rive line keeps the host colors', () => {
  const lines = fs.readFileSync(path.join(__dirname, '../src/cyl-animated-item/index.wxml'), 'utf8').split(/\r?\n/)
  assert.match(lines.find((line) => line.includes('<cyl-lottie-view')), /colors="\{\{m\.lottieColors\}\}"/)
  assert.match(lines.find((line) => line.includes('<cyl-rive-view')), /colors="\{\{colors\}\}"/)
})
