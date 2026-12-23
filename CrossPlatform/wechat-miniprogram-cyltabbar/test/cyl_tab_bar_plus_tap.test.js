/**
 * [EN] The plus button's tap contract. Without a page (CYLTabBarItemPageIdentifier empty) a tap emits only `plustap`: the plus button is never
 *      selected and keeps the unselected title colour, also when the page passes `selectedIdentifier: 'plus'`. With a page, the first tap emits
 *      `select` and selects it (selected title colour), a second tap emits `reselect`. An open card is closed by the tap and nothing else happens;
 *      after a choice from the card the contract is the same. Run: `npm test`.
 * [CN] PlusButton 的点击约定。没有页面（CYLTabBarItemPageIdentifier 为空）时，点击只发出 `plustap`：PlusButton 从不被选中，保持未选中标题颜色，
 *      即使页面传入 `selectedIdentifier: 'plus'`。有页面时，第一次点击发出 `select` 并选中（选中标题颜色），第二次点击发出 `reselect`。打开的卡片被点击
 *      关闭，不发生其他事；从卡片中选择之后，约定相同。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tap, moreKey, choose } = require('./helpers/cyl_bar_harness')

const COLORS = { CYLTabBarItemTitleColor: '#111111', CYLTabBarItemSelectedTitleColor: '#ff0000' }
const names = (b) => b.events.map((event) => event.name)
const plusSlot = (b) => b.data.cylSlots.find((slot) => slot.isPlusButton)
const colorOf = (b) => /color:\s*([^;]+)/.exec(plusSlot(b).titleStyle)[1].trim().toLowerCase()
const mount = (page, n = 4, properties) => cylMount(cylLoad(), configuration(n, { CYLTabBarItemPageIdentifier: page, ...COLORS }), properties, { defer: true })

test('a plus button without a page emits only plustap, is never selected and keeps the unselected title colour', () => {
  const b = mount('')
  tap(b, 'plus')
  tap(b, 'plus')
  assert.deepEqual(names(b), ['plustap', 'plustap'])
  assert.equal(plusSlot(b).selected, false)
  assert.equal(colorOf(b), '#111111')
})

test('a plus button without a page stays unselected when the page passes selectedIdentifier plus', () => {
  const b = mount('', 4, { selectedIdentifier: 'plus' })
  assert.equal(plusSlot(b).selected, false)
  assert.equal(colorOf(b), '#111111')
  tap(b, 'plus')
  assert.deepEqual(names(b), ['plustap'])
})

test('a plus button with a page emits select, is selected with the selected title colour, then emits reselect', () => {
  const b = mount('pp')
  assert.equal(colorOf(b), '#111111')
  tap(b, 'plus')
  assert.deepEqual(names(b), ['select'])
  assert.equal(plusSlot(b).selected, true)
  assert.equal(colorOf(b), '#ff0000')
  tap(b, 'plus')
  assert.deepEqual(names(b), ['select', 'reselect'])
  assert.equal(plusSlot(b).selected, true)
})

test('with a card open the tap on a plus button only closes the card, without a page and with one', () => {
  for (const page of ['', 'pp']) {
    const b = mount(page, 5)
    tap(b, moreKey(b))
    b.flushQueries()
    assert.equal(b.data.cylMoreOpen, true, `page ${page}: open`)
    tap(b, 'plus')
    assert.deepEqual([page, names(b), b.data.cylMoreOpen, plusSlot(b).selected], [page, [], false, false], `page ${page}: only closes`)
  }
})

test('after a choice from the card the plus button keeps its contract', () => {
  for (const page of ['', 'pp']) {
    const b = mount(page, 5)
    tap(b, moreKey(b))
    b.flushQueries()
    choose(b, 't4')
    const before = names(b).length
    tap(b, 'plus')
    assert.deepEqual(names(b).slice(before), [page ? 'select' : 'plustap'], `page ${page}`)
    assert.equal(plusSlot(b).selected, Boolean(page))
  }
})
