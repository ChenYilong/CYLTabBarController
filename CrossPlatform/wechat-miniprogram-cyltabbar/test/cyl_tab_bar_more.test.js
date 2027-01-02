/**
 * [EN] The Mini Program bar with PlusButton symmetry (docs/PlusButton-Symmetry.md): the slots of the bar (tabs, the plus button at the layout's
 *      index, a "More" as the last slot when tabs fold), the dot, the selected state, the card (open, choose, close), the shared selection of the
 *      bars of other tab pages, and the same slots as the previous release with `CYLPlusButtonKeepsItemsSymmetric` false. In the fake runtime of
 *      the other bar tests: data and events, no layout (the widths: cyl_tab_bar_centering.test.js; the plus button against the bar's centre in pixels:
 *      example/test-ui, run in the simulator). Run: `npm test`.
 * [CN] 带 PlusButton 对称的 Mini Program TabBar（docs/PlusButton-Symmetry.md）：TabBar 的槽位（Tab、位于布局索引处的 PlusButton、Tab 折叠时
 *      作为最后一个槽位的「More」）、红点、选中状态、弹层（打开、选择、关闭）、其他 Tab 页面 TabBar 的共享选中，以及
 *      `CYLPlusButtonKeepsItemsSymmetric` 为 false 时与上一个版本相同的槽位。在其他 TabBar 测试使用的模拟运行时中：数据与事件，没有布局
 *      （槽位宽度见 cyl_tab_bar_centering.test.js；PlusButton 与 TabBar 中心的像素差见 example/test-ui，在模拟器中运行）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { rules } = require('./helpers/wxss')

const { layout } = require('../src/cyl-tab-bar/cyl_plus_layout')

const { DIR, range, cylLoad, cylMount, tabs, configuration, bar, shape, tap, moreKey, moreSlot, cardTap } = require('./helpers/cyl_bar_harness')

const PREVIOUS = JSON.parse(fs.readFileSync(path.join(__dirname, 'fixtures', 'plus_index_previous_release.json'), 'utf8'))

test('n tabs and a plus button: tabs, the plus button at the layout index, More last; both sides equal', () => {
  for (const n of range(2, 9)) {
    const b = bar(n, {})
    const { visible, more, plusIndex } = layout(n, null)
    const want = visible.map((i) => `t${i}`)
    want.splice(plusIndex, 0, '+')
    if (more.length) want.push('more')
    assert.deepEqual(shape(b), want, `n ${n}`)
    assert.equal(shape(b).indexOf('+'), shape(b).length - 1 - shape(b).indexOf('+'), `left count equals right count, n ${n}`)
    assert.equal(b.data.cylSlots.filter((slot) => slot.isMore).length, more.length ? 1 : 0, `More only when tabs fold, n ${n}`)
  }
})

test('a custom index does not act under true; with false the slots are the previous release (every golden case)', () => {
  const want = (c) => c.keys
  for (const c of PREVIOUS.bar) {
    const plus = c.requestedIndex === null ? {} : { CYLPlusButtonIndexInTabBar: c.requestedIndex }
    const off = bar(c.n, { ...plus, CYLPlusButtonKeepsItemsSymmetric: false }, { hiddenIdentifiers: c.hidden })
    assert.deepEqual(off.data.cylSlots.map((slot) => slot.key), want(c), `false, n ${c.n} index ${c.requestedIndex} hidden ${c.hidden}`)
    assert.equal(off.data.cylSlots.some((slot) => slot.isMore), false, 'false never folds')
    const on = bar(c.n, plus, { hiddenIdentifiers: c.hidden })
    const shown = c.n - c.hidden.length
    assert.equal(on.data.cylSlots.findIndex((slot) => slot.isPlusButton), layout(shown, null).plusIndex, `true ignores the index ${c.requestedIndex}, n ${shown}`)
  }
})

test('no plus button: no More, whatever the count and the badges', () => {
  const b = bar(7, null)
  assert.deepEqual(shape(b), range(0, 7).map((i) => `t${i}`))
  b.cylShowBadgeValue('t6', '5')
  assert.equal(b.data.cylSlots.some((slot) => slot.isMore || slot.showsDot), false)
  assert.equal(b.data.cylMore || null, null)
})

test('false: no More and no dot even when the tabs would fold', () => {
  const b = bar(7, { CYLPlusButtonKeepsItemsSymmetric: false })
  b.cylShowBadgeValue('t6', '5')
  assert.equal(b.data.cylSlots.some((slot) => slot.isMore), false)
  assert.equal(b.data.cylSlots.filter((slot) => !slot.isPlusButton).length, 7)
})

test('hidden tabs: the layout follows the shown tabs; a hidden plus button leaves no More', () => {
  const b = bar(5, {}, { hiddenIdentifiers: ['t1'] })
  assert.deepEqual(shape(b), ['t0', 't2', '+', 't3', 't4'])
  assert.deepEqual(shape(bar(5, {}, { hiddenIdentifiers: ['plus'] })), range(0, 5).map((i) => `t${i}`))
  const c = bar(6, {})
  assert.deepEqual(shape(c), ['t0', 't1', 't2', '+', 't3', 't4', 't5'])
  c.setData({ hiddenIdentifiers: ['t5'] })
  assert.deepEqual(shape(c), ['t0', 't1', '+', 't2', 'more'], 'five shown tabs fold again')
})

test('the title of More is the localized word, "More" without a table', () => {
  assert.equal(moreSlot(bar(5, {})).title, 'More')
  assert.equal(moreSlot(bar(5, {}, { strings: { More: '更多' } })).title, '更多')
})

test('More shows a dot while any folded tab has a badge, never for a shown tab', () => {
  const b = bar(5, {})
  assert.equal(moreSlot(b).showsDot, false)
  b.cylShowBadgeValue('t0', '2')
  b.cylShowBadgeValue('t2', '•')
  assert.equal(moreSlot(b).showsDot, false, 'shown tabs keep their own badges')
  b.cylShowBadgeValue('t4', '3')
  assert.equal(moreSlot(b).showsDot, true)
  b.cylClearBadge('t4')
  assert.equal(moreSlot(b).showsDot, false)
  b.cylShowBadge('t3')
  assert.equal(moreSlot(b).showsDot, true, 'a dot badge on a folded tab counts too')
  const row = moreSlot(b).rows.find((r) => r.key === 't3')
  assert.equal(row.showsUnreadDot, true, 'and the row of the card keeps the dot')
})

test('More is selected while a folded tab is selected, and only then', () => {
  const b = bar(5, {})
  assert.equal(moreSlot(b).selected, false)
  b.cylSelectIdentifier('t4')
  assert.equal(b.data.cylSlots.find((slot) => slot.isMore).selected, true)
  assert.equal(b.data.cylSlots.filter((slot) => slot.selected).length, 1, 'exactly one slot is selected')
  assert.equal(b.data.selectedIdentifier, 't4', 'the identifier carries the folded tab')
  assert.equal(b.data.selectedIndex, 5, 'a folded tab keeps its position in the tab order, the plus button counted (t4 of five)')
  b.cylSelectIdentifier('t1')
  assert.equal(moreSlot(b).selected, false)
  assert.equal(b.data.cylSlots.find((slot) => slot.key === 't1').selected, true)
})

test('selectedIndex reaches folded tabs too and agrees with the index of the events; More itself is no index', () => {
  const b = bar(5, {})
  b.cylSelectIndex(5)
  assert.equal(b.data.selectedIdentifier, 't4')
  assert.equal(moreSlot(b).selected, true)
  tap(b, 't3')
  const index = b.events.find((event) => event.name === 'select').detail.index
  assert.equal(index, 4)
  assert.equal(b.data.selectedIndex, index, 'the event index fed back into selectedIndex selects the same tab')
  b.cylSelectIndex(6)
  assert.equal(b.data.selectedIdentifier, 't3', 'past the last tab nothing is selected')
  const slots = b.data.cylSlots.length
  assert.equal(slots, 5, 'the bar has five slots, More the last; its position is no tab index')
})

test('the plus button page selected is not More', () => {
  const b = bar(5, {})
  tap(b, 'plus')
  assert.equal(moreSlot(b).selected, false)
})

test('the card lists the folded tabs with icon, title and badge, and the labels of the bar', () => {
  const b = bar(9, {})
  b.cylShowBadgeValue('t7', '12')
  const rows = moreSlot(b).rows
  assert.deepEqual(rows.map((row) => row.key), ['t7', 't8'], 'nine tabs: seven shown, two folded')
  assert.deepEqual(rows.map((row) => row.title), ['Tab 7', 'Tab 8'])
  assert.deepEqual(rows.map((row) => row.image), ['t7.png', 't8.png'])
  assert.deepEqual(rows.map((row) => row.showsUnreadDot), [true, false], 'a trailing dot while that tab has any badge (a count is no dot text)')
  assert.equal(rows[0].accessibilityLabel, 'Tab 7, 12', 'the label is the bar\'s: title, then the badge')
  assert.equal(rows[1].accessibilityLabel, 'Tab 8')
  assert.equal(rows[1].accessibilityIdentifier, 't8')
  const visible = b.data.cylSlots.find((slot) => slot.key === 't0')
  assert.equal(visible.accessibilityLabel, 'Tab 0')
})

test('tapping More opens the card and changes no selection; tapping it again closes it', () => {
  const b = bar(5, {})
  cardTap(b)
  assert.equal(b.data.cylMoreOpen, true)
  assert.deepEqual(b.events, [], 'no select, reselect or plustap')
  assert.equal(b.data.cylSlots.find((slot) => slot.key === 't0').selected, true)
  cardTap(b)
  assert.equal(b.data.cylMoreOpen, false)
})

test('a long press on More asks for the card of the folded tabs (the More-card path, no press rows); see cyl_tab_bar_more_hold.test.js for the rest', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = bar(5, {}, undefined, undefined, { defer: true })
  b.cylOnTouchStart({ currentTarget: { dataset: { key: moreKey(b) } } })
  t.mock.timers.tick(500)
  assert.equal(b.cylQueryQueue.length > 0, true, 'the card is measured')
  b.flushQueries()
  assert.deepEqual([b.data.cylMoreOpen, b.data.cylPressOpen, b.data.cylCardSource], [true, false, 'more'])
  b.cylOnTouchEnd()
})

test('choosing a row selects the folded tab with the event of a tap and closes the card', () => {
  const b = bar(5, {})
  cardTap(b)
  b.cylOnCardChoose({ detail: { key: 't4' } }); b.cylOnCardClosed()
  assert.equal(b.data.cylMoreOpen, false)
  assert.equal(moreSlot(b).selected, true)
  const select = b.events.find((event) => event.name === 'select')
  assert.deepEqual([select.detail.identifier, select.detail.pageIdentifier, select.detail.isPlusButton], ['t4', 'p4', false])
  assert.equal(select.detail.index, 5, 'the position in the bar as if nothing folded, the plus button counted')
  // [EN] The same row again is a reselect, as for a shown tab. [CN] 再次选择同一行是 reselect，与显示的 Tab 相同。
  cardTap(b)
  b.cylOnCardChoose({ detail: { key: 't4' } }); b.cylOnCardClosed()
  assert.equal(b.events[b.events.length - 1].name, 'reselect')
})

test('a folded tab that needs login asks for it and selects nothing', () => {
  const b = bar(5, {}, { loggedIn: false }, { CYLTabBarControllerLoginRequiredTabBarItemIdentifiers: 't3' })
  cardTap(b)
  b.cylOnCardChoose({ detail: { key: 't3' } }); b.cylOnCardClosed()
  assert.equal(b.data.cylMoreOpen, false)
  assert.deepEqual(b.events.map((event) => event.name), ['loginrequired'])
  assert.equal(moreSlot(b).selected, false)
})

test('the card closes on the veil, on a tap on a tab, on a page change, on a resize, when the bar hides and when More goes away', () => {
  const closes = [
    (b) => b.cylCloseMore(),
    (b) => tap(b, 't0'),
    (b) => tap(b, 'plus'),
    (b) => definition.pageLifetimes.hide.call(b),
    (b) => b.setData({ configuration: configuration(4, {}) }),
    (b) => b.setData({ hiddenIdentifiers: ['t4'] }),
    (b) => b.cylSetTabBarHidden(true),
    (b) => b.setData({ tabBarHidden: true }),
    (b) => definition.pageLifetimes.resize.call(b, { size: { windowWidth: 844, windowHeight: 390 } }),
  ]
  const definition = cylLoad()
  for (const [index, close] of closes.entries()) {
    const b = cylMount(definition, configuration(5, {}))
    cardTap(b)
    assert.equal(b.data.cylMoreOpen, true, `open ${index}`)
    close(b)
    assert.equal(b.data.cylMoreOpen, false, `closed by ${index}`)
  }
})

test('a bar of another tab page follows: route sync and the tap on another bar select the folded tab, More is drawn selected', () => {
  const definition = cylLoad()
  const first = cylMount(definition, configuration(5, {}))
  const second = cylMount(definition, configuration(5, {}))
  cardTap(first)
  first.cylOnCardChoose({ detail: { key: 't3' } }); first.cylOnCardClosed()
  assert.equal(moreSlot(first).selected, true)
  assert.equal(moreSlot(second).selected, true, 'the other live bar followed the tap at once')
  // [EN] A page shown later: its own route sync names the page of a folded tab. [CN] 之后显示的页面：它自己的路由同步给出折叠 Tab 的页面。
  const third = cylMount(definition, configuration(5, {}))
  assert.equal(third.cylSelectPage('p4'), true)
  assert.equal(moreSlot(third).selected, true)
  assert.equal(third.data.selectedIdentifier, 't4')
  assert.equal(third.cylSelectPage('nothing'), false)
  third.cylSelectPage('p0')
  assert.equal(moreSlot(third).selected, false)
})

test('a page shown by `show` takes the folded tab that was just tapped', () => {
  const definition = cylLoad()
  const tapped = cylMount(definition, configuration(5, {}))
  cardTap(tapped)
  tapped.cylOnCardChoose({ detail: { key: 't4' } }); tapped.cylOnCardClosed()
  const shown = cylMount(definition, configuration(5, {}))
  shown.cylSelectIdentifier('t0')
  definition.pageLifetimes.show.call(shown)
  assert.equal(moreSlot(shown).selected, true)
})

test('swiping to the next tab goes on into the folded tabs, and back', () => {
  const b = bar(5, {})
  b.cylSelectIdentifier('t2')
  assert.equal(b.cylSwitchToAdjacentTab(1), true)
  assert.equal(b.events.find((event) => event.name === 'select').detail.identifier, 't3')
  assert.equal(moreSlot(b).selected, true)
  assert.equal(b.cylSwitchToAdjacentTab(-1), true)
  assert.equal(b.events[b.events.length - 1].detail.identifier, 't2')
  assert.equal(moreSlot(b).selected, false)
})

test('keys stay unique, also when a tab is called like More', () => {
  const b = cylMount(cylLoad(), { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 4 ? { CYLTabBarItemIdentifier: 'cyl-more' } : {})) })
  const keys = b.data.cylSlots.map((slot) => slot.key)
  assert.equal(new Set(keys).size, keys.length)
  assert.equal(moreSlot(b).isMore, true)
  assert.notEqual(moreKey(b), 'cyl-more')
})

test('right to left: More is the last slot in data order, so a mirrored bar puts it leftmost with no other rule (the card mirrors in cyl_tab_card_component)', () => {
  const b = bar(5, {})
  assert.equal(shape(b)[shape(b).length - 1], 'more')
})

// [EN] The data order alone mirrors nothing: the bar must take the page's direction and reverse nothing of its own. The mirrored positions are measured in example/test-ui. [CN] 仅有数据顺序不会镜像：TabBar 必须沿用页面方向且自身不做任何反转。镜像后的位置在 example/test-ui 中实测。
test('right to left: no rule of the bar or of a tab item pins the direction, reorders or reverses', () => {
  for (const component of ['.', path.join('..', 'cyl-tab-bar-item')]) {
    for (const { selectors, declarations } of rules(path.join(DIR, component, 'index.wxss'))) {
      assert.equal(declarations.direction, undefined, `${selectors} sets direction`)
      assert.equal(declarations.order, undefined, `${selectors} sets order`)
      assert.doesNotMatch(`${declarations['flex-direction']} ${declarations['flex-flow']}`, /reverse/, `${selectors} reverses`)
    }
  }
})

test('every slot is flex 1 and none has its own width or flex (the plus slot, More, tabs); the rules that keep them equal are in cyl_tab_bar_centering', () => {
  const wxss = fs.readFileSync(path.join(DIR, 'index.wxss'), 'utf8')
  assert.match(/\.cyl-tab\s*\{([^}]*)\}/.exec(wxss)[1], /flex:\s*1;/)
  for (const selector of ['cyl-plus-slot', 'cyl-more-slot']) {
    const rule = new RegExp(`\\.${selector}\\s*\\{([^}]*)\\}`).exec(wxss)
    assert.ok(!rule || !/(^|[\s;])(flex|width|min-width|max-width|flex-basis|flex-grow)\s*:/.test(rule[1]), `${selector} sets no flex or width`)
  }
  for (const n of range(2, 9)) {
    const b = bar(n, {})
    assert.ok(b.data.cylSlots.every((slot) => !slot.itemStyle), `no slot has an inline style, n ${n}`)
  }
})

test('a selection by the app does not close an open card (docs/Tab-Card.md, "Behavior")', () => {
  const b = cylMount(cylLoad(), configuration(5, {}), undefined, { defer: true })
  cardTap(b)
  b.flushQueries()
  assert.equal(b.data.cylMoreOpen, true)
  b.cylSelectIdentifier('t1')
  assert.equal(b.data.cylMoreOpen, true, 'the card stays')
})
