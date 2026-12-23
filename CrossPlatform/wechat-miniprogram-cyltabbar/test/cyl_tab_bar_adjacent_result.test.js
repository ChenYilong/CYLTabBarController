/**
 * [EN] `cylSwitchToAdjacentTab` and `cylSelectAdjacent` answer whether a tab was selected: a tap that only closes an open card, or that
 *      comes while a choice from the card is still settling, switches nothing and answers false (the page's swipe must not count it). Run: `npm test`.
 * [CN] `cylSwitchToAdjacentTab` 与 `cylSelectAdjacent` 返回是否选中了 Tab：只关闭已打开卡片的点击，或在卡片中的选择尚未结束时的点击，
 *      都没有切换任何 Tab，返回 false（页面的滑动不得将其计为一次切换）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tap, moreKey } = require('./helpers/cyl_bar_harness')

const SWIPE = { CYLTabBarControllerSwipeToSwitchTab: true }
const mount = () => cylMount(cylLoad(), configuration(5, {}, SWIPE), undefined, { defer: true })
const selects = (b) => b.events.filter((event) => event.name === 'select').length
const methods = ['cylSwitchToAdjacentTab', 'cylSelectAdjacent']

test('a swipe while the More card is open only closes it and answers false', () => {
  for (const method of methods) {
    const b = mount()
    b.cylSelectIdentifier('t1')
    tap(b, moreKey(b))
    b.flushQueries()
    assert.equal(b.data.cylMoreOpen, true)
    assert.equal(b[method](1), false, method)
    assert.deepEqual([selects(b), b.data.cylMoreOpen, b.data.selectedIdentifier], [0, false, 't1'], method)
  }
})

test('a swipe that selects a tab answers true', () => {
  for (const method of methods) {
    const b = mount()
    b.cylSelectIdentifier('t1')
    assert.equal(b[method](1), true, method)
    assert.equal(selects(b), 1, method)
  }
})

test('a swipe while a choice from the card settles answers false and selects nothing more', () => {
  for (const method of methods) {
    const b = mount()
    b.cylSelectIdentifier('t1')
    tap(b, moreKey(b))
    b.flushQueries()
    b.cylOnCardChoose({ detail: { key: 't4' } })
    const before = selects(b)
    assert.equal(b[method](-1), false, method)
    assert.equal(selects(b), before, method)
    b.cylOnCardClosed()
  }
})
