/**
 * [EN] The look of "More" while its card fades (docs/Tab-Card.md, "Behavior": "More shows its selected look while the card is open"; iOS keeps it until the
 *      card is gone): More keeps its open look until the card reports `closed`, for a chosen row (the old tab does not come back for the 150 ms of the
 *      fade, so the bar does not flash) and for a veil close alike; at `closed` it is rewritten once, then the choice acts. A choice that ends in
 *      `loginrequired` gives the look back to the old tab at that moment. The look of every slot is pinned at 0, 149 and 150 ms of the fade.
 *      Run: `npm test`.
 * [CN] 卡片淡出期间「More」的外观（docs/Tab-Card.md「Behavior」：「More shows its selected look while the card is open」；iOS 会保持到卡片消失）：在卡片报告 `closed` 之前，More 保持打开时的外观，
 *      选择某一行时（淡出的 150 ms 内旧 Tab 不会回来，因此 TabBar 不闪动）与点击遮罩关闭时一样；`closed` 时重写一次，然后选择生效。以 `loginrequired` 结束的选择在那一刻
 *      把外观还给旧 Tab。每个槽位的外观在淡出的 0、149、150 ms 处都有断言。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tap, moreKey } = require('./helpers/cyl_bar_harness')
const { wireCard } = require('./helpers/cyl_card_wiring')

const FADE = 150
const row = (card, key) => card.cylOnRow({ currentTarget: { dataset: { key } } })
const look = (b) => b.data.cylSlots.map((slot) => (slot.isMore ? 'M' : slot.isPlusButton ? '+' : slot.key) + (slot.looksSelected ? '*' : '')).join(' ')
function moreBar(config) {
  const b = cylMount(cylLoad(), config || configuration(5, {}))
  return { b, ...wireCard(b) }
}

test('a chosen row: More keeps its open look for the whole fade, the old tab does not come back; at the end the chosen tab is selected', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = moreBar()
  assert.equal(look(b), 't0* t1 + t2 M', 'closed: t0 selected')
  const closed = look(b)
  tap(b, moreKey(b))
  const open = look(b)
  assert.match(open, /M\*$/, 'open: More looks selected, the current tab keeps its look')
  assert.match(open, /^t0\*/)
  row(card, 't3')
  assert.equal(look(b), open, 'at 0 ms of the fade')
  t.mock.timers.tick(FADE - 1)
  assert.equal(look(b), open, 'at 149 ms')
  t.mock.timers.tick(1)
  assert.match(look(b), /^t0 /, 'at 150 ms the old tab is deselected')
  assert.match(look(b), /M\*$/, 'and More is selected, by the chosen folded tab')
  assert.equal(b.data.selectedIdentifier, 't3')
  assert.notEqual(look(b), closed)
})

test('a veil close: More keeps its open look until the card is gone, then the bar is as before', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = moreBar()
  const closed = look(b)
  tap(b, moreKey(b))
  const open = look(b)
  card.cylOnVeil()
  assert.equal(b.data.cylMoreOpen, false, 'the card is asked to close at once')
  assert.equal(look(b), open, 'at 0 ms')
  t.mock.timers.tick(FADE - 1)
  assert.equal(look(b), open, 'at 149 ms')
  t.mock.timers.tick(1)
  assert.equal(look(b), closed, 'at 150 ms')
})

test('a choice that ends in loginrequired gives the look back to the old tab when the card is gone', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const config = configuration(5, {})
  config.CYLTabBarControllerLoginRequiredTabBarItemIdentifiers = ['t3']
  const b = cylMount(cylLoad(), config, { loggedIn: false })
  const { card } = wireCard(b)
  const closed = look(b)
  tap(b, moreKey(b))
  const open = look(b)
  row(card, 't3')
  t.mock.timers.tick(FADE - 1)
  assert.equal(look(b), open, 'at 149 ms')
  t.mock.timers.tick(1)
  assert.deepEqual(b.events.map((event) => event.name), ['loginrequired'])
  assert.equal(look(b), closed, 'at 150 ms: nothing was selected, the bar is as before')
})

test('closing and opening again inside the fade: the look follows the card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = moreBar()
  tap(b, moreKey(b))
  const open = look(b)
  card.cylOnVeil()
  t.mock.timers.tick(50)
  tap(b, moreKey(b))
  assert.equal(b.data.cylMoreOpen, true)
  assert.equal(look(b), open)
  t.mock.timers.tick(FADE * 3)
  assert.equal(look(b), open, 'the card that opened again is not closed by the first fade')
})

test('a redraw during the fade (a badge arrives) keeps More\'s look too', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = moreBar()
  tap(b, moreKey(b))
  const open = look(b)
  card.cylOnVeil()
  t.mock.timers.tick(50)
  b.cylShowBadgeValue('t0', '3')
  assert.equal(look(b), open, 'rebuilt at 50 ms')
  t.mock.timers.tick(100)
  assert.doesNotMatch(look(b), /M\*/, 'and gone with the card')
})

test('the look is already given back when the choice acts: a handler that reads the bar at loginrequired sees the old tab selected', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const config = configuration(5, {})
  config.CYLTabBarControllerLoginRequiredTabBarItemIdentifiers = ['t3']
  const b = cylMount(cylLoad(), config, { loggedIn: false })
  const { card } = wireCard(b)
  const seen = []
  const emit = b.triggerEvent
  b.triggerEvent = (name, detail) => { seen.push(look(b)); emit(name, detail) }
  tap(b, moreKey(b))
  row(card, 't3')
  t.mock.timers.tick(FADE)
  assert.deepEqual(seen, ['t0* t1 + t2 M'])
})
