/**
 * [EN] The tap WeChat swallows, on the card's own controls. A host that binds `bind:longpress` on the bar gets WeChat's native longpress at about 350 ms and no
 *      `tap` after it, from every view under that host, not only the bar's slots: a row, the veil and the Close button held 340 ms or more were lost. They have the
 *      bar's recovery (one mechanism, `src/cyl-utils/cyl_tap_recovery.js`): the touch ends unmoved after at least 340 ms and no tap has come, 60 ms later the control acts
 *      once (a row is chosen, the veil and Close close the card); a real tap in between or after acts once; a move or a cancel recovers nothing; a card that is
 *      fading, and a disabled row, take nothing. A card has no long press, so there is no upper bound: a row held for 800 ms is chosen. Run: `npm test`.
 * [CN] 被微信吞掉的 tap，发生在卡片自己的控件上。宿主在 TabBar 上绑定 `bind:longpress` 时，该宿主之下的每个视图（不只是 TabBar 的槽位）在约 350 ms 时都会收到微信原生的 longpress、之后没有 `tap`：
 *      按住 340 ms 或更久的行、遮罩与 Close 按钮因此失效。它们使用 TabBar 的补回（同一机制，`src/cyl-utils/cyl_tap_recovery.js`）：触摸未移动、按住至少 340 ms 后结束且没有 tap，
 *      60 ms 后该控件只动作一次（行被选择，遮罩与 Close 关闭卡片）；其间或之后真实的 tap 只动作一次；移动或取消不补回任何点击；正在淡出的卡片与禁用的行不接受任何输入。
 *      卡片没有长按，因此没有上限：按住 800 ms 的行同样被选择。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { cardLoad, cardMount, DIR } = require('./helpers/cyl_card_harness')
const wxml = require('./helpers/wxml')

const row = (key, extra) => ({ key, title: `Title ${key}`, image: `${key}.png`, kind: 'normal', enabled: true, accessibilityLabel: `Title ${key}`, ...extra })
const mount = (items = [row('a'), row('b'), row('off', { enabled: false })]) => cardMount(cardLoad(), {
  open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
  metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
  items,
})
const names = (card) => card.events.map((event) => `${event.name}${event.detail && event.detail.key ? `:${event.detail.key}` : ''}`)
const start = (card, key) => card.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const end = (card, key) => card.cylOnTouchEnd({ currentTarget: { dataset: { key } } })
const hold = (t, card, key, ms) => { start(card, key); t.mock.timers.tick(ms); end(card, key) }
const realTap = (card, key, handler) => card[handler]({ type: 'tap', currentTarget: { dataset: { key } } })

test('a row held 400 ms with no tap from WeChat is chosen once, 60 ms after the touch ends', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const card = mount()
  hold(t, card, 'a', 400)
  assert.deepEqual(names(card), [], 'not before the 60 ms')
  t.mock.timers.tick(59)
  assert.deepEqual(names(card), [])
  t.mock.timers.tick(1)
  assert.deepEqual(names(card), ['choose:a'])
  t.mock.timers.tick(2000)
  assert.deepEqual(names(card), ['choose:a'], 'once')
})

test('the lower bound is 340 ms; a card has no upper bound', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const [ms, expected] of [[100, []], [339, []], [340, ['choose:a']], [499, ['choose:a']], [800, ['choose:a']], [5000, ['choose:a']]]) {
    const card = mount()
    hold(t, card, 'a', ms)
    t.mock.timers.tick(200)
    assert.deepEqual(names(card), expected, `a hold of ${ms} ms`)
  }
})

test('the veil and the Close button act the same: they close the card once', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  for (const key of ['veil', 'close']) {
    const card = mount()
    hold(t, card, key, 400)
    t.mock.timers.tick(200)
    assert.deepEqual(names(card), ['close'], key)
  }
})

test('a real tap in the 60 ms acts once, and a real tap after the recovery acts no second time', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const early = mount()
  hold(t, early, 'a', 400)
  t.mock.timers.tick(10)
  realTap(early, 'a', 'cylOnRow')
  t.mock.timers.tick(500)
  assert.deepEqual(names(early), ['choose:a'])
  const late = mount()
  hold(t, late, 'a', 400)
  t.mock.timers.tick(60)
  t.mock.timers.tick(200)
  realTap(late, 'a', 'cylOnRow')
  assert.deepEqual(names(late), ['choose:a'], 'the tap that came late is a no-op')
})

test('a move or a cancel recovers nothing; a disabled row and a fading card take nothing', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const moved = mount()
  start(moved, 'a')
  t.mock.timers.tick(200)
  moved.cylOnTouchMove()
  t.mock.timers.tick(200)
  end(moved, 'a')
  t.mock.timers.tick(200)
  assert.deepEqual(names(moved), [], 'a move')
  const cancelled = mount()
  start(cancelled, 'a')
  t.mock.timers.tick(400)
  cancelled.cylOnTouchCancel()
  end(cancelled, 'a')
  t.mock.timers.tick(200)
  assert.deepEqual(names(cancelled), [], 'a cancel')
  const disabled = mount()
  hold(t, disabled, 'off', 400)
  t.mock.timers.tick(200)
  assert.deepEqual(names(disabled), [], 'a disabled row')
  const fading = mount()
  hold(t, fading, 'a', 400)
  fading.setData({ open: false })
  t.mock.timers.tick(200)
  assert.deepEqual(names(fading).filter((name) => name.startsWith('choose')), [], 'a card that is closing')
})

test('a new touch on another control acts on the pending recovery first', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const card = mount()
  hold(t, card, 'a', 400)
  t.mock.timers.tick(20)
  start(card, 'b')
  assert.deepEqual(names(card), ['choose:a'])
})

test('the template: rows, veil and Close bind the touch events with their key', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const find = (predicate) => wxml.find(tree, predicate)
  const nodes = {
    row: find((node) => node.attrs['wx:for'] === '{{rows}}'),
    veil: find((node) => /(^|\s)cyl-card-veil(\s|$)/.test(node.attrs.class || '')),
    close: find((node) => /(^|\s)cyl-card-close(\s|$)/.test(node.attrs.class || '')),
  }
  Object.entries(nodes).forEach(([name, node]) => {
    assert.ok(node, name)
    assert.equal(node.attrs.bindtouchstart, 'cylOnTouchStart', name)
    assert.equal(node.attrs.bindtouchend, 'cylOnTouchEnd', name)
    assert.equal(node.attrs.bindtouchcancel, 'cylOnTouchCancel', name)
    assert.ok(node.attrs.bindtouchmove === 'cylOnTouchMove' || node.attrs.catchtouchmove === 'cylOnTouchMove', `${name} move`)
  })
  assert.equal(nodes.row.attrs['data-key'], '{{item.key}}')
  assert.equal(nodes.veil.attrs['data-key'], 'veil')
  assert.equal(nodes.close.attrs['data-key'], 'close')
  assert.equal(nodes.veil.attrs.catchtouchmove, 'cylOnTouchMove', 'the veil still keeps the page behind from scrolling')
})

test('one mechanism: the bar and the card use the same module', () => {
  const source = (file) => fs.readFileSync(path.join(__dirname, '..', 'src', file), 'utf8')
  assert.match(source('cyl-tab-bar/index.js'), /require\('\.\.\/cyl-utils\/cyl_tap_recovery'\)/)
  assert.match(source('cyl-tab-card/index.js'), /require\('\.\.\/cyl-utils\/cyl_tap_recovery'\)/)
  assert.equal(typeof require('../src/cyl-utils/cyl_tap_recovery').CylTapRecovery, 'function')
})
