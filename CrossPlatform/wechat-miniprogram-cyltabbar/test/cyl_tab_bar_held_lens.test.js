'use strict'

// [EN] The Liquid Glass lens while a touch holds a tab (iOS: the lens moves to the tab under the finger and returns to the selected tab on release).
//      There is one lens: the bar's `cylHeldKey` decides which tab shows it, and the selected tab's lens hides while another tab is held. The template
//      expressions below are evaluated as written in the wxml, so the test follows the markup, not a copy of it. The grown size is pinned in
//      cyl_liquid_glass_look.test.js and measured in example/test-ui.
// [CN] 触摸按住 Tab 时的液态玻璃透镜（iOS：透镜移到手指下的 Tab，松开后回到选中的 Tab）。只有一个透镜：TabBar 的 `cylHeldKey` 决定哪个 Tab 显示它；
//      按住另一个 Tab 时，选中 Tab 的透镜隐藏。下面的模板表达式按 wxml 中的写法求值，因此测试跟随标记本身，而不是它的副本。放大尺寸由
//      cyl_liquid_glass_look.test.js 固定，并在 example/test-ui 中测量。
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const BAR_JS = path.join(__dirname, '../src/cyl-tab-bar/index.js')
const BAR_WXML = path.join(__dirname, '../src/cyl-tab-bar/index.wxml')
const ITEM_JS = path.join(__dirname, '../src/cyl-tab-bar-item/index.js')
const ITEM_WXML = path.join(__dirname, '../src/cyl-tab-bar-item/index.wxml')
const { CylTapRecovery } = require('../src/cyl-utils/cyl_tap_recovery')

/**
 * [EN] The definition of a Component file, loaded with a stub `Component` (as in cyl_tab_bar_selection.test.js).
 * [CN] 用桩 `Component` 载入的组件定义（与 cyl_tab_bar_selection.test.js 相同）。
 */
