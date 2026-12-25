/**
 * [EN] The selection across a reload and an initial selection: tabs without identifiers keep their keys when the tab count changes, an index or identifier that
 *      names a plus button without a page selects nothing, a selection given before the configuration is kept, and a tap animation writes nothing after a detach.
 *      Run: `npm test`.
 * [CN] 重新加载与初始选中项：没有标识的 Tab 在 Tab 数改变时保持自己的 key；指向没有页面的 PlusButton 的下标或标识不选中任何项；在配置之前给出的选中项会保留；
 *      点击动画在 detached 之后不写任何数据。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, shape, tap } = require('./helpers/cyl_bar_harness')

const untitled = (n) => ({
  ...configuration(n, {}),
  CYLTabBarControllerTabBarItemsAttributes: tabs(n, (i) => ({ CYLTabBarItemIdentifier: '', CYLTabBarItemTitle: `Row ${i}`, CYLTabBarItemPageIdentifier: `p${i}` })),
})
const selectedTitle = (b) => b.cylModel.items.find((item) => item.key === b.cylSelectedKey)?.title

test('tabs without identifiers keep the selection when a reload changes the tab count and the plus button moves', () => {
  for (const [from, to, at] of [[4, 8, 2], [4, 6, 2], [2, 4, 1], [3, 4, 1]]) {
    const b = cylMount(cylLoad(), untitled(from))
    b.cylOnTap({ type: 'tap', synthetic: true, currentTarget: { dataset: { key: b.cylModel.items[at].key } } })
    assert.equal(selectedTitle(b), `Row ${at}`, `${from} tabs`)
    b.setData({ configuration: untitled(to) })
    assert.equal(selectedTitle(b), `Row ${at}`, `${from} to ${to} tabs`)
  }
})

const pageless = { CYLTabBarItemPageIdentifier: '' }
const last = { CYLPlusButtonIndexInTabBar: 4, CYLPlusButtonKeepsItemsSymmetric: false }
const lastPageless = { ...last, ...pageless }

test('an index or an identifier that names a plus button without a page leaves a tab selected', () => {
  for (const properties of [{ selectedIndex: 4 }, { selectedIdentifier: 'plus' }]) {
    const b = cylMount(cylLoad(), configuration(4, lastPageless), properties)
    assert.deepEqual(shape(b), ['t0', 't1', 't2', 't3', '+'], 'the plus button is the last slot')
    assert.deepEqual([b.data.selectedIdentifier, b.data.selectedIndex], ['t0', 0], JSON.stringify(properties))
    assert.equal(b.cylSwitchToAdjacentTab(1), true)
  }
  const b = cylMount(cylLoad(), configuration(4, lastPageless))
  tap(b, 't2')
  b.setData({ selectedIndex: 4 })
  assert.equal(b.data.selectedIdentifier, 't2', 'the current selection stays')
})

test('a selected plus button that loses its page in a reload gives the selection to a tab', () => {
  const b = cylMount(cylLoad(), configuration(4, last), { selectedIdentifier: 'plus' })
  assert.equal(b.data.selectedIdentifier, 'plus')
  b.setData({ configuration: configuration(4, lastPageless) })
  assert.equal(b.data.selectedIdentifier, 't0')
})

test('a selection given before the configuration arrives is applied when it does', () => {
  for (const properties of [{ selectedIndex: 3 }, { selectedIdentifier: 't2' }]) {
    const b = cylMount(cylLoad(), {}, properties)
    assert.deepEqual([b.data.selectedIndex, b.data.selectedIdentifier], [properties.selectedIndex ?? -1, properties.selectedIdentifier ?? ''], 'nothing is written back')
    b.setData({ configuration: configuration(4, {}) })
    assert.equal(b.data.selectedIdentifier, 't2', JSON.stringify(properties))
  }
})

test('the tap animation writes nothing and arms no timer when the bar detached before its setData callback', () => {
  const definition = cylLoad()
  const b = cylMount(definition, { ...configuration(4, {}), CYLTabBarControllerTabButtonTapAnimation: 'bounce' }, undefined, { stubs: false })
  const setData = b.setData
  const callbacks = []
  const writes = []
  b.setData = function (patch, callback) {
    writes.push(Object.keys(patch))
    setData.call(this, patch)
    if (callback) callbacks.push(callback)
  }
  b.cylPlayTapAnimation('t1')
  assert.equal(callbacks.length, 1, 'the animation waits for its first write')
  definition.lifetimes.detached.call(b)
  writes.length = 0
  callbacks[0]()
  assert.deepEqual(writes, [])
  assert.equal(b.cylAnimationTimer, undefined)
})
