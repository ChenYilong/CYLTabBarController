// The Home demo "Index without the PlusButton" row (Item 28) with a "More" on the bar: the next tab walks the tab order (the folded tabs
// follow the shown ones, More is no tab), and the row shows the property `selectedIndex` of the bar. 首页「不含 PlusButton 的序号」演示行（第 28 项）
// 在带「More」的 TabBar 上：下一个 Tab 按 Tab 顺序前进（折叠的 Tab 紧跟显示的 Tab，「More」不是 Tab），并显示 TabBar 的 `selectedIndex` 属性。
const test = require('node:test')
const assert = require('node:assert/strict')
const { cylNextTabKey, cylDemoSelection } = require('../example/miniprogram/utils/cyl_next_tab')
const { bar, tap, moreKey, cardTap } = require('./helpers/cyl_bar_harness')

const slots = (b) => b.data.cylSlots
const walk = (b, steps) => {
  const keys = []
  for (let i = 0; i < steps; i += 1) {
    const key = cylNextTabKey(slots(b))
    keys.push(key)
    tap(b, key)
    if (b.data.cylMoreOpen) b.cylCloseMore()
  }
  return keys
}

test('without More the next tab skips the plus button and wraps', () => {
  const b = bar(4, {})
  assert.deepEqual(walk(b, 5), ['t1', 't2', 't3', 't0', 't1'])
})

test('with More the next tab goes on into the folded tabs, never to the More slot, and wraps to the first', () => {
  const b = bar(5, {})
  assert.deepEqual(slots(b).map((slot) => slot.key).slice(-1), [moreKey(b)])
  assert.deepEqual(walk(b, 6), ['t1', 't2', 't3', 't4', 't0', 't1'])
  assert.equal(b.data.cylMoreOpen, false)
})

test('three tabs and a plus button: Home, plus, More(two tabs)', () => {
  const b = bar(3, {})
  assert.deepEqual(walk(b, 4), ['t1', 't2', 't0', 't1'])
})

test('the row shows the bar\'s selectedIndex property (tab order, the plus button counted) and the tab\'s own title', () => {
  const b = bar(3, {})
  cardTap(b)
  b.cylOnCardChoose({ detail: { key: 't2' } }); b.cylOnCardClosed()
  const row = cylDemoSelection(slots(b), b.data.selectedIndex)
  assert.equal(b.data.selectedIndex, 3, 'the bar: t2 of three, the plus button counted')
  assert.deepEqual(row, { selectedIndex: 3, indexWithoutPlus: 2, title: 'Tab 2' })
  b.cylSelectIdentifier('t0')
  assert.deepEqual(cylDemoSelection(slots(b), b.data.selectedIndex), { selectedIndex: 0, indexWithoutPlus: 0, title: 'Tab 0' })
  assert.deepEqual(cylDemoSelection([{ key: 't0', title: 'A', selected: false }], -1), { selectedIndex: '-', indexWithoutPlus: '-', title: '-' }, 'nothing selected')
  const plusPage = [{ key: 't0', title: 'A', selected: false }, { key: 'plus', isPlusButton: true, title: 'Plus', selected: true }]
  assert.deepEqual(cylDemoSelection(plusPage, 1), { selectedIndex: 1, indexWithoutPlus: '-', title: 'Plus' }, 'the page of the plus button is selected: its title, no tab index')
  assert.equal(cylDemoSelection([{ key: 't0', title: 'A', selected: false }, { key: 'plus', isPlusButton: true, title: 'Plus', selected: false }], -1).title, '-', 'the plus button is not selected')
})
