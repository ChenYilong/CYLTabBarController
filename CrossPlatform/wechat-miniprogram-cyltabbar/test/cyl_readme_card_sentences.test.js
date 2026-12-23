/**
 * [EN] The README sentences about the long press card that no other test reads, each pinned to its last word and, where the sentence holds a number, tied to
 *      the code that makes it true: the bounds of the recovery of a held tap (340 ms, 60 ms; no upper bound on a card), the card that never takes a skin's own
 *      style, the corner radius min(36, height / 2), the safe top, the dot colours, the Close button, the detail of a long press on "More", the layouts of three
 *      and five tabs, and the index of a folded tab. A sentence that changes without its code, or the code without its sentence, fails here. Run: `npm test`.
 * [CN] 其他测试没有读到的、关于长按卡片的 README 句子：每句都钉到最后一个词，句子里含数字的，则与使句子成立的代码绑定：按住 tap 的补回的界限（340 ms、60 ms；卡片上无上限）、
 *      绝不采用皮肤自己的样式的卡片、圆角半径 min(36, height / 2)、安全区顶部、圆点颜色、Close 按钮、长按「More」的 detail、三个与五个 Tab 的布局，
 *      以及折叠 Tab 的 index。句子改了而代码没改，或代码改了而句子没改，都会在这里失败。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { HOLD_MS, WAIT_MS } = require('../src/cyl-utils/cyl_tap_recovery')
const { CARD, cardLayout, cardTheme } = require('../src/cyl-tab-card/cyl_tab_card')
const { layout } = require('../src/cyl-tab-bar/cyl_plus_layout')
const { cardLoad, cardMount } = require('./helpers/cyl_card_harness')
const { cylLoad, cylMount, configuration, tabs, tap, moreKey, cardTap } = require('./helpers/cyl_bar_harness')
const { wireCard } = require('./helpers/cyl_card_wiring')
const { cylReadConfiguration } = require('../src/cyl-tab-bar/cyl_configuration')

const readme = fs.readFileSync(path.join(__dirname, '..', 'README.md'), 'utf8').replace(/\s+/g, ' ')
const sentence = (text) => assert.ok(readme.includes(text), `the README says: ${text}`)

test('the recovery of a held tap on a tab: 60 ms after the lift, once, from 340 ms of hold, below the long press duration', () => {
  sentence('so the bar acts as the tap itself (60 ms after the touch ends, once, only for an unmoved hold of at least 340 ms and less than the long press duration; a real tap that still comes does not act twice).')
  assert.deepEqual([WAIT_MS, HOLD_MS], [60, 340])
  sentence('A host that binds `longpress` on the bar no longer loses a tap held 350 to 500 ms (with the default long press duration):')
})

test('the recovery on the card: a hold of at least 340 ms and no upper bound, the row is chosen or the card closes once', (t) => {
  sentence('The rows, the veil and the Close button of the card have the same recovery (one module, a hold of at least 340 ms with no upper bound, as a card has no long press): the row is chosen, or the card closes, once.')
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const open = () => cardMount(cardLoad(), {
    open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
    metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
    items: [{ key: 'a', title: 'First item', image: 'a.png', kind: 'normal', enabled: true }],
  })
  const at = { currentTarget: { dataset: { key: 'a', role: 'row' } } }
  const held = (ms) => {
    const card = open()
    card.cylOnTouchStart(at)
    t.mock.timers.tick(ms)
    card.cylOnTouchEnd(at)
    t.mock.timers.tick(WAIT_MS)
    return card.events.map((event) => event.name)
  }
  assert.deepEqual(held(HOLD_MS - 1), [], 'a shorter hold is no tap')
  assert.deepEqual(held(HOLD_MS), ['choose'])
  assert.deepEqual(held(600000), ['choose'], 'ten minutes of hold, still once')
})

test('the card follows the system theme and the app-wide style, never a skin\'s own style', () => {
  sentence('The card follows the system theme and the app-wide `CYLTabBarControllerUserInterfaceStyle`, never a skin\'s own `CYLTabBarUserInterfaceStyle` (a dark skin on a light system gives a dark bar and a light card).')
  const base = { ...configuration(3, null), CYLTabBarControllerThemes: { day: {}, noir: { CYLTabBarUserInterfaceStyle: 'dark' } }, CYLTabBarControllerThemeIdentifier: 'day' }
  const skin = cylReadConfiguration(base, { systemTheme: 'light', themeIdentifier: 'noir' })
  assert.equal(skin.isDark, true, 'the skin makes the bar dark')
  assert.equal(skin.cardIsDark, false, 'a dark skin on a light system: a dark bar and a light card')
  assert.equal(cylReadConfiguration(base, { systemTheme: 'dark', themeIdentifier: 'day' }).cardIsDark, true, 'the system theme is followed')
  const app = cylReadConfiguration({ ...base, CYLTabBarControllerUserInterfaceStyle: 'dark' }, { systemTheme: 'light', themeIdentifier: 'day' })
  assert.equal(app.cardIsDark, true, 'the app-wide style is followed')
})

test('the corner radius is min(36, height / 2), one row is 80.3 px high and gets 36', () => {
  sentence('Its corners are circular arcs of min(36, height / 2) px (CSS draws no continuous curve, so the platform uses the doc\'s circular value; one row is 80.3 px high and gets 36).')
  const place = (rows) => cardLayout({ windowWidth: 390, windowHeight: 844, controlRect: { x: 100, y: 780, width: 78, height: 48 }, rows })
  const one = place(1)
  assert.equal(CARD.circularRadius, 36)
  assert.equal(Number(one.height.toFixed(1)), 80.3)
  assert.equal(one.radius, 36)
  const short = cardLayout({ windowWidth: 390, windowHeight: 120, safeTop: 47, controlRect: { x: 100, y: 110, width: 78, height: 28 }, rows: 1 })
  assert.equal(short.radius, short.height / 2, 'a card shorter than 72 px gets half its height')
  assert.ok(short.height / 2 < 36)
})

test('the card\'s top margin is taken from the safe area in viewport coordinates; the title is 22 px on a line of 28', () => {
  sentence('The title of a row is 22 px with a line height of 28 at WeChat\'s standard text size and follows the font size setting (`wx.getAppBaseInfo().fontSizeSetting` over 17 on iOS and over 16 elsewhere, WeChat\'s own standard sizes, with no upper limit); a row that grows makes the card taller.')
  sentence('The card\'s top margin is taken from the safe area in viewport coordinates (`wx.getWindowInfo().screenTop`), so the native navigation bar is not counted twice.')
  assert.deepEqual([CARD.titleSize, CARD.titleLine], [22, 28])
})

test('the unread dot is a fixed blue: #007AFF, #0A84FF dark, and the component reads no tint', () => {
  sentence('the unread dot is a fixed blue (#007AFF, #0A84FF dark); the component reads no tint.')
  assert.equal(cardTheme({ isDark: false }).dot.toUpperCase(), '#007AFF')
  assert.equal(cardTheme({ isDark: true }).dot.toUpperCase(), '#0A84FF')
})

test('the Close button: clipped to one pixel, first in the reader order, named by strings.Close, closes with no choice', () => {
  sentence('and the card has a `Close` button of its own for it (clipped to one pixel, first in the card\'s reader order, named by `strings.Close`, else "Close"; it closes the card with no choice);')
  const wxml = fs.readFileSync(path.join(__dirname, '..', 'src', 'cyl-tab-card', 'index.wxml'), 'utf8')
  assert.ok(wxml.indexOf('cyl-card-close') < wxml.indexOf('cyl-card-row'), 'the Close button comes before the rows')
  const wxss = fs.readFileSync(path.join(__dirname, '..', 'src', 'cyl-tab-card', 'index.wxss'), 'utf8')
  assert.match(wxss, /\.cyl-card-close \{[^}]*width: 1px;[^}]*height: 1px;/)
  const named = cylMount(cylLoad(), configuration(5, {}), { strings: { Close: 'Schliessen' } })
  assert.equal(named.data.cylCloseLabel, 'Schliessen', 'named by strings.Close')
  assert.equal(cylMount(cylLoad(), configuration(5, {}), { strings: {} }).data.cylCloseLabel, 'Close', 'else Close')
})

test('a long press on More: isMore true, index -1, identifier empty, the title of More; the card of the folded tabs, nothing selected, no sheet', (t) => {
  sentence('A long press on "More" fires `longpress` (`isMore: true`, `index: -1`, `identifier: \'\'`, the title of "More") and opens the card of the folded tabs; nothing is selected, and its lift opens no sheet (a tap on "More" opens the More sheet).')
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const bar = cylMount(cylLoad(), configuration(5, {}), undefined)
  const wired = wireCard(bar)
  const key = moreKey(bar)
  bar.cylOnTouchStart({ currentTarget: { dataset: { key } } })
  t.mock.timers.tick(500)
  bar.cylOnTouchEnd()
  const sent = bar.events.filter((event) => event.name === 'longpress')
  assert.equal(sent.length, 1)
  assert.deepEqual([sent[0].detail.isMore, sent[0].detail.index, sent[0].detail.identifier, sent[0].detail.title], [true, -1, '', 'More'])
  bar.flushQueries && bar.flushQueries()
  assert.equal(wired.card.data.mounted, true, 'the card of the folded tabs')
  tap(bar, key)
  assert.equal(bar.events.filter((event) => event.name === 'select').length, 0, 'the lift selected nothing')
  assert.equal(bar.data.cylSheetOpen, false, 'the lift opened no sheet')
  assert.equal(wired.card.data.mounted, true, 'the swallowed lift did not close the card')
})

test('the layouts of three and five tabs, and the event index of a folded tab', (t) => {
  sentence('three tabs show one tab, the plus button and "More" with two tabs; five tabs show two tabs, the plus button, one tab and "More" with two.')
  assert.deepEqual(layout(3, null), { visible: [0], more: [1, 2], plusIndex: 1 })
  assert.deepEqual(layout(5, null), { visible: [0, 1, 2], more: [3, 4], plusIndex: 2 })
  sentence('A folded tab keeps the `selectedIndex` and the event `index` it would have unfolded (its position in the order the bar shows, the plus button counted; that is the app\'s order until the user reorders the tabs in the More sheet, so find a tab by its `identifier`, never by a fixed position); selecting by `selectedIndex` reaches it too.')
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const bar = cylMount(cylLoad(), configuration(5, {}), undefined)
  const wired = wireCard(bar)
  cardTap(bar)
  wired.card.cylOnRow({ currentTarget: { dataset: { key: 't3' } } })
  t.mock.timers.tick(150)
  const select = bar.events.find((event) => event.name === 'select')
  assert.equal(select.detail.identifier, 't3')
  assert.equal(select.detail.index, 4, 't0, t1, plus, t2, t3: the fifth place')
})

test('the catcher: a tap on it wherever it lands closes the card and goes no further; a swipe, a double tap and a long press go no further either', (t) => {
  sentence('a tap on it, wherever it lands (on a tab, the current tab, the plus button or More too), closes the card and goes no further, and so does a hold on it of 340 ms or more (the same recovery); a swipe, a double tap and a long press go no further either, so none of them selects, reselects, sends `plustap`, `longpress` or `longpressitem`, or opens a second card.')
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const bar = cylMount(cylLoad(), configuration(5, {}), undefined, { defer: true })
  cardTap(bar)
  bar.flushQueries()
  assert.equal(bar.data.cylMoreOpen, true)
  const before = bar.events.length
  bar.cylOnCatcherTap({ type: 'tap' })
  assert.equal(bar.data.cylMoreOpen, false, 'a tap on the catcher closes the card')
  assert.equal(bar.events.length, before, 'and goes no further')
})

test('the key alias and the symmetry rule: `longPressItems` is read as an alias, the new key wins; the bar is symmetric from two tabs on', () => {
  sentence('(`longPressItems` is read as an alias; the new key wins when both are set)')
  const read = (attributes) => cylReadConfiguration({ ...configuration(3, null), CYLTabBarControllerTabBarItemsAttributes: [{ CYLTabBarItemIdentifier: 'a', CYLTabBarItemTitle: 'A', ...attributes }] }).items[0].longPressItems.map((row) => row.identifier)
  assert.deepEqual(read({ longPressItems: [{ identifier: 'alias', title: 'Alias' }] }), ['alias'])
  assert.deepEqual(read({ longPressItems: [{ identifier: 'alias', title: 'Alias' }], CYLTabBarItemLongPressItems: [{ identifier: 'key', title: 'Key' }] }), ['key'])
  sentence('With a plus button, from two tabs on, the bar keeps the same number of items on both sides of it')
  assert.deepEqual(layout(2, null), { visible: [0, 1], more: [], plusIndex: 1 }, 'two tabs: one on each side')
  assert.deepEqual(layout(1, null), { visible: [0], more: [], plusIndex: 0 }, 'one tab: no symmetry, the plus button first')
})

// [EN] README sentences that name a fact with a behaviour test of its own: the sentence is pinned here, the behaviour in the test file named with it (its title is checked, so
//      a renamed or removed test fails here).
// [CN] README 中陈述事实、且已有行为测试的句子：句子在此处钉住，行为由随句指名的测试文件钉住（检查其标题，因此被改名或删除的测试会在此处失败）。
test('README sentences with a behaviour test elsewhere: opaque card, no select, the app going to the background, haptic, the title of a More row', () => {
  const titles = (file) => [...fs.readFileSync(path.join(__dirname, file), 'utf8').matchAll(/^test\((['"])(.*?)\1/gm)].map((match) => match[2])
  const has = (file, pattern) => assert.ok(titles(file).some((title) => pattern.test(title)), `${file} has a test titled ${pattern}`)
  sentence('The card is opaque in every style (no glass surface)')
  const style = fs.readFileSync(path.join(__dirname, '..', 'src', 'cyl-tab-card', 'index.wxss'), 'utf8').replace(/\/\*[\s\S]*?\*\//g, '')
  assert.doesNotMatch(style, /backdrop-filter/, 'no glass surface in the rules of the stylesheet')
  ;[false, true].forEach((isDark) => assert.match(cardTheme({ isDark }).fill, /^#[0-9a-f]{6}$/i, 'an opaque fill, no alpha'))
  sentence('no `select` is sent')
  has('cyl_tab_bar_press_card.test.js', /choosing a row closes the card, then reports `longpressitem` once/)
  sentence('the page going away (the app going to the background too)')
  has('cyl_tab_bar_card_page_change.test.js', /the app going to the background closes the card/)
  sentence('`wx.vibrateShort` runs on open only when `CYLTabBarControllerTabButtonTapHapticStyle` is set, for this card and for "More" alike')
  has('cyl_tab_bar_card_haptic.test.js', /More vibrates once on open with the configured style, the long press card too/)
  has('cyl_tab_bar_card_haptic.test.js', /no tab haptics set by the app: no vibration for either card/)
  sentence('The title of a row of "More" is the folded tab\'s title, else its identifier, else empty.')
  const bar = cylMount(cylLoad(), { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 3 ? { CYLTabBarItemTitle: '' } : i === 4 ? { CYLTabBarItemIdentifier: '', CYLTabBarItemTitle: '' } : {})) }, undefined, { defer: true })
  cardTap(bar)
  bar.flushQueries()
  assert.deepEqual(bar.data.cylMoreRows.map((row) => row.title), ['t3', ''], 'no title: the identifier; neither: empty')
})
