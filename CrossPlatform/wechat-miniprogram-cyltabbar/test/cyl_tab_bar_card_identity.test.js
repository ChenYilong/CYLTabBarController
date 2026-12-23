/**
 * [EN] What the card and the bar tell apart. More is found by the key the bar gave it, never by a literal: a tab whose identifier is `cyl-more`
 *      is an ordinary tab (tap, long press). A folded tab is checked by its key, so tabs with duplicate or missing identifiers are told apart too.
 *      The flag of a finished long press is cleared where it must be: by a touchcancel and by a row choice (a tap with no touchstart before it: a
 *      screen reader, a call). The Home demo's "Index without the PlusButton" row goes through the helper that knows the folded tabs (the page is
 *      wired to utils/cyl_next_tab.js, which the other tests exercise alone). Run: `npm test`.
 * [CN] 卡片与 TabBar 区分的内容。More 由 TabBar 给它的 key 识别，绝不是字面量：标识为 `cyl-more` 的 Tab 是普通 Tab（点击、长按）。折叠的 Tab 按 key 勾选，因此标识重复或缺失的
 *      Tab 也能区分。已完成长按的标记在该清除的地方清除：touchcancel 与选择某一行（之前没有 touchstart 的 tap：读屏、程序调用）。首页演示的「不含 PlusButton 的序号」行
 *      经由了解折叠 Tab 的辅助函数（页面接到 utils/cyl_next_tab.js，其他测试单独验证后者）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey, choose, bar, cardTap } = require('./helpers/cyl_bar_harness')

const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const names = (b) => b.events.map((event) => event.name)

test('a tab whose identifier is cyl-more is a tab: it is tapped and long pressed, More is the slot the bar made', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const config = { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 1 ? { CYLTabBarItemIdentifier: 'cyl-more' } : {})) }
  const b = cylMount(cylLoad(), config)
  assert.notEqual(moreKey(b), 'cyl-more')
  tap(b, 'cyl-more')
  assert.deepEqual([names(b), b.data.cylMoreOpen, b.data.selectedIdentifier], [['select'], false, 'cyl-more'])
  b.events.length = 0
  press(b, 'cyl-more')
  t.mock.timers.tick(500)
  assert.deepEqual(names(b), ['longpress'])
  assert.equal(b.events[0].detail.identifier, 'cyl-more')
  assert.equal(b.events[0].detail.isMore, undefined, 'it is no More')
  b.cylOnTouchEnd()
  b.events.length = 0
  press(b, moreKey(b))
  t.mock.timers.tick(500)
  b.cylOnTouchEnd()
  b.flushQueries && b.flushQueries()
  assert.deepEqual([b.data.cylMoreOpen, names(b)], [true, ['longpress']], 'and the real More still opens its card on a long press')
  assert.equal(b.events[0].detail.isMore, true)
})

test('folded tabs with duplicate or missing identifiers: the chosen row is the one checked, and More looks selected', () => {
  for (const identifier of [undefined, 'dup']) {
    const config = { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, () => ({ CYLTabBarItemIdentifier: identifier })) }
    const b = cylMount(cylLoad(), config)
    cardTap(b)
    const [first, second] = b.data.cylMoreRows
    assert.notEqual(first.key, second.key)
    choose(b, second.key)
    assert.deepEqual(b.data.cylMoreRows.map((row) => row.checked), [false, true], String(identifier))
    assert.equal(b.data.cylSlots.find((slot) => slot.isMore).looksSelected, true)
  }
})

test('a touchcancel clears the flag of a long press: the next tap is a tap', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = bar(5, {})
  press(b, 't0')
  t.mock.timers.tick(500)
  assert.equal(b.cylLongPressed, true)
  b.cylOnTouchCancel()
  assert.equal(b.cylLongPressed, false)
  tap(b, 't1')
  assert.deepEqual(names(b), ['longpress', 'select'])
})

test('a row chosen with no touchstart before it is not swallowed by the flag of an earlier long press', () => {
  const b = bar(5, {})
  cardTap(b)
  b.cylLongPressed = true
  choose(b, 't3')
  assert.equal(b.cylLongPressed, false)
  assert.deepEqual(names(b), ['select'])
  assert.equal(b.data.selectedIdentifier, 't3')
})

test('the Home demo page takes the next tab and the selection row from utils/cyl_next_tab.js', () => {
  const page = fs.readFileSync(path.join(__dirname, '..', 'example', 'miniprogram', 'pages', 'home', 'index.js'), 'utf8').replace(/\r\n/g, '\n')
  assert.match(page, /const \{ cylNextTabKey, cylDemoSelection \} = require\('\.\.\/\.\.\/utils\/cyl_next_tab'\);/)
  assert.match(page, /selectedIndex: \(\) => \{\n\s+const bar = this\.cyl_tabBar\(\);\n\s+if \(!bar\) \{\n\s+return;\n\s+\}\n\s+bar\.cylOnTap\(\{ currentTarget: \{ dataset: \{ key: cylNextTabKey\(bar\.data\.cylSlots\) \} \} \}\);/,
    'the row taps the key the helper names (a walk over the slots lands on More)')
  assert.match(page, /const selection = cylDemoSelection\(slots, bar \? bar\.data\.selectedIndex : -1\);/, 'the row shows the bar\'s own selectedIndex and the helper\'s title')
})
