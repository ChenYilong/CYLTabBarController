/**
 * [EN] The wiring of the bar's template (index.wxml), checked against the component's real data: the repo has no WXML renderer, so the
 *      template is parsed (test/helpers/wxml.js) and every name it reads must exist: data keys and properties of the component, and for a
 *      loop over `cylSlots` the fields the component really puts in a slot. A misspelt branch (`item.isMoreX`) or list (`cylMoreRowsX`)
 *      drew an empty slot or an empty popup and no test noticed. Run: `npm test`.
 * [CN] TabBar 模板（index.wxml）的接线，对照组件的真实数据检查：仓库没有 WXML 渲染器，所以解析模板（test/helpers/wxml.js），
 *      它读取的每个名字都必须存在：组件的数据键与属性，对 `cylSlots` 的循环则是组件真正放进槽位的字段。拼错的分支（`item.isMoreX`）或列表
 *      （`cylMoreRowsX`）会绘制空槽位或空弹层，而之前没有测试发现。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { DIR, cylLoad, bar } = require('./helpers/cyl_bar_harness')
const wxml = require('./helpers/wxml')

const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
// [EN] Data the component sets only when something happens (a tap animation, the fireworks); the template reads them from the start. [CN] 组件只在发生某事时才设置的数据（点击动画、烟花）；模板从一开始就读取它们。
const ON_DEMAND = ['cylAnimatingName', 'cylFireworks', 'cylFlipDirection', 'cylAnimationDuration']

function names() {
  const definition = cylLoad()
  const keys = new Set([...Object.keys(definition.data), ...Object.keys(definition.properties), ...ON_DEMAND])
  const fields = { cylSlots: new Set(), cylMoreRows: new Set() }
  for (const b of [bar(3, {}), bar(5, {}), bar(9, {}), bar(4, {}), bar(4, null)]) {
    b.cylShowBadgeValue('t1', '3')
    b.data.cylSlots.forEach((slot) => Object.keys(slot).forEach((key) => fields.cylSlots.add(key)))
    b.data.cylMoreRows.forEach((row) => Object.keys(row).forEach((key) => fields.cylMoreRows.add(key)))
    Object.keys(b.data).forEach((key) => keys.add(key))
  }
  return { keys, fields }
}

test('every name the template reads exists in the component: data, properties, loop variables, slot fields', () => {
  const { keys, fields } = names()
  assert.deepEqual(wxml.unresolved(tree, keys, fields), [])
})

test('the reader finds a misspelt name (the check can fail)', () => {
  const { keys, fields } = names()
  const broken = wxml.parse(require('node:fs').readFileSync(path.join(DIR, 'index.wxml'), 'utf8').replace('item.isMore}}', 'item.isMoreX}}'))
  assert.deepEqual(wxml.unresolved(broken, keys, fields).map((miss) => miss.path), ['item.isMoreX'])
})

test('a slot is drawn by exactly one of three branches: the plus button, More, a tab', () => {
  const slot = wxml.find(tree, (node) => node.attrs['wx:for'] === '{{cylSlots}}')
  assert.ok(slot, 'the slots are a loop over cylSlots')
  assert.equal(slot.attrs['wx:key'], 'key')
  const branches = slot.children.filter((child) => child.tag === 'block')
  assert.deepEqual(branches.map((branch) => branch.attrs['wx:if'] || branch.attrs['wx:elif'] || (branch.attrs['wx:else'] && 'else')), ['{{item.isPlusButton}}', '{{item.isMore}}', 'else'])
  assert.ok(branches[2].children.some((child) => child.tag === 'cyl-tab-bar-item'), 'the tab branch draws the tab item')
  assert.ok(branches[1].children.some((child) => child.attrs.class && /cyl-more-content/.test(child.attrs.class)), 'the More branch draws its content')
  assert.match(slot.attrs.class, /cyl-more-slot/)
  assert.equal(slot.attrs.bindtap, 'cylOnTap', 'More takes the same tap as a tab')
  assert.equal(slot.attrs.bindtouchcancel, 'cylOnTouchCancel')
})

test('a slot of More that is selected or open is drawn selected: the class comes from the slot', () => {
  const slot = wxml.find(tree, (node) => node.attrs['wx:for'] === '{{cylSlots}}')
  assert.match(slot.attrs.class, /\{\{item\.looksSelected \? 'cyl-selected' : ''\}\}/)
  assert.equal(slot.attrs['aria-selected'], '{{item.selected}}')
  assert.equal(slot.attrs['aria-label'], '{{item.accessibilityLabel}}')
})
