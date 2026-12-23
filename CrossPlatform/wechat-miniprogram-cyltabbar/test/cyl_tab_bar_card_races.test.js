/**
 * [EN] A card is asked for in two steps: the control is measured (a selector query, asynchronous on a device), then the card opens from the answer.
 *      Whatever happens in between (a tap elsewhere, also on the current tab, on a plus button without a page and on a tab that asks for a login, a
 *      selection, the bar hiding, a change of the tabs or of the pressed tab's rows, the page leaving, a resize, the app going to the background, a
 *      new request of the other card, the bar detaching) cancels the request: one token for More and the long press card, bumped by every close,
 *      every selection and every new request, and checked with `tabBarHidden` in both answers. An open card also goes when the bar's tabs change
 *      under it (its anchor or its rows are stale). The harness defers the query answers (`flushQueries`). Run: `npm test`.
 * [CN] 卡片分两步请求：先测量控件（选择器查询，真机上是异步的），再按应答打开卡片。期间发生的任何事（点击别处、选中、TabBar 隐藏、页面离开、尺寸变化、App 进入后台、
 *      另一张卡片的新请求、TabBar 被移除）都会取消该请求：More 与长按卡片共用一个令牌，每次关闭、每次选中、每次新请求都会使其递增，并在两种应答中与
 *      `tabBarHidden` 一起检查。打开的卡片在 TabBar 的 Tab 发生变化时也会关闭（其锚点或行已过期）。测试工具推迟查询应答（`flushQueries`）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey } = require('./helpers/cyl_bar_harness')

const ITEMS = () => [{ identifier: 'first', title: 'First item' }, { identifier: 'second', title: 'Second item' }]
const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const names = (b) => b.events.map((event) => event.name)
const open = (b) => [b.data.cylMoreOpen, b.data.cylPressOpen]

function moreBar(definition = cylLoad(), n = 5) {
  const b = cylMount(definition, configuration(n, {}), undefined, { defer: true })
  return { definition, b }
}
// [EN] A bar whose second tab has long press rows. [CN] 第二个 Tab 带长按行的 TabBar。
function pressBar(definition = cylLoad(), n = 4) {
  const config = { ...configuration(n, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(n, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }
  const b = cylMount(definition, config, undefined, { defer: true })
  return { definition, b }
}
const askMore = (b) => { tap(b, moreKey(b)) }
// [EN] A long press on t1 with its lift (the tap of the finished press is swallowed). [CN] 在 t1 上的长按及其抬起（已完成长按的 tap 被吞掉）。
const askPress = (t, b) => { press(b, 't1'); t.mock.timers.tick(500); b.cylOnTouchEnd(); tap(b, 't1') }

// [EN] What can happen between the request and the answer. [CN] 请求与应答之间可能发生的事。
const interruptions = {
  'the page hides': ({ definition, b }) => definition.pageLifetimes.hide.call(b),
  'the page shows again': ({ definition, b }) => definition.pageLifetimes.show.call(b),
  'a resize': ({ definition, b }) => definition.pageLifetimes.resize.call(b, { windowWidth: 844, windowHeight: 390 }),
  'the bar hides and shows again': ({ b }) => { b.setData({ tabBarHidden: true }); b.setData({ tabBarHidden: false }) },
  'the bar hides': ({ b }) => b.setData({ tabBarHidden: true }),
  'the bar is hidden through the method': ({ b }) => b.cylSetTabBarHidden(true),
  'another close': ({ b }) => b.cylCloseMore(),
  'a tap on a tab': ({ b }) => tap(b, 't1'),
  'a tap on the current tab (reselect)': ({ b }) => tap(b, 't0'),
  'a tap on the plus button': ({ b }) => tap(b, 'plus'),
  'a selection by the app': ({ b }) => b.cylSelectIdentifier('t2'),
  'the bar detaches': ({ definition, b }) => definition.lifetimes.detached.call(b),
}

test('More: nothing that happens while the frame is measured lets the late answer open the card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  Object.entries(interruptions).forEach(([name, interrupt]) => {
    const wired = moreBar()
    askMore(wired.b)
    interrupt(wired)
    wired.b.flushQueries()
    assert.deepEqual(open(wired.b), [false, false], name)
    wired.b.setData({ tabBarHidden: false })
    assert.deepEqual(open(wired.b), [false, false], `${name}: and a hidden bar shown again brings nothing back`)
  })
})

test('More: a tap on More while it is measured is still ignored, and an answered request opens the card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = moreBar()
  askMore(b)
  askMore(b)
  assert.equal(b.cylQueryQueue.length, 1, 'one measurement')
  b.flushQueries()
  assert.deepEqual(open(b), [true, false])
})

test('a query that is never answered locks More for a second, not for good', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = moreBar()
  askMore(b)
  askMore(b)
  assert.equal(b.cylQueryQueue.length, 1)
  t.mock.timers.tick(1000)
  askMore(b)
  assert.equal(b.cylQueryQueue.length, 2, 'asked again after the unlock')
  b.cylQueryQueue.splice(0, 1)
  b.flushQueries()
  assert.deepEqual(open(b), [true, false], 'the newest request opens the card')
})

test('the long press card: nothing that happens while the control is measured lets the late answer open it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  Object.entries(interruptions).forEach(([name, interrupt]) => {
    const wired = pressBar()
    askPress(t, wired.b)
    assert.equal(wired.b.cylQueryQueue.length, 1, name)
    interrupt(wired)
    wired.b.flushQueries()
    assert.deepEqual(open(wired.b), [false, false], name)
  })
})

test('the app going to the background or a route change while a card is measured cancels it too', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const listeners = {}
  const definition = cylLoad()
  ;['onAppHide', 'onAppRoute'].forEach((name) => { global.wx[name] = (listener) => { listeners[name] = listener } })
  const more = moreBar(definition)
  askMore(more.b)
  listeners.onAppHide()
  more.b.flushQueries()
  assert.deepEqual(open(more.b), [false, false], 'More: background')
  const route = moreBar(definition)
  askMore(route.b)
  listeners.onAppRoute()
  route.b.flushQueries()
  assert.deepEqual(open(route.b), [false, false], 'More: route')
  const held = pressBar(definition)
  askPress(t, held.b)
  listeners.onAppHide()
  held.b.flushQueries()
  assert.deepEqual(open(held.b), [false, false], 'long press: background')
})

test('one token for both cards: the newest request wins, the older answer opens nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const config = { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }
  const b = cylMount(definition, config, undefined, { defer: true })
  askPress(t, b)
  tap(b, moreKey(b))
  b.cylQueryQueue.shift()()
  assert.deepEqual(open(b), [false, false], 'the older answer of the long press card opens nothing')
  b.flushQueries()
  assert.deepEqual(open(b), [true, false], 'More was asked for last')
  b.cylCloseMore()
  const c = cylMount(definition, config, undefined, { defer: true })
  tap(c, moreKey(c))
  askPress(t, c)
  c.flushQueries()
  assert.deepEqual(open(c), [false, true], 'the long press was asked for last')
})

test('a request after an interruption works: the card opens from its own answer', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { definition, b } = moreBar()
  askMore(b)
  definition.pageLifetimes.hide.call(b)
  b.flushQueries()
  askMore(b)
  b.flushQueries()
  assert.deepEqual(open(b), [true, false])
})

test('an open card goes when the bar\'s tabs change under it; a copy of the same configuration does not close it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const seven = () => { const w = moreBar(cylLoad(), 7); askMore(w.b); w.b.flushQueries(); assert.equal(w.b.data.cylMoreOpen, true); return w }
  const hiding = seven()
  hiding.b.setData({ hiddenIdentifiers: ['t6'] })
  assert.equal(hiding.b.data.cylMoreOpen, false, 'a folded tab hidden: the More slot moved')
  const renamed = seven()
  const next = JSON.parse(JSON.stringify(renamed.b.data.configuration))
  next.CYLTabBarControllerTabBarItemsAttributes.forEach((tab, i) => { tab.CYLTabBarItemIdentifier = `u${i}` })
  renamed.b.setData({ configuration: next })
  assert.equal(renamed.b.data.cylMoreOpen, false, 'a new configuration with other tabs in the same places: the rows and the shown tabs are not the ones it opened over')
  const folding = seven()
  folding.b.setData({ hiddenIdentifiers: ['t1', 't2', 't3', 't4'] })
  assert.equal(folding.b.data.cylMoreOpen, false, 'tabs hidden: the More slot moved or is gone')
  const same = seven()
  same.b.setData({ configuration: JSON.parse(JSON.stringify(same.b.data.configuration)) })
  assert.equal(same.b.data.cylMoreOpen, true, 'a copy of the same configuration changes nothing')
  same.b.cylShowBadgeValue('t6', '3')
  assert.equal(same.b.data.cylMoreOpen, true, 'a badge only refreshes the rows')
})

test('the long press card goes when its tab is hidden or its rows change; a copy of the same configuration does not close it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const opened = () => { const w = pressBar(); askPress(t, w.b); w.b.flushQueries(); assert.equal(w.b.data.cylPressOpen, true); return w }
  const hidden = opened()
  hidden.b.setData({ hiddenIdentifiers: ['t1'] })
  assert.equal(hidden.b.data.cylPressOpen, false, 'the pressed tab is gone')
  const changed = opened()
  const next = JSON.parse(JSON.stringify(changed.b.data.configuration))
  next.CYLTabBarControllerTabBarItemsAttributes[1].longPressItems = [{ identifier: 'other', title: 'Other' }]
  changed.b.setData({ configuration: next })
  assert.equal(changed.b.data.cylPressOpen, false, 'its rows changed: the card shows rows that are no longer the tab\'s')
  const same = opened()
  same.b.setData({ configuration: JSON.parse(JSON.stringify(same.b.data.configuration)) })
  assert.equal(same.b.data.cylPressOpen, true, 'a copy of the same configuration changes nothing')
  same.b.cylShowBadgeValue('t3', '1')
  assert.equal(same.b.data.cylPressOpen, true, 'a badge elsewhere changes nothing')
})

test('a torn-down bar\'s pending long press starts nothing: no event, no card, no other card closed', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const live = moreBar(definition)
  askMore(live.b)
  live.b.flushQueries()
  assert.equal(live.b.data.cylMoreOpen, true)
  const dead = pressBar(definition)
  press(dead.b, 't1')
  definition.lifetimes.detached.call(dead.b)
  t.mock.timers.tick(600)
  dead.b.flushQueries()
  assert.deepEqual(names(dead.b), [], 'no longpress from a bar that is gone')
  assert.equal(live.b.data.cylMoreOpen, true, 'the live bar\'s card stays')
})

// [EN] Bars for the taps that select nothing: a plus button without a page, a tab that needs a login. [CN] 不选中任何项的点击所需的 TabBar：没有页面的 PlusButton、需要登录的 Tab。
const variant = (kind, extra) => {
  const config = kind === 'more'
    ? configuration(5, { CYLTabBarItemPageIdentifier: '', ...extra.plus }, extra.more)
    : { ...configuration(4, { CYLTabBarItemPageIdentifier: '', ...extra.plus }, extra.more), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }
  return cylMount(cylLoad(), config, { loggedIn: extra.loggedIn !== false }, { defer: true })
}
const ask = (t, kind, b) => (kind === 'more' ? askMore(b) : askPress(t, b))

test('a tap that selects nothing still cancels the request: a plus button without a page (plustap), a login-required tab (loginrequired)', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const kind of ['more', 'press']) {
    const plus = variant(kind, {})
    ask(t, kind, plus)
    tap(plus, 'plus')
    plus.flushQueries()
    assert.deepEqual([kind, names(plus).filter((name) => name !== 'longpress'), open(plus)], [kind, ['plustap'], [false, false]], `${kind}: plustap`)
    const login = variant(kind, { loggedIn: false, more: { CYLTabBarControllerLoginRequiredTabBarItemIdentifiers: ['t2'] } })
    ask(t, kind, login)
    tap(login, 't2')
    login.flushQueries()
    assert.deepEqual([kind, names(login).filter((name) => name !== 'longpress'), open(login)], [kind, ['loginrequired'], [false, false]], `${kind}: loginrequired`)
  }
})

test('the lift of the long press itself does not cancel the long press card it asked for', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = pressBar()
  askPress(t, b)
  assert.deepEqual(names(b), ['longpress'], 'the swallowed lift sent nothing')
  b.flushQueries()
  assert.deepEqual(open(b), [false, true])
})

test('a change in flight: the tabs the bar shows, the plus button, or the pressed tab\'s rows: the late answer opens nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const changes = {
    'a visible tab is hidden': (b) => b.cylSetHiddenIdentifiers(['t0']),
    'another visible tab (not the selected one, not the pressed one) is hidden': (b) => b.cylSetHiddenIdentifiers(['t2']),
    'the plus button is hidden': (b) => b.cylSetHiddenIdentifiers(['plus']),
  }
  for (const [name, change] of Object.entries(changes)) {
    const more = moreBar().b
    askMore(more)
    change(more)
    more.flushQueries()
    assert.deepEqual(open(more), [false, false], `More: ${name}`)
    const pressed = pressBar().b
    askPress(t, pressed)
    change(pressed)
    pressed.flushQueries()
    assert.deepEqual(open(pressed), [false, false], `press: ${name}`)
  }
  const rows = pressBar().b
  askPress(t, rows)
  const config = rows.data.configuration
  rows.setData({ configuration: { ...config, CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: [{ identifier: 'new', title: 'New item' }] } : {})) } })
  rows.flushQueries()
  assert.deepEqual(open(rows), [false, false], 'the rows of the pressed tab changed in flight')
})

test('a redraw that changes neither the selection nor the tabs leaves the request alone', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const more = moreBar().b
  askMore(more)
  more.cylShowBadgeValue('t0', '2')
  more.setData({ configuration: { ...more.data.configuration } })
  more.flushQueries()
  assert.deepEqual(open(more), [true, false], 'More')
  const pressed = pressBar().b
  askPress(t, pressed)
  pressed.cylShowBadgeValue('t0', '2')
  pressed.flushQueries()
  assert.deepEqual(open(pressed), [false, true], 'press')
})

test('an open long press card closes when its plus button is hidden (the plus belongs to the card\'s anchor)', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = pressBar()
  askPress(t, b)
  b.flushQueries()
  assert.deepEqual(open(b), [false, true])
  b.cylSetHiddenIdentifiers(['plus'])
  assert.deepEqual(open(b), [false, false])
})

test('the plus button\'s place is part of the anchor: moving it (symmetry off) in flight or under an open long press card drops the card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const make = (index) => {
    const config = { ...configuration(4, { CYLTabBarItemPageIdentifier: 'pp', CYLPlusButtonKeepsItemsSymmetric: false, CYLPlusButtonIndexInTabBar: index }), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }
    return config
  }
  const inFlight = cylMount(cylLoad(), make(1), undefined, { defer: true })
  askPress(t, inFlight)
  inFlight.setData({ configuration: make(3) })
  inFlight.flushQueries()
  assert.deepEqual(open(inFlight), [false, false], 'in flight')
  const opened = cylMount(cylLoad(), make(1), undefined, { defer: true })
  askPress(t, opened)
  opened.flushQueries()
  assert.deepEqual(open(opened), [false, true])
  opened.setData({ configuration: make(3) })
  assert.deepEqual(open(opened), [false, false], 'open')
})

test('More: a tab hidden in flight that leaves More in place still drops the late answer (the frame is of the old bar)', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b } = moreBar(cylLoad(), 9)
  assert.ok(b.data.cylSlots.some((slot) => slot.isMore))
  askMore(b)
  b.cylSetHiddenIdentifiers(['t1', 't2'])
  assert.ok(b.data.cylSlots.some((slot) => slot.isMore), 'More is still there')
  b.flushQueries()
  assert.deepEqual(open(b), [false, false])
})