function definitionOf(file) {
  let definition
  global.Component = (options) => { definition = options }
  global.wx = { getSystemInfoSync: () => ({ theme: 'light' }), getAppBaseInfo: () => ({ theme: 'light' }) }
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

/**
 * [EN] A bar whose methods run on a plain object: `setData` writes `data` and counts the writes.
 * [CN] 方法在普通对象上运行的 TabBar：`setData` 写入 `data` 并计数。
 */
function barInstance() {
  const definition = definitionOf(BAR_JS)
  const bar = {
    data: { ...definition.data, cylHeldKey: '' },
    writes: 0,
    // [EN] The recovery `attached` creates (the real module, with no tap to recover here). [CN] `attached` 创建的补回（真实模块；此处没有需要补回的 tap）。
    cylTapRecovery: new CylTapRecovery(() => {}, () => true),
    setData(patch) {
      this.writes += 1
      Object.assign(this.data, patch)
    },
    ...definition.methods,
  }
  return bar
}

const touch = (key) => ({ type: 'touchstart', currentTarget: { dataset: { key } } })

/**
 * [EN] The template expression bound to `name` on the line that contains `marker`, without the `{{ }}` braces.
 * [CN] 含有 `marker` 的那一行上绑定到 `name` 的模板表达式（去掉 `{{ }}`）。
 */
function expressionOn(file, marker, name) {
  const line = fs.readFileSync(file, 'utf8').split(/\r?\n/).find((text) => text.includes(marker))
  assert.ok(line, `${marker} is in ${path.basename(path.dirname(file))}`)
  const match = new RegExp(`${name}="\\{\\{([^}]*)\\}\\}"`).exec(line)
  assert.ok(match, `${name} is bound on ${marker}`)
  return match[1].trim()
}

/**
 * [EN] The value of a template expression, with `scope` as its variables.
 * [CN] 以 `scope` 为变量求出的模板表达式的值。
 */
const evaluate = (expression, scope) => new Function(...Object.keys(scope), `return (${expression})`)(...Object.values(scope))

test('touching a tab holds it: the bar records that key, and a touch on the same key writes nothing', () => {
  const bar = barInstance()
  bar.cylOnTouchStart(touch('b'))
  assert.equal(bar.data.cylHeldKey, 'b')
  assert.equal(bar.writes, 1)
  bar.cylOnTouchStart(touch('b'))
  assert.equal(bar.writes, 1, 'a second touch on the same tab does not write the data again')
})

test('a move keeps the hold; the end of the touch gives the lens back', () => {
  const bar = barInstance()
  bar.cylOnTouchStart(touch('b'))
  bar.cylOnTouchMove()
  assert.equal(bar.data.cylHeldKey, 'b', 'touchmove only clears the long press timer and keeps the hold')
  bar.cylOnTouchEnd()
  assert.equal(bar.data.cylHeldKey, '')
})

test('a touch cancel gives the lens back too', () => {
  const bar = barInstance()
  bar.cylOnTouchStart(touch('b'))
  bar.cylOnTouchCancel()
  assert.equal(bar.data.cylHeldKey, '')
})

test('ending a touch that holds nothing writes nothing', () => {
  const bar = barInstance()
  bar.cylOnTouchEnd()
  assert.equal(bar.data.cylHeldKey, '')
  assert.equal(bar.writes, 0)
})

test('the touch end and the touch cancel release the hold; a move does not', () => {
  const wxml = fs.readFileSync(BAR_WXML, 'utf8')
  assert.match(wxml, /bindtouchend="cylOnTouchEnd"/)
  assert.match(wxml, /bindtouchcancel="cylOnTouchCancel"/)
  assert.match(wxml, /bindtouchmove="cylOnTouchMove"/)
})

test('one lens: the held tab shows it, and the selected tab does not while another tab is held', () => {
  const lensOn = expressionOn(BAR_WXML, 'lens-on="', 'lens-on')
  const tab = (key, selected) => ({ key, item: { selected } })
  const shown = (cylHeldKey, item) => evaluate(lensOn, { cylHeldKey, item })

  // [EN] Nothing held: the selected tab shows the lens. [CN] 没有按住：选中的 Tab 显示透镜。
  assert.equal(shown('', tab('a', true)), true)
  assert.equal(shown('', tab('b', false)), false)
  // [EN] `b` held: the lens moves to `b` and `a` (still selected) shows none. [CN] 按住 `b`：透镜移到 `b`，仍选中的 `a` 不显示。
  assert.equal(shown('b', tab('a', true)), false)
  assert.equal(shown('b', tab('b', false)), true)
  // [EN] The selected tab held: it keeps the lens. [CN] 按住选中的 Tab：它保留透镜。
  assert.equal(shown('a', tab('a', true)), true)
})

test('the plus button selection lens hides while another tab is held, and shows when the plus button is the one held', () => {
  const plusLens = expressionOn(BAR_WXML, 'cyl-plus-selection', 'wx:if')
  const plus = { key: 'plus', showsSelection: true }
  const shown = (cylHeldKey) => evaluate(plusLens, { cylStyleType: 'liquidGlass', cylHeldKey, item: plus })

  assert.equal(shown(''), true)
  assert.equal(shown('b'), false)
  assert.equal(shown('plus'), true)
  assert.equal(evaluate(plusLens, { cylStyleType: 'flat', cylHeldKey: '', item: plus }), false)
})

test('the item shows its lens from lensOn when the bar sets it, and from its selection when it does not', () => {
  const itemLens = expressionOn(ITEM_WXML, 'cyl-item-glass-lens', 'wx:if')
  const shown = (scope) => evaluate(itemLens, { cylItemStyle: 'liquidGlass', lensOn: null, m: { selected: false }, ...scope })

  assert.equal(shown({ m: { selected: true } }), true, 'lensOn null follows the selection')
  assert.equal(shown({ m: { selected: true }, lensOn: false }), false, 'a held bar turns off the selected tab lens')
  assert.equal(shown({ lensOn: true }), true, 'a held bar turns on the held tab lens')
  assert.equal(shown({ cylItemStyle: 'flat', lensOn: true }), false, 'only the Liquid Glass style has a lens')
})

test('the item declares lensOn as an optional Boolean, null meaning the selection decides', () => {
  const definition = definitionOf(ITEM_JS)
  assert.equal(definition.properties.lensOn.type, Boolean)
  assert.equal(definition.properties.lensOn.value, null)
})

test('a travel lasts longer the further it goes: 0.77 s to a neighbour, 1.5 s three tabs away (the iOS reference)', () => {
  const bar = barInstance()
  bar.cylSelectedKey = 'a'
  bar.cylSlotLeftKeys = ['a', 'b', 'c', 'd']
  bar.cylSlotLefts = [10, 80, 150, 220]
  assert.equal(bar.cylTravelPatch('a', 'b').cylLensTravelMs, 770)
  assert.equal(bar.cylTravelPatch('a', 'd').cylLensTravelMs, 1500)
})

test('a hold on another tab ends the last lens travel, so the held tab does not replay it on release', () => {
  const bar = barInstance()
  bar.data.cylLensTravelKey = 'c'
  bar.data.cylLensTravelX = 120
  bar.data.cylLensTravelMs = 770
  bar.cylOnTouchStart(touch('b'))
  assert.equal(bar.data.cylHeldKey, 'b')
  assert.equal(bar.data.cylLensTravelX, 0, 'the travel that belonged to the lens of C is cleared')
  bar.cylOnTouchEnd()
  assert.equal(bar.data.cylHeldKey, '')
  assert.equal(bar.data.cylLensTravelX, 0, 'the lens returns to the selected tab without a travel')
})

test('a hold on the tab that travels keeps its travel', () => {
  const bar = barInstance()
  bar.data.cylLensTravelKey = 'c'
  bar.data.cylLensTravelX = 120
  bar.cylOnTouchStart(touch('c'))
  assert.equal(bar.data.cylLensTravelX, 120)
})

test('aborting the touch (a route change or a hidden page) gives the lens back to the selected tab', () => {
  const bar = barInstance()
  bar.cylCatcherRecovery = new CylTapRecovery(() => {}, () => true)
  bar.cylOnTouchStart(touch('b'))
  assert.equal(bar.data.cylHeldKey, 'b')
  bar.cylAbortTouch()
  assert.equal(bar.data.cylHeldKey, '', 'the hold ends with the touch, even when no touch end reaches the page')
})
