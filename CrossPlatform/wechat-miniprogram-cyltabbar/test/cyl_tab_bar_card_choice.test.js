/**
 * [EN] A chosen row acts after the card is gone (docs/Tab-Card.md, "A chosen row's action runs after the card is gone" and "the card closes, then the
 *      row acts"): the REAL bar wired to the REAL card (test/helpers/cyl_card_wiring.js) closes first, and `select` / `reselect` / `loginrequired` /
 *      `longpressitem` come out once, when the card reports `closed` (unmounted). Rows and the veil ignore input while the card fades; a tap on another
 *      item during the fade does nothing; a route change, a hide or a detach in the middle of the fade still delivers the choice once; a card
 *      closed without a choice delivers nothing; only a row of the open card's own list is ever acted on. Run: `npm test`.
 * [CN] 被选择的行在卡片消失之后才执行（docs/Tab-Card.md「A chosen row's action runs after the card is gone」与「the card closes, then the row acts」）：
 *      真实的 TabBar 与真实的卡片（test/helpers/cyl_card_wiring.js）接线后先关闭，卡片报告 `closed`（已卸载）时才发出一次 `select` / `reselect` /
 *      `loginrequired` / `longpressitem`。淡出期间行与遮罩忽略输入；淡出期间点击其他项不起作用；淡出中途的路由变化、隐藏或 detached 仍然只发出一次选择；
 *      没有选择而关闭的卡片不发出任何事件；只会执行打开的卡片自己列表中的行。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')
const fs = require('node:fs')

const { DIR, cylLoad, cylMount, configuration, tabs, tap } = require('./helpers/cyl_bar_harness')
const { wireCard } = require('./helpers/cyl_card_wiring')
const { declarations } = require('./helpers/wxss')

const CARD_DIR = path.join(DIR, '..', 'cyl-tab-card')
const ITEMS = () => [
  { identifier: 'first', title: 'First item' },
  { identifier: 'second', title: 'Second item', showsUnreadDot: true },
]
const names = (b) => b.events.map((event) => event.name)
const row = (card, key) => card.cylOnRow({ currentTarget: { dataset: { key } } })
const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const FADE = 150

// [EN] 5 tabs and a plus button: t3 and t4 fold into More. [CN] 5 个 Tab 加 PlusButton：t3、t4 折叠进 More。
function moreBar(options) {
  const definition = cylLoad()
  const b = cylMount(definition, configuration(5, {}), undefined, options)
  const wired = wireCard(b)
  return { definition, b, ...wired }
}
function pressBar(options) {
  const definition = cylLoad()
  const config = { ...configuration(4, null), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }
  const b = cylMount(definition, config, undefined, options)
  const wired = wireCard(b)
  return { definition, b, ...wired }
}
// [EN] Counts the choices that reach the bar's handler. [CN] 统计到达 TabBar 处理函数的选择次数。
function countChoices(b) {
  const count = { reached: 0 }
  const original = b.cylOnCardChoose
  b.cylOnCardChoose = function counted(event) { count.reached += 1; return original.call(this, event) }
  return count
}
const openMore = (b) => tap(b, b.data.cylSlots.find((slot) => slot.isMore).key)
const openPress = (t, b) => { press(b, 't1'); t.mock.timers.tick(500); b.cylOnTouchEnd() }

test('More: the select comes after the card is gone, once, with the card unmounted', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = moreBar()
  openMore(b)
  assert.equal(card.data.mounted, true)
  row(card, 't3')
  assert.equal(b.data.cylMoreOpen, false, 'the close is written first')
  assert.deepEqual(names(b), [], 'nothing acts while the card fades')
  t.mock.timers.tick(FADE - 1)
  assert.deepEqual(names(b), [], 'not before the fade is over')
  t.mock.timers.tick(1)
  assert.deepEqual(b.events.map((event) => [event.name, event.mounted]), [['select', false]])
  assert.equal(b.events[0].detail.identifier, 't3')
  assert.equal(b.data.selectedIdentifier, 't3')
  t.mock.timers.tick(1000)
  assert.deepEqual(names(b), ['select'], 'and never again')
})

test('a long press card: longpressitem comes after the card is gone, once, with the card unmounted', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = pressBar()
  openPress(t, b)
  assert.equal(card.data.mounted, true)
  b.events.length = 0
  row(card, 'press-1')
  assert.deepEqual(names(b), [])
  t.mock.timers.tick(FADE)
  assert.deepEqual(b.events.map((event) => [event.name, event.mounted, event.detail.itemIdentifier]), [['longpressitem', false, 'second']])
})

test('a second tap on a fading row or on the veil acts on nothing: no second select, no reselect, no doubletap', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = moreBar({ stubs: false })
  const count = countChoices(b)
  openMore(b)
  row(card, 't3')
  row(card, 't3')
  row(card, 't4')
  card.cylOnVeil()
  row(card, 't3')
  t.mock.timers.tick(FADE)
  row(card, 't3')
  assert.deepEqual(names(b), ['select'])
  assert.equal(b.data.selectedIdentifier, 't3')
  assert.equal(count.reached, 1, 'the card lets one choice through')
})

test('a long press card: a second tap on a fading row or the veil acts on nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = pressBar({ stubs: false })
  const count = countChoices(b)
  openPress(t, b)
  b.events.length = 0
  row(card, 'press-0')
  row(card, 'press-0')
  row(card, 'press-1')
  card.cylOnVeil()
  t.mock.timers.tick(FADE)
  row(card, 'press-0')
  row(card, 'press-0')
  assert.deepEqual(names(b), ['longpressitem'], 'no doubletap with a null detail either')
  assert.equal(count.reached, 1, 'the card lets one choice through')
})

test('a tap on another item during the fade does nothing; the choice still comes', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = moreBar()
  openMore(b)
  row(card, 't3')
  tap(b, 't1')
  tap(b, 'plus')
  tap(b, b.data.cylSlots.find((slot) => slot.isMore).key)
  assert.equal(b.data.selectedIdentifier, 't0', 'the tab tapped during the fade is not selected')
  assert.equal(b.data.cylMoreOpen, false, 'and More does not open again')
  t.mock.timers.tick(FADE)
  assert.deepEqual(names(b), ['select'])
  assert.equal(b.events[0].detail.identifier, 't3')
  tap(b, 't1')
  assert.deepEqual(names(b), ['select', 'select'], 'the bar answers taps again afterwards')
})

test('a touch held during the fade starts no long press', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = pressBar()
  openPress(t, b)
  b.events.length = 0
  row(card, 'press-0')
  press(b, 't1')
  t.mock.timers.tick(FADE + 600)
  assert.deepEqual(names(b), ['longpressitem'], 'no longpress event')
  assert.equal(b.data.cylPressOpen, false, 'and no new card')
})

test('a hide, a route change, a resize or the app going away in the middle of the fade still delivers the choice once', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const closers = {
    hide: ({ definition, b }) => definition.pageLifetimes.hide.call(b),
    show: ({ definition, b }) => definition.pageLifetimes.show.call(b),
    resize: ({ definition, b }) => definition.pageLifetimes.resize.call(b, { windowWidth: 844, windowHeight: 390 }),
    'the bar hides': ({ b }) => b.cylSetTabBarHidden(true),
    'another close': ({ b }) => b.cylCloseMore(),
  }
  Object.entries(closers).forEach(([name, close]) => {
    const wired = moreBar()
    openMore(wired.b)
    row(wired.card, 't3')
    t.mock.timers.tick(FADE / 2)
    close(wired)
    t.mock.timers.tick(FADE)
    assert.deepEqual(names(wired.b), ['select'], name)
    const pressed = pressBar()
    openPress(t, pressed.b)
    pressed.b.events.length = 0
    row(pressed.card, 'press-0')
    t.mock.timers.tick(FADE / 2)
    close(pressed)
    t.mock.timers.tick(FADE)
    assert.deepEqual(names(pressed.b), ['longpressitem'], `${name}: long press card`)
  })
})

test('a detach in the middle of the fade delivers the choice once, at once', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { definition, b, card } = moreBar()
  openMore(b)
  row(card, 't3')
  definition.lifetimes.detached.call(b)
  assert.deepEqual(names(b), ['select'])
  t.mock.timers.tick(1000)
  assert.deepEqual(names(b), ['select'])
})

test('a card closed without a choice delivers nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const wired = moreBar()
  openMore(wired.b)
  wired.card.cylOnVeil()
  t.mock.timers.tick(FADE * 2)
  assert.deepEqual(names(wired.b), [])
  const pressed = pressBar()
  openPress(t, pressed.b)
  pressed.b.events.length = 0
  pressed.card.cylOnVeil()
  t.mock.timers.tick(FADE * 2)
  assert.deepEqual(names(pressed.b), [])
  assert.equal(pressed.card.data.mounted, false)
})

test('only a row of the open card is acted on: a shown tab, a stale key and a row of the other card go nowhere', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const more = moreBar({ stubs: false })
  openMore(more.b)
  ;['t1', 'press-0', 'plus', 'nothing', ''].forEach((key) => more.b.cylOnCardChoose({ detail: { key } }))
  t.mock.timers.tick(FADE)
  assert.deepEqual(names(more.b), [], 'More: nothing')
  assert.equal(more.b.data.cylMoreOpen, true, 'and the card stays open')
  const press = pressBar({ stubs: false })
  openPress(t, press.b)
  press.b.events.length = 0
  ;['t3', 'press-9', 'nothing'].forEach((key) => press.b.cylOnCardChoose({ detail: { key } }))
  t.mock.timers.tick(FADE)
  assert.deepEqual(names(press.b), [], 'long press card: nothing')
  assert.equal(press.b.data.cylPressOpen, true)
})

test('the card ignores a row and the veil while it fades, and reports `closed` once when it is gone', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const { b, card } = moreBar()
  openMore(b)
  card.events.length = 0
  b.cylCloseMore()
  assert.equal(card.data.closing, true)
  row(card, 't3')
  card.cylOnVeil()
  assert.deepEqual(card.events.map((event) => event.name), [], 'no choose, no close while closing')
  t.mock.timers.tick(FADE)
  assert.equal(card.data.mounted, false)
  assert.deepEqual(card.events.map((event) => event.name), ['closed'])
  t.mock.timers.tick(1000)
  assert.deepEqual(card.events.map((event) => event.name), ['closed'])
})

test('the fading card takes no touch (pointer-events), and the template routes the closed signal to the bar', () => {
  const css = path.join(CARD_DIR, 'index.wxss')
  assert.equal(declarations(css, '.cyl-card-out')['pointer-events'], 'none', 'the surface')
  assert.notEqual(declarations(css, '.cyl-card-veil-out')['pointer-events'], 'none', 'the veil keeps catching taps: they must not reach the page')
  const { bindings } = wireCard(cylMount(cylLoad(), configuration(2, null)))
  assert.equal(bindings.closed, 'cylOnCardClosed')
  assert.ok(fs.readFileSync(path.join(CARD_DIR, 'index.js'), 'utf8').includes("triggerEvent('closed'"))
})
