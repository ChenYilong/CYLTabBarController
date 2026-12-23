/**
 * [EN] Defects of the first version of "More" (each reproduced): the `tabBarHidden` property did not close the
 *      popup, a stale long press swallowed the next tap on a row, and the folded-tab code of `cylDetail` and `cylPlayTapAnimation` ran in
 *      no test (the harness stubbed the three methods around it). These tests run with the real methods. Run: `npm test`.
 * [CN] 「More」第一版中的缺陷（均已复现）：`tabBarHidden` 属性不会关闭弹层；过期的长按标记吞掉了下一次对行的点击；
 *      `cylDetail` 与 `cylPlayTapAnimation` 中针对折叠 Tab 的代码没有被任何测试执行（测试框架把周围的三个方法打了桩）。这些测试使用真实方法。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, bar, tap, moreKey, moreSlot } = require('./helpers/cyl_bar_harness')

const choose = (b, key) => b.cylOnMoreTap({ type: 'tap', currentTarget: { dataset: { key } } })
const names = (b) => b.events.map((event) => event.name)

test('the tabBarHidden property closes More, and showing the bar again does not bring it back', () => {
  const b = bar(5, {})
  tap(b, moreKey(b))
  assert.equal(b.data.cylMoreOpen, true)
  b.setData({ tabBarHidden: true })
  assert.equal(b.data.cylMoreOpen, false, 'the property alone closes it')
  b.setData({ tabBarHidden: false })
  assert.equal(b.data.cylMoreOpen, false, 'it stays closed')
  tap(b, moreKey(b))
  b.cylSetTabBarHidden(true)
  b.cylSetTabBarHidden(false)
  assert.equal(b.data.cylMoreOpen, false, 'the method too')
})

test('a long press that ended without a tap does not swallow the next tap on a row', async () => {
  const b = bar(5, {})
  tap(b, moreKey(b))
  // [EN] A shown tab stays touchable above the veil: hold it past the long press duration, then slide off (touchmove, no tap follows). [CN] 显示的 Tab 在遮罩之上仍可触摸：按住超过长按时长，然后滑出（touchmove，之后没有 tap）。
  b.cylModel.longPressDuration = 0.001
  b.cylOnTouchStart({ currentTarget: { dataset: { key: 't0' } } })
  await new Promise((resolve) => setTimeout(resolve, 20))
  assert.deepEqual(names(b), ['longpress'])
  assert.equal(b.cylLongPressed, true)
  b.cylOnTouchEnd()
  choose(b, 't3')
  assert.deepEqual(names(b), ['longpress', 'select'], 'the row is chosen: select follows the long press')
  assert.equal(b.data.selectedIdentifier, 't3')
  assert.equal(b.cylLongPressed, false)
})

test('a long press on a tab still swallows its own tap (unchanged)', () => {
  const b = bar(5, {})
  b.cylLongPressed = true
  tap(b, 't2')
  assert.deepEqual(names(b), [], 'the tap that ends a long press selects nothing')
  assert.equal(b.cylLongPressed, false)
  tap(b, 't2')
  assert.deepEqual(names(b), ['select'])
})

test('folded tabs with the real tap code: the double tap and the events carry the tab-order index, no tap animation key is set', () => {
  const b = bar(5, {}, {}, { CYLTabBarControllerTabButtonTapAnimation: 'scale' }, { stubs: false })
  tap(b, 't0')
  assert.equal(b.data.cylAnimatingIdentifier, 't0', 'a shown tab plays the tap animation')
  clearTimeout(b.cylAnimationTimer)
  tap(b, moreKey(b))
  choose(b, 't4')
  choose(b, 't4')
  return new Promise((resolve) => setTimeout(resolve, 5)).then(() => {
    clearTimeout(b.cylAnimationTimer)
    const by = (name) => b.events.filter((event) => event.name === name && event.detail.identifier === 't4').map((event) => event.detail.index)
    assert.deepEqual(by('select'), [5], 'five tabs and the plus button: t4 is position 5')
    assert.deepEqual(by('reselect'), [5])
    assert.deepEqual(by('doubletap'), [5], 'the double tap reports the tab order index, not -1')
    assert.notEqual(b.data.cylAnimatingIdentifier, 't4', 'a folded tab has no slot to animate')
    assert.equal(b.data.cylAnimatingIdentifier, 't0', 'the animation of the shown tab is untouched')
  })
})

test('More has its own colours: the first tab\'s, selected only while a folded tab is selected', () => {
  const definition = cylLoad()
  const config = configuration(5, {})
  config.CYLTabBarControllerTabBarItemsAttributes[0].CYLTabBarItemTitleColor = '#112233'
  config.CYLTabBarControllerTabBarItemsAttributes[0].CYLTabBarItemSelectedTitleColor = '#445566'
  const b = cylMount(definition, config)
  assert.equal(moreSlot(b).titleStyle, 'color: #112233;')
  assert.equal(moreSlot(b).dotStyle, 'background-color: #112233;')
  b.cylSelectIdentifier('t4')
  assert.equal(moreSlot(b).titleStyle, 'color: #445566;')
  assert.equal(moreSlot(b).dotStyle, 'background-color: #445566;')
})
