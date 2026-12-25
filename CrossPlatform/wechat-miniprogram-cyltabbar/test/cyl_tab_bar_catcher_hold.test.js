/**
 * [EN] A hold on the catcher over the bar. While a card is open, a finger held on a tab, the plus button or "More" for 350 ms or more gets WeChat's native
 *      longpress on the catcher (it binds `catchlongpress`, which keeps the host's own `bind:longpress` from running) and no `tap` after it. The catcher has the
 *      recovery the veil has (`src/cyl-utils/cyl_tap_recovery.js`): a hold of 340 ms or more with no move, 60 ms after the lift, closes the card once and goes no
 *      further (no select, reselect, plustap, longpress, longpressitem, second card); a shorter hold, a move or a cancel closes nothing here (the tap, or the
 *      swipe, is not a hold). A real tap that still comes does nothing more. Run: `npm test`.
 * [CN] 按住 TabBar 之上的捕获层。卡片打开期间，手指在 Tab、PlusButton 或「More」上按住 350 ms 或更久时，微信在捕获层上触发原生 longpress（它绑定了 `catchlongpress`，
 *      使宿主自己的 `bind:longpress` 不会运行），之后不再发出 `tap`。捕获层使用与遮罩相同的补回（`src/cyl-utils/cyl_tap_recovery.js`）：未移动、按住至少 340 ms，
 *      抬起 60 ms 后只关闭一次卡片，不再有后续（没有 select、reselect、plustap、longpress、longpressitem，也没有第二张卡片）；更短的按住、移动或取消在这里不关闭任何东西
 *      （那是点击或滑动，不是按住）。仍会到来的真实 tap 不再做任何事。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey, DIR, cardTap } = require('./helpers/cyl_bar_harness')
const wxml = require('./helpers/wxml')

const ITEMS = () => [{ identifier: 'first', title: 'First item' }]
const names = (b) => b.events.map((event) => event.name)
const open = (b) => [b.data.cylMoreOpen, b.data.cylPressOpen]
const moreBar = () => cylMount(cylLoad(), configuration(5, {}), undefined, { defer: true })
const pressBar = () => cylMount(cylLoad(), { ...configuration(4, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: ITEMS() } : {})) }, undefined, { defer: true })
const openMore = (b) => { cardTap(b); b.flushQueries() }
const openPress = (t, b) => { b.cylOnTouchStart({ currentTarget: { dataset: { key: 't1' } } }); t.mock.timers.tick(500); b.cylOnTouchEnd(); tap(b, 't1'); b.flushQueries() }
const opened = (t, kind) => { const b = kind === 'more' ? moreBar() : pressBar(); if (kind === 'more') openMore(b); else openPress(t, b); return b }
const at = (key) => ({ currentTarget: { dataset: { key } } })

test('a hold of 340 ms or more on the catcher closes the card once, 60 ms after the lift, and reaches nothing else', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const kind of ['more', 'press']) {
    for (const ms of [340, 400, 499, 500, 900, 5000]) {
      const b = opened(t, kind)
      const before = names(b).length
      let closes = 0
      const close = b.cylCloseMore
      b.cylCloseMore = function () { closes += 1; return close.call(this) }
      b.cylOnCatcherTouchStart(at('plus'))
      t.mock.timers.tick(ms)
      b.cylOnCatcherTouchEnd(at('plus'))
      assert.deepEqual([kind, ms, open(b)[kind === 'more' ? 0 : 1]], [kind, ms, true], 'not before the 60 ms')
      t.mock.timers.tick(60)
      assert.deepEqual([kind, ms, open(b), closes, names(b).slice(before)], [kind, ms, [false, false], 1, []])
      t.mock.timers.tick(2000)
      assert.equal(closes, 1, 'once')
    }
  }
})

test('a shorter hold, a move and a cancel on the catcher close nothing by themselves; a real tap after a recovery does nothing more', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const short = opened(t, 'more')
  short.cylOnCatcherTouchStart(at('t1')); t.mock.timers.tick(339); short.cylOnCatcherTouchEnd(at('t1')); t.mock.timers.tick(500)
  assert.deepEqual(open(short), [true, false], 'a hold of 339 ms')
  const moved = opened(t, 'more')
  moved.cylOnCatcherTouchStart(at('t1')); t.mock.timers.tick(200); moved.cylOnCatcherTouchMove(); t.mock.timers.tick(400); moved.cylOnCatcherTouchEnd(at('t1')); t.mock.timers.tick(500)
  assert.deepEqual(open(moved), [true, false], 'a move')
  const cancelled = opened(t, 'more')
  cancelled.cylOnCatcherTouchStart(at('t1')); t.mock.timers.tick(400); cancelled.cylOnCatcherTouchCancel(); cancelled.cylOnCatcherTouchEnd(at('t1')); t.mock.timers.tick(500)
  assert.deepEqual(open(cancelled), [true, false], 'a cancel')
  const late = opened(t, 'more')
  const before = names(late).length
  late.cylOnCatcherTouchStart(at('t1')); t.mock.timers.tick(400); late.cylOnCatcherTouchEnd(at('t1')); t.mock.timers.tick(60)
  late.cylOnCatcherTap({ type: 'tap', currentTarget: { dataset: { key: 't1' } } })
  assert.deepEqual([open(late), names(late).slice(before)], [[false, false], []], 'the late tap')
})

test('a tap on the catcher still closes the card at once, also with a hold of 339 ms before it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = opened(t, 'more')
  b.cylOnCatcherTouchStart(at('t1')); t.mock.timers.tick(339); b.cylOnCatcherTouchEnd(at('t1'))
  b.cylOnCatcherTap({ type: 'tap' })
  assert.deepEqual(open(b), [false, false])
})

test('the catcher binds the recovery on its touches and keeps catchlongpress', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const catcher = wxml.find(tree, (node) => (node.attrs.class || '').split(/\s+/).includes('cyl-bar-catcher'))
  assert.deepEqual(
    [catcher.attrs.catchtouchstart, catcher.attrs.catchtouchmove, catcher.attrs.catchtouchend, catcher.attrs.catchtouchcancel, catcher.attrs.catchtap, catcher.attrs.catchlongpress],
    ['cylOnCatcherTouchStart', 'cylOnCatcherTouchMove', 'cylOnCatcherTouchEnd', 'cylOnCatcherTouchCancel', 'cylOnCatcherTap', 'cylNoop'],
    'the host\'s own bind:longpress stays suppressed (catchlongpress), the rest feeds the recovery'
  )
})

test('ending the touch (what a route change does) or a detach drops a recovery waiting on the catcher', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cylLoad()
  const b = cylMount(definition, configuration(5, {}), undefined, { defer: true })
  openMore(b)
  b.cylOnCatcherTouchStart(at('t1')); t.mock.timers.tick(400); b.cylOnCatcherTouchEnd(at('t1'))
  b.cylAbortTouch()
  t.mock.timers.tick(200)
  assert.deepEqual(open(b), [true, false], 'a route change')
  const second = cylMount(definition, configuration(5, {}), undefined, { defer: true })
  openMore(second)
  second.cylOnCatcherTouchStart(at('t1')); t.mock.timers.tick(400); second.cylOnCatcherTouchEnd(at('t1'))
  definition.lifetimes.detached.call(second)
  t.mock.timers.tick(200)
  assert.deepEqual(open(second), [true, false], 'a detach')
})

// [EN] The catcher touch belongs to the card it began on: when the bar sees that card close in another way (a resize, the host), the touch and its recovery end
//      with it, so a late lift or a recovery that waited cannot close the card that opens next.
// [CN] 拦截层上的触摸属于它开始时的那张卡片：TabBar 看到该卡片以别的方式关闭（尺寸变化、宿主）时，这次触摸及其补回随之结束，
//      迟到的抬起或仍在等待的补回因此不能关闭随后打开的卡片。
test('a card closed in another way ends the catcher touch: a late lift or a waiting recovery does not close the next card', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const lifted of [false, true]) {
    const b = opened(t, 'more')
    b.cylOnCatcherTouchStart(at('plus'))
    t.mock.timers.tick(400)
    if (lifted) b.cylOnCatcherTouchEnd(at('plus'))
    b.cylCloseMore()
    t.mock.timers.tick(300)
    openMore(b)
    assert.deepEqual(open(b), [true, false], `the next card is open (touch lifted: ${lifted})`)
    if (!lifted) b.cylOnCatcherTouchEnd(at('plus'))
    t.mock.timers.tick(60)
    assert.deepEqual(open(b), [true, false], `the touch of the first card closes nothing (touch lifted: ${lifted})`)
  }
})

// [EN] A real tap on the catcher that still comes after a recovered hold is that touch's own tap and does nothing, also when a card has opened since; a call that is no real tap (another event type, a recovered one) acts.
// [CN] 补回按住之后才到的捕获层真实 tap 是那次触摸自己的 tap，什么也不做，即使其间又打开了新的卡片；不是真实 tap 的调用（其他事件类型、补回的 tap）照常执行。
test('a late real tap on the catcher does not close a card opened since; a call that is no real tap does', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = opened(t, 'more')
  b.cylOnCatcherTouchStart(at('plus')); t.mock.timers.tick(400); b.cylOnCatcherTouchEnd(at('plus')); t.mock.timers.tick(60)
  assert.deepEqual(open(b), [false, false], 'the recovery closed the card')
  openMore(b)
  assert.deepEqual(open(b), [true, false], 'a card opened since')
  b.cylOnCatcherTap({ type: 'longpress' })
  assert.deepEqual(open(b), [false, false], 'an event that is no tap closes the card, the window is not used up')
  openMore(b)
  b.cylOnCatcherTap({ type: 'tap' })
  assert.deepEqual(open(b), [true, false], 'the late real tap of the held touch does nothing')
})
