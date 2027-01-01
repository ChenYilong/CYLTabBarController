/**
 * [EN] The widths of a row that scrolls (W2, W5 of docs/Tab-Bar-Scroll.md), as far as the sizer's lines decide them, and the long press card over
 *      such a row (S5): it closes when the row's layout changes under it. Run: `npm test`.
 * [CN] 可滚动行的宽度（docs/Tab-Bar-Scroll.md 的 W2、W5），以 sizer 行所决定的部分为限；以及此行之上的长按卡片（S5）：行的布局在其下变化时关闭。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, tabs, configuration } = require('./helpers/cyl_bar_harness')

const SCROLL = { CYLTabBarControllerScrollMode: 'scrollable' }
const lines = (b, key) => b.data.cylSlots.find((slot) => slot.key === key).sizer.map((line) => [line.text, line.style])
const plusBar = (plus) => cylMount(cylLoad(), configuration(4, plus, SCROLL), undefined)
const tabBar = (second, properties) => cylMount(cylLoad(), { CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? second : {})), ...SCROLL }, properties)
const ONLY_SELECTED = { CYLTabBarItemTitle: 'Me', CYLTabBarItemImage: '', CYLTabBarItemSelectedImage: '/on.png' }

test('W2: the titles of a plus button with CYLPlusButtonSize do not widen its slot', () => {
  assert.deepEqual(lines(plusBar({ CYLPlusButtonSize: { width: 56, height: 56 }, CYLTabBarItemTitle: 'Create a new video' }), 'plus'), [])
  assert.ok(lines(plusBar({ CYLTabBarItemTitle: 'Create a new video' }), 'plus').length > 0)
})

test('W5: a tab with only a selected image holds the icon\'s width, selected or not; one with an animation needs no line', () => {
  for (const selectedIdentifier of ['t0', 't1']) {
    assert.deepEqual(lines(tabBar(ONLY_SELECTED, { selectedIdentifier }), 't1').at(-1), ['', 'width: 28px;'])
  }
  const gif = { CYLTabBarItemImage: '', CYLTabBarItemSelectedImage: '', CYLTabBarGIFURL: '/on.gif', CYLTabBarItemImageURLSize: '{40, 30}' }
  assert.deepEqual(lines(tabBar(gif), 't1').at(-1), ['', 'width: 40px;'], 'a GIF is a selected image too')
  assert.ok(lines(tabBar({ ...ONLY_SELECTED, CYLTabBarLottieURL: '/tab.json' }), 't1').every(([text]) => text !== ''))
})

test('W5: a plus button with a page and only a selected image holds its width; without a page it is never selected', () => {
  const only = { CYLTabBarItemTitle: 'Go', CYLTabBarItemImage: '', CYLTabBarItemSelectedImage: '/on.png' }
  assert.deepEqual(lines(plusBar({ ...only, CYLTabBarItemPageIdentifier: 'go' }), 'plus').at(-1), ['', 'width: 56px;'])
  assert.ok(lines(plusBar({ ...only, CYLTabBarItemPageIdentifier: '' }), 'plus').every(([text]) => text !== ''))
})

const cardItems = (change = {}) => tabs(8, (i) => ({ ...(i === 6 ? { longPressItems: [{ identifier: 'r', title: 'Row' }] } : {}), ...(i === 6 ? ONLY_SELECTED : {}), ...change[i] }))
const cardBar = (properties, options) => cylMount(cylLoad(), { CYLTabBarControllerTabBarItemsAttributes: cardItems() }, properties, options)
const openCard = (b) => b.cylOpenPressCard('t6', b.cylDetail('t6'))

test('S5: a long press card closes when the row\'s layout changes under it: the mode, the space, an earlier title', () => {
  const longer = { CYLTabBarControllerTabBarItemsAttributes: cardItems({ 0: { CYLTabBarItemTitle: 'A much longer title' } }) }
  for (const [what, from, change] of [['to scrollable', {}, { scrollMode: 'scrollable' }], ['to fixed', { scrollMode: 'scrollable' }, { scrollMode: 'fixed' }],
    ['the space', { scrollMode: 'scrollable' }, { itemSpaceInScrollMode: 80 }], ['a title', { scrollMode: 'scrollable' }, { configuration: longer }]]) {
    const b = cardBar(from)
    openCard(b)
    assert.equal(b.data.cylPressOpen, true, what)
    b.setData(change)
    assert.equal(b.data.cylPressOpen, false, what)
  }
})

test('S5: a selection and a badge leave the card open, also over a tab with only a selected image', () => {
  const b = cardBar({ scrollMode: 'scrollable' })
  openCard(b)
  for (const selectedIdentifier of ['t6', 't0']) {
    b.setData({ selectedIdentifier })
    assert.equal(b.data.cylPressOpen, true, selectedIdentifier)
  }
  b.cylShowBadgeValue('Item1', '3')
  b.cylRender()
  assert.equal(b.data.cylPressOpen, true)
})

test('S5: a card asked for before the mode changed does not open', () => {
  const b = cardBar({}, { defer: true })
  openCard(b)
  b.setData({ scrollMode: 'scrollable' })
  b.flushQueries()
  assert.ok(!b.data.cylPressOpen)
})
