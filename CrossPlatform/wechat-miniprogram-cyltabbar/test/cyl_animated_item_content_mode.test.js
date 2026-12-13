'use strict'

/**
 * [EN] `animationContentMode` of cyl-animated-item (iOS `UIView.ContentMode` on the animation view; asked for by
 *      CollectionViewClassifyMenu's `animationContentMode`): the three values and the default, the path to each engine
 *      component's `fit` and to the playing GIF image's `mode`, the still images left at aspect fit, and a change after
 *      the item exists. Run: `npm test`.
 * [CN] cyl-animated-item 的 `animationContentMode`（iOS 动画视图上的 `UIView.ContentMode`；应 CollectionViewClassifyMenu 的
 *      `animationContentMode` 的要求）：三个取值与默认值、到各引擎组件 `fit` 与播放中 GIF 图片 `mode` 的路径、保持 aspect fit 的静态图片，
 *      以及条目存在之后的变化。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const { cylAnimatedItemModel, cylAnimatedItemAnimationContentMode } = require('../src/cyl-animated-item/cyl_animated_item_model')

const wxml = fs.readFileSync(path.join(__dirname, '../src/cyl-animated-item/index.wxml'), 'utf8')

function cylMount(properties) {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, '../src/cyl-animated-item/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  const observers = Object.entries(definition.observers).map(([keys, fn]) => ({ keys: keys.split(',').map((k) => k.trim()), fn }))
  const item = {
    data,
    definition,
    setData(patch, callback) {
      Object.entries(patch).forEach(([key, value]) => {
        if (key.startsWith('m.')) this.data.m = { ...this.data.m, [key.slice(2)]: value }
        else this.data[key] = value
      })
      if (callback) callback()
    },
    selectComponent() { return null },
    triggerEvent() {},
    set(patch) {
      this.setData(patch)
      observers.filter((o) => o.keys.some((k) => k in patch)).forEach((o) => o.fn.apply(this, o.keys.map((k) => this.data[k])))
    },
  }
  Object.assign(item, definition.methods)
  item.set(properties)
  definition.lifetimes.attached.call(item)
  return item
}

test('the three content modes map to the engines\' fit and the image mode; anything else is aspect fit', () => {
  assert.deepEqual(cylAnimatedItemAnimationContentMode('aspectFit'), { fit: 'contain', imageMode: 'aspectFit' })
  assert.deepEqual(cylAnimatedItemAnimationContentMode('aspectFill'), { fit: 'cover', imageMode: 'aspectFill' })
  assert.deepEqual(cylAnimatedItemAnimationContentMode('scaleToFill'), { fit: 'fill', imageMode: 'scaleToFill' })
  for (const other of [undefined, null, '', 'cover', 'AspectFill', 'center', 7]) {
    assert.deepEqual(cylAnimatedItemAnimationContentMode(other), { fit: 'contain', imageMode: 'aspectFit' }, String(other))
  }
})

test('the model carries the mode; without the property an item draws as before', () => {
  const base = { animationUrl: 'icons/home.pag', iconSize: 24 }
  const before = cylAnimatedItemModel(base)
  assert.equal(before.animationFit, 'contain')
  assert.equal(before.animationImageMode, 'aspectFit')
  const fill = cylAnimatedItemModel({ ...base, animationContentMode: 'aspectFill' })
  assert.equal(fill.animationFit, 'cover')
  assert.equal(fill.animationImageMode, 'aspectFill')
  const stretch = cylAnimatedItemModel({ ...base, animationContentMode: 'scaleToFill' })
  assert.equal(stretch.animationFit, 'fill')
  const rest = (m) => { const copy = { ...m }; delete copy.animationFit; delete copy.animationImageMode; return JSON.stringify(copy) }
  assert.equal(rest(fill), rest(before), 'nothing else in the model depends on it')
})

test('the property is declared with the default aspectFit', () => {
  const item = cylMount({ animationUrl: 'a.svga' })
  assert.deepEqual(item.definition.properties.animationContentMode, { type: String, value: 'aspectFit' })
  assert.equal(item.data.m.animationFit, 'contain')
})

test('a change of the property after the item exists reaches the model', () => {
  const item = cylMount({ animationUrl: 'a.svga' })
  item.set({ animationContentMode: 'aspectFill' })
  assert.equal(item.data.m.animationFit, 'cover')
  assert.equal(item.data.m.animationImageMode, 'aspectFill')
  item.set({ animationContentMode: 'nonsense' })
  assert.equal(item.data.m.animationFit, 'contain')
})

test('every engine tag of the template takes fit from the model', () => {
  for (const tag of ['cyl-lottie-view', 'cyl-pag-view', 'cyl-rive-view', 'cyl-svga-view']) {
    const found = wxml.match(new RegExp('<' + tag + ' [^>]*>'))
    assert.ok(found, tag)
    assert.match(found[0], / fit="\{\{m\.animationFit\}\}"/, tag)
  }
})

test('the playing GIF takes the mode; the still images and the accessory keep aspect fit', () => {
  const images = wxml.match(/<image [^>]*>/g)
  const gif = images.filter((tag) => tag.includes('src="{{m.gifPath}}"'))
  assert.equal(gif.length, 2, 'the tinted and the plain GIF image')
  gif.forEach((tag) => assert.match(tag, / mode="\{\{m\.animationImageMode\}\}"/))
  const others = images.filter((tag) => !tag.includes('src="{{m.gifPath}}"'))
  assert.ok(others.length >= 6)
  others.forEach((tag) => assert.match(tag, / mode="aspectFit"/, tag))
})

test('each engine component declares fit with contain, cover and fill, default contain', () => {
  const engines = {
    'lottie-miniprogram/miniprogram_dist/cyl-lottie/index.js': /const CYL_FIT = \{\s*contain: [^,]+,\s*cover: [^,]+,\s*fill: /,
    'rive-miniprogram/miniprogram_dist/cyl-rive/index.js': /const CYL_FIT = \{ contain: 'contain', cover: 'cover', fill: 'fill' \}/,
    'pag-miniprogram/miniprogram_dist/cyl-pag/index.js': /const CYL_SCALE_MODES = \{ fill: 1, contain: 2, cover: 3 \}/,
    'svga-miniprogram/miniprogram_dist/cyl-svga/index.js': /canvas\.width, canvas\.height, this\.data\.fit\)/,
  }
  Object.entries(engines).forEach(([file, values]) => {
    const source = fs.readFileSync(path.join(__dirname, '../..', file), 'utf8')
    assert.match(source, /\n {4}fit: \{ ?type: String, value: 'contain' ?\},/, file)
    assert.match(source, values, file)
  })
})
