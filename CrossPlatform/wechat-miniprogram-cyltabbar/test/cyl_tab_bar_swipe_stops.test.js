/**
 * [EN] Swiping between tabs (P0 to P9 of docs/Tab-Bar-Scroll.md): the shared cases of Tab-Bar-Scroll-Cases.json on the real bar, whose events must be those
 *      of a tap; the plus button, the bar's order, login, and the distance of a swipe. The Mini Program bar has no disabled tab, placeholder or
 *      `shouldSelect`, so the cases with `disabled` or `refused` are left out: of P4 only the function that finds the next stop is checked. Run: `npm test`.
 * [CN] Tab 之间的滑动切换（docs/Tab-Bar-Scroll.md 的 P0 至 P9）：在真实的 TabBar 上运行 Tab-Bar-Scroll-Cases.json 的共享用例，事件必须与点击相同；PlusButton、TabBar 顺序、
 *      登录与滑动距离。小程序 TabBar 没有禁用 Tab、占位项和 `shouldSelect`，因此带 `disabled` 或 `refused` 的用例不运行：P4 只检查寻找下一站的函数。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { DIR, cylLoad, cylMount, configuration, bar, tap, moreKey } = require('./helpers/cyl_bar_harness')
const cases = require('./helpers/cyl_scroll_cases')
const { cylNextStop } = require(path.join(DIR, 'cyl_next_stop.js'))
const { loadModule } = require('./helpers/cyl_load_module')

const behavior = loadModule(path.join(DIR, 'cyl_swipe_behavior.js'), {}, { Behavior: (definition) => definition }).methods

const SWIPE = { CYLTabBarControllerSwipeToSwitchTab: true }
const NO_PAGE = { CYLTabBarItemPageIdentifier: '' }
const swiping = (n, plus) => bar(n, plus, undefined, SWIPE)
const walk = (b, step, method = 'cylSelectAdjacent') => {
  const seen = []
  while (seen.length < 20 && b[method](step)) seen.push(b.cylSelectedKey)
  return seen
}

// [EN] The bar of a shared case: its tabs in the case's order, the plus button "+" at its place, without the symmetry that would move it.
// [CN] 共享用例的 TabBar：Tab 按用例顺序排列，PlusButton「+」在其位置，不启用会移动它的对称布局。
function caseBar(item) {
  const extra = {
    ...SWIPE,
    CYLTabBarControllerTabBarItemsAttributes: item.order.filter((id) => id !== '+').map((id) => ({
      CYLTabBarItemIdentifier: id, CYLTabBarItemTitle: id, CYLTabBarItemImage: `${id}.png`, CYLTabBarItemPageIdentifier: `page-${id}`,
    })),
    CYLTabBarControllerLoginRequiredTabBarItemIdentifiers: item.login || [],
  }
  const plus = item.order.includes('+')
    ? { CYLTabBarItemIdentifier: '+', CYLPlusButtonIndexInTabBar: item.order.indexOf('+'), CYLPlusButtonKeepsItemsSymmetric: false,
        ...(item.plusHasPage ? {} : NO_PAGE) }
    : null
  return bar(0, plus, { loggedIn: false, selectedIdentifier: item.from }, extra)
}

const shared = cases.swipes.filter((item) => !item.disabled && !item.refused)

test('P1, P2, P3, P5, P6, P7: the shared swipes on the bar, with the events of a tap', () => {
  assert.ok(shared.some((item) => item.expectedLogin) && shared.some((item) => item.expected === '+') && shared.some((item) => item.expected === null))
  for (const item of shared) {
    const name = JSON.stringify(item)
    const swiped = caseBar(item)
    const tapped = caseBar(item)
    assert.equal(swiped.cylSelectedKey, item.from, name)
    assert.equal(swiped.cylSelectAdjacent(item.towards === 'next' ? 1 : -1), item.expected !== null, name)
    assert.equal(swiped.cylSelectedKey, item.expected === null ? item.from : item.expected, name)
    const target = item.expected || item.expectedLogin
    if (target) {
      tap(tapped, target)
    }
    assert.deepEqual(swiped.events, tapped.events, name)
    assert.deepEqual(swiped.events.map((event) => event.name), target ? [item.expectedLogin ? 'loginrequired' : 'select'] : [], name)
  }
})

test('P4: a key that is no stop is passed over', () => {
  assert.equal(cylNextStop(['a', 'b', 'c'], 'a', 1, (key) => key !== 'b'), 'c')
  assert.equal(cylNextStop(['a', 'b', 'c'], 'c', -1, (key) => key !== 'b'), 'a')
  assert.equal(cylNextStop(['a', 'b'], 'a', 1, () => false), null)
})

// [EN] One touch on a page with the swipe behaviour: it moves (dx, dy) and is lifted `ms` after it came down; the steps it makes.
// [CN] 带滑动 behavior 的页面上的一次触摸：移动 (dx, dy)，按下 `ms` 后抬起；返回它产生的步进。
function swipe(dx, dy = 0, ms = 2000, stamps = [1000, 1000 + ms]) {
  const steps = []
  const page = { ...behavior, getTabBar: () => ({ cyl_swipe: (step) => steps.push(step) }) }
  page.cylOnSwipeStart({ timeStamp: stamps[0], touches: [{ clientX: 200, clientY: 300 }] })
  page.cylOnSwipeEnd({ timeStamp: stamps[1], changedTouches: [{ clientX: 200 + dx, clientY: 300 + dy }] })
  return steps
}

test('P9: a slow drag is a swipe when it is longer than 60 px, and clearly sideways', () => {
  assert.deepEqual(swipe(-70), [1])
  assert.deepEqual(swipe(70), [-1])
  assert.deepEqual(swipe(-61), [1])
  assert.deepEqual(swipe(-60), [])
  assert.deepEqual(swipe(-90, 60), [1])
  assert.deepEqual(swipe(-89, 60), [])
})

test('P9: a short drag is a swipe when its mean speed is above 500 px/s', () => {
  assert.deepEqual(swipe(-40, 0, 60), [1])
  assert.deepEqual(swipe(40, 0, 60), [-1])
  assert.deepEqual(swipe(-40, 0, 400), [])
  // [EN] The same drag, then 300 ms of rest. [CN] 同样的拖动，之后停住 300 ms。
  assert.deepEqual(swipe(-40, 0, 360), [])
  assert.deepEqual(swipe(-30, 0, 60), [])
  assert.deepEqual(swipe(-31, 0, 60), [1])
  assert.deepEqual(swipe(-40, 30, 60), [])
})

test('P9: under 10 px is never a swipe', () => {
  assert.deepEqual(swipe(-8, 0, 5), [])
  assert.deepEqual(swipe(-10, 0, 5), [1])
})

test('P9: a missing or equal time stamp is no speed, and the length still counts', () => {
  for (const stamps of [[undefined, 1060], [1000, undefined], [undefined, undefined], [1000, 1000], [1060, 1000]]) {
    assert.deepEqual(swipe(-40, 0, 0, stamps), [], String(stamps))
    assert.deepEqual(swipe(-70, 0, 0, stamps), [1], String(stamps))
  }
})

test('P5: no stop past an end, and none from a key that is not in the order', () => {
  assert.equal(cylNextStop(['a', 'b'], 'b', 1, () => true), null)
  assert.equal(cylNextStop(['a', 'b'], 'a', -1, () => true), null)
  assert.equal(cylNextStop(['a', 'b'], 'x', 1, () => true), null)
})

test('P1: a swipe stops at the plus button with a page and leaves it again', () => {
  const b = swiping(4, {})
  assert.deepEqual(walk(b, 1), ['t1', 'plus', 't2', 't3'])
  assert.deepEqual(walk(b, -1), ['t2', 'plus', 't1', 't0'])
  assert.equal(b.events.filter((event) => event.name === 'select' && event.detail.isPlusButton).length, 2)
})

test('P2: a plus button that is only a button is passed over, and its action does not run', () => {
  const b = swiping(4, NO_PAGE)
  assert.deepEqual(walk(b, 1), ['t1', 't2', 't3'])
  assert.deepEqual(walk(b, -1), ['t2', 't1', 't0'])
  assert.ok(b.events.every((event) => event.name !== 'plustap'))
})

test('P3: a folded tab comes after the last visible tab, and "More" is no stop', () => {
  const b = swiping(5, {})
  assert.deepEqual(walk(b, 1), ['t1', 'plus', 't2', 't3', 't4'])
  assert.deepEqual(walk(b, -1), ['t3', 't2', 'plus', 't1', 't0'])
})

test('P3: after the user reordered the tabs, a swipe walks the order the bar shows', () => {
  const b = swiping(5, {})
  tap(b, moreKey(b))
  b.cylOnSheetReorder({ detail: { from: 4, to: 1 } })
  b.cylFinishSheet()
  assert.deepEqual(walk(b, 1), ['t3', 'plus', 't1', 't2', 't4'])
  assert.deepEqual(walk(b, -1), ['t2', 't1', 'plus', 't3', 't0'])
})

test('P6: a swipe obeys the rules of a tap: a tab that needs login starts the login and is not selected', () => {
  const b = bar(4, {}, { loggedIn: false }, { ...SWIPE, CYLTabBarControllerLoginRequiredTabBarItemIdentifiers: ['t1'] })
  assert.equal(b.cylSelectAdjacent(1), false)
  assert.equal(b.events.at(-1).name, 'loginrequired')
  assert.equal(b.cylSelectedKey, 't0')
})

test('the swipe key off: cylSelectAdjacent does nothing, cylSwitchToAdjacentTab still stops at the plus page', () => {
  const b = bar(2, {})
  assert.equal(b.cylSelectAdjacent(1), false)
  assert.deepEqual(walk(b, 1, 'cylSwitchToAdjacentTab'), ['plus', 't1'])
})

test('a plus page reached by a swipe is selected on every live bar of the app', () => {
  const definition = cylLoad()
  const first = cylMount(definition, configuration(4, {}, SWIPE))
  const second = cylMount(definition, configuration(4, {}, SWIPE))
  tap(first, 't1')
  assert.equal(second.cylSelectedKey, 't1')
  assert.equal(first.cylSelectAdjacent(1), true)
  assert.equal(second.cylSelectedKey, 'plus')
  assert.equal(second.data.selectedIdentifier, 'plus')
})
