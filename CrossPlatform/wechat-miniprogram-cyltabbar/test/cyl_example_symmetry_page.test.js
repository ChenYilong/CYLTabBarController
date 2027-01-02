/**
 * [EN] The example's symmetry demo page (`pages/symmetry`, docs/PlusButton-Symmetry.md, "A demo page per platform, not on the first tab"): its own
 *      cyl-tab-bar driven by `setData`, with controls for the number of tabs, the requested index of the plus button (first, middle, last), symmetry on and
 *      off, and the plus button with and without a page. The data functions (`utils/cyl_symmetry_demo.js`) build the configuration, with the demo rows of the
 *      doc (tab 1 one row; tab 2 two rows, one with a dot; tab 3 five rows, one without an icon and a create row; the plus button two rows) and generic titles
 *      only. The page is reached from Me, listed in app.json, has its strings in every table, and the wiring table of the example bars knows its bar. Run: `npm test`.
 * [CN] 示例的对称演示页（`pages/symmetry`，docs/PlusButton-Symmetry.md「每个平台一个演示页，不放在第一个 Tab 上」）：自己的 cyl-tab-bar，由 `setData` 驱动，带有
 *      Tab 数量、PlusButton 请求的位置（第一、中间、最后）、对称开与关、PlusButton 有无页面的控件。数据函数（`utils/cyl_symmetry_demo.js`）构建配置，
 *      行为文档中的演示行（Tab 1 一行；Tab 2 两行、其中一行有圆点；Tab 3 五行、一行没有图标、一行 create；PlusButton 两行），标题只用通用的。页面从「我的」进入，
 *      列在 app.json 中，在每张字符串表中都有文字，示例 TabBar 的接线表认识它的 TabBar。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const { sheetStringsModule } = require('./helpers/cyl_sheet_strings')

const wxml = require('./helpers/wxml')

const EXAMPLE = path.join(__dirname, '..', 'example', 'miniprogram')
const read = (file) => fs.readFileSync(path.join(EXAMPLE, file), 'utf8')
const demo = () => require('../example/miniprogram/utils/cyl_symmetry_demo')

const TITLES = ['Row 1', 'Row 2', 'Row 3', 'Row 4', 'New item']

function loadPage(options = {}) {
  const wx = { toasts: [], titles: [], showToast(options) { wx.toasts.push(options) }, setNavigationBarTitle(options) { wx.titles.push(options.title) } }
  global.wx = wx
  let definition
  global.Page = (value) => { definition = value }
  const stubs = {
    // [EN] `t` marks every word it translates, so a key the page never asks for shows as a blank. [CN] `t` 给翻译的每个词加标记，页面没有请求的键因此显示为空白。
    '../../utils/cyl_demo_localization': { t: (key) => `t:${key}`, cylConfigurationTable: () => ({ Back: 'table:Back' }), cylIsRightToLeft: () => Boolean(options.rtl) },
    '../../utils/cyl_sheet_strings': sheetStringsModule((key) => `t:${key}`),
    '../../utils/cyl_symmetry_demo': demo(),
    '../../shared/symbols': {},
  }
  const module = { exports: {} }
  new Function('require', 'module', 'exports', read('pages/symmetry/index.js'))((name) => stubs[name], module, module.exports)
  delete global.Page
  const page = { ...definition, data: JSON.parse(JSON.stringify(definition.data)), setData(patch, done) { Object.assign(this.data, patch); if (done) done() } }
  return { page, wx }
}

test('the plus index follows the requested place: first, middle (floor of N / 2), last', () => {
  const { cylSymmetryPlusIndex } = demo()
  assert.deepEqual([0, 1, 2, 3, 4, 5, 6, 7, 8].map((tabs) => cylSymmetryPlusIndex('first', tabs)), [0, 0, 0, 0, 0, 0, 0, 0, 0])
  assert.deepEqual([0, 1, 2, 3, 4, 5, 6, 7, 8].map((tabs) => cylSymmetryPlusIndex('middle', tabs)), [0, 0, 1, 1, 2, 2, 3, 3, 4])
  assert.deepEqual([0, 1, 2, 3, 4, 5, 6, 7, 8].map((tabs) => cylSymmetryPlusIndex('last', tabs)), [0, 1, 2, 3, 4, 5, 6, 7, 8])
})

test('the configuration has N tabs, the plus button at the requested index, and the two switches', () => {
  const { cylSymmetryConfiguration } = demo()
  const configuration = cylSymmetryConfiguration({ tabs: 7, plusPosition: 'last', symmetry: false, plusHasPage: false })
  const items = configuration.CYLTabBarControllerTabBarItemsAttributes
  assert.deepEqual(items.map((item) => item.CYLTabBarItemIdentifier), ['tab1', 'tab2', 'tab3', 'tab4', 'tab5', 'tab6', 'tab7'])
  items.forEach((item) => {
    assert.ok(item.CYLTabBarItemTitle && item.CYLTabBarItemImage.startsWith('system:') && item.CYLTabBarItemSelectedImage.startsWith('system:'))
  })
  const plus = configuration.CYLTabBarControllerPlusButton
  assert.equal(plus.CYLPlusButtonIndexInTabBar, 7)
  assert.equal(plus.CYLPlusButtonKeepsItemsSymmetric, false)
  assert.equal('CYLTabBarItemPageIdentifier' in plus, false, 'a plus button without a page')
  const withPage = cylSymmetryConfiguration({ tabs: 7, plusPosition: 'first', symmetry: true, plusHasPage: true }).CYLTabBarControllerPlusButton
  assert.equal(withPage.CYLPlusButtonIndexInTabBar, 0)
  assert.equal(withPage.CYLPlusButtonKeepsItemsSymmetric, true)
  assert.ok(withPage.CYLTabBarItemPageIdentifier, 'a plus button with a page')
  assert.equal(cylSymmetryConfiguration({ tabs: 0, plusPosition: 'middle', symmetry: true, plusHasPage: true }).CYLTabBarControllerTabBarItemsAttributes.length, 0)
})

test('the demo rows of the doc, with generic titles only', () => {
  const { cylSymmetryConfiguration } = demo()
  const configuration = cylSymmetryConfiguration({ tabs: 5, plusPosition: 'middle', symmetry: true, plusHasPage: true })
  const rows = (item) => item.CYLTabBarItemLongPressItems || []
  const [tab1, tab2, tab3, tab4] = configuration.CYLTabBarControllerTabBarItemsAttributes
  assert.deepEqual(rows(tab1).map((row) => row.title), ['Row 1'])
  assert.deepEqual(rows(tab2).map((row) => row.title), ['Row 1', 'Row 2'])
  assert.deepEqual(rows(tab2).map((row) => Boolean(row.showsUnreadDot)), [true, false], 'one row with a dot')
  assert.deepEqual(rows(tab3).map((row) => row.title), TITLES)
  assert.deepEqual(rows(tab3).map((row) => row.identifier), ['row1', 'row2', 'row3', 'row4', 'create'], 'the identifiers of the doc')
  assert.deepEqual(rows(tab3).map((row) => Boolean(row.image)), [true, false, true, true, false], 'row2 has no icon (the create row has none either)')
  assert.deepEqual(rows(tab3).map((row) => Boolean(row.showsUnreadDot)), [false, false, true, false, false], 'row3 has the dot')
  assert.deepEqual(rows(tab1).map((row) => row.identifier), ['row1'])
  assert.deepEqual(rows(tab2).map((row) => row.identifier), ['row1', 'row2'])
  assert.deepEqual(rows(tab3).map((row) => row.kind === 'create'), [false, false, false, false, true], 'one create row, the last')
  assert.deepEqual(rows(tab4), [], 'the other tabs have no rows')
  assert.deepEqual(rows(configuration.CYLTabBarControllerPlusButton).map((row) => [row.title, row.kind === 'create']), [['Row 1', false], ['New item', true]], 'the plus button: one row and the create row, as on Home')
  assert.deepEqual(rows(configuration.CYLTabBarControllerPlusButton).map((row) => row.identifier), ['row1', 'create'])
  const all = [tab1, tab2, tab3].flatMap(rows).concat(rows(configuration.CYLTabBarControllerPlusButton))
  all.forEach((row) => {
    assert.ok(row.identifier, 'a row needs an identifier')
    assert.ok(TITLES.includes(row.title), row.title)
  })
  const ids = rows(tab3).map((row) => row.identifier)
  assert.equal(new Set(ids).size, ids.length, 'identifiers of one card differ')
})

test('the page: defaults, and every control rebuilds the configuration', () => {
  const { page } = loadPage()
  page.onLoad()
  assert.equal(page.data.tabs, 5)
  assert.equal(page.data.plusPosition, 'middle')
  assert.equal(page.data.symmetry, true)
  assert.equal(page.data.plusHasPage, true)
  assert.equal(page.data.configuration.CYLTabBarControllerTabBarItemsAttributes.length, 5)
  page.cylSetTabs({ currentTarget: { dataset: { value: 7 } } })
  assert.equal(page.data.configuration.CYLTabBarControllerTabBarItemsAttributes.length, 7)
  page.cylSetPlus({ currentTarget: { dataset: { value: 'last' } } })
  assert.equal(page.data.configuration.CYLTabBarControllerPlusButton.CYLPlusButtonIndexInTabBar, 7)
  page.cylToggleSymmetry({ detail: { value: false } })
  assert.equal(page.data.configuration.CYLTabBarControllerPlusButton.CYLPlusButtonKeepsItemsSymmetric, false)
  page.cylTogglePage({ detail: { value: false } })
  assert.equal('CYLTabBarItemPageIdentifier' in page.data.configuration.CYLTabBarControllerPlusButton, false)
})

test('the page has its own selection: a folded tab chosen from More is selected here, the plus button shows its title', () => {
  const { page, wx } = loadPage()
  page.onLoad()
  assert.equal(page.data.selected, 'tab1')
  page.cylOnSelect({ detail: { identifier: 'tab5', isPlusButton: false } })
  assert.equal(page.data.selected, 'tab5')
  page.cylOnSelect({ detail: { identifier: 'plus', isPlusButton: true } })
  assert.equal(page.data.selected, 'tab5', 'the plus button keeps the selection')
  assert.equal(wx.toasts.length, 1)
  page.cylSetTabs({ currentTarget: { dataset: { value: 6 } } })
  assert.equal(page.data.selected, 'tab5', 'a selection that still exists stays')
  page.cylSetTabs({ currentTarget: { dataset: { value: 3 } } })
  assert.equal(page.data.selected, 'tab1', 'a selection that is gone goes back to the first tab')
  page.cylOnLongPressItem({ detail: { itemIdentifier: 'row1', title: 'Row 1' } })
  assert.equal(wx.toasts.length, 2)
})

test('the template: the bar, its events, the controls; reached from Me; listed; strings in every table', () => {
  const tree = wxml.parse(read('pages/symmetry/index.wxml'))
  const bar = wxml.find(tree, (node) => node.tag === 'cyl-tab-bar' && node.attrs.id === 'cyl-symmetry-tab-bar')
  assert.ok(bar, 'the page has its own cyl-tab-bar')
  assert.equal(bar.attrs['bind:select'], 'cylOnSelect')
  assert.equal(bar.attrs['bind:plustap'], 'cylOnPlusTap')
  assert.equal(bar.attrs['bind:longpressitem'], 'cylOnLongPressItem')
  assert.equal(bar.attrs['bind:reselect'], 'cylOnSelect', 'the second tap on the plus button is a reselect, and answers too')
  assert.equal(bar.attrs.strings, '{{strings}}', 'the bar has its own words')
  assert.equal(bar.attrs.configuration, '{{configuration}}')
  assert.equal(bar.attrs['selected-identifier'], '{{selected}}')
  for (const handler of ['cylSetTabs', 'cylSetPlus', 'cylToggleSymmetry', 'cylTogglePage']) {
    assert.ok(wxml.find(tree, (node) => Object.values(node.attrs).includes(handler)), `a control binds ${handler}`)
  }
  assert.ok(JSON.parse(read('app.json')).pages.includes('pages/symmetry/index'))
  assert.match(read('pages/me/index.js'), /cyl_openSymmetry\(\) \{\s*wx\.navigateTo\(\{ url: '\/pages\/symmetry\/index' \}\);/)
  assert.ok(wxml.find(wxml.parse(read('pages/me/index.wxml')), (node) => node.attrs.bindtap === 'cyl_openSymmetry'), 'a row on Me opens it')
  const strings = require('../example/miniprogram/utils/cyl_demo_strings')
  const keys = [...new Set([...read('pages/symmetry/index.wxml').matchAll(/texts\['([^']+)'\]/g)].map((match) => match[1]))]
  assert.ok(keys.length >= 6, 'the page reads its labels from texts')
  keys.forEach((key) => {
    assert.equal(strings.en[key], key, `en ${key}`)
    ;['zh-Hans', 'zh-Hant'].forEach((language) => assert.ok(strings[language][key] && strings[language][key] !== key, `${language} ${key}`))
  })
  assert.match(read('pages/me/index.wxml'), /texts\['Symmetry and More'\]/)
  const readme = fs.readFileSync(path.join(__dirname, '..', 'README.md'), 'utf8').replace(/\s+/g, ' ')
  // [EN] The whole sentence, to its last word: what the demo can show is a fact of the folding rule, not a wish. [CN] 整句直到最后一个词：演示能显示什么是折叠规则决定的事实，而不是愿望。
  assert.ok(readme.includes(
    'The example has a symmetry demo (Me, "Symmetry and More", `pages/symmetry`): its own bar with 0 to 8 or 12 tabs, the plus button first, in the middle or last (its index acts with symmetry off only), '
    + 'symmetry on or off, the plus button with or without a page, and long press rows on tab 1 (one row), tab 2 (two), tab 3 (five) and the plus button (two). '
    + '"More" folds exactly 2 tabs and exists only for an odd number of 3 or more tabs with symmetry on (3, 5 or 7 here); an even number of tabs shows every tab, and so does symmetry off. '
    + 'A folded tab chosen there is selected on that page and opens no page.'), 'the README sentence about the demo page')
  assert.doesNotMatch(readme, /folded rows/, 'More never folds 5, 7 or 12 rows')
  const comment = read('pages/symmetry/index.js').replace(/\s+/g, ' ')
  assert.match(comment, /An odd number of 3 or more tabs with symmetry on folds exactly 2 tabs into "More"/)
  assert.doesNotMatch(comment, /more tabs than fit/)
})

// [EN] The numbers of the README sentence about the demo page are the page's own: the counts it offers, and the odd ones of 3 or more that fold into "More" by the layout rules.
// [CN] README 中演示页那句话的数字就是页面自己的：页面提供的数量，以及按布局规则会折叠进「More」的 3 及以上的奇数。
test('the README numbers of the demo page are its counts: 0 to 8 or 12 tabs, and 3, 5 or 7 fold into More', () => {
  const { page } = loadPage()
  const counts = page.data.counts
  const { resolvePlusLayout, CYL_MINIPROGRAM_STYLE_ROW } = require('../src/cyl-tab-bar/cyl_plus_layout')
  let end = 0
  while (end + 1 < counts.length && counts[end + 1] === counts[end] + 1) end += 1
  const range = `${counts[0]} to ${counts[end]}`
  const rest = counts.slice(end + 1)
  const text = rest.length ? `${range} or ${rest.join(', ')}` : range
  const folding = counts.filter((n) => n >= 3 && resolvePlusLayout(n, CYL_MINIPROGRAM_STYLE_ROW, false, 0, true).more.length > 0)
  const odd = folding.length > 1 ? `${folding.slice(0, -1).join(', ')} or ${folding[folding.length - 1]}` : String(folding[0])
  assert.deepEqual(folding, counts.filter((n) => n >= 3 && n % 2 === 1), 'the folding counts are the odd ones of 3 or more')
  const readme = fs.readFileSync(path.join(__dirname, '..', 'README.md'), 'utf8').replace(/\s+/g, ' ')
  assert.ok(readme.includes(`its own bar with ${text} tabs`), `the README says ${text} tabs`)
  assert.ok(readme.includes(`(${odd} here)`), `the README says (${odd} here)`)
})

// [EN] The bar of the page, mounted with the page's own configuration and words, so a detail below is the detail a device sends. [CN] 页面的 TabBar，以页面自己的配置和文字挂载，因此下面的 detail 就是真机发出的 detail。
function realBar(t, page) {
  const { cylLoad, cylMount } = require('./helpers/cyl_bar_harness')
  const { wireCard } = require('./helpers/cyl_card_wiring')
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const bar = cylMount(cylLoad(), page.data.configuration, { strings: page.data.strings, selectedIdentifier: page.data.selected })
  const wired = wireCard(bar)
  return { bar, ...wired }
}

test('a chosen row is reported with its tab and its own identifier, as the bar sends them', (t) => {
  const { page, wx } = loadPage()
  page.onLoad()
  const { bar, card } = realBar(t, page)
  global.wx.showToast = wx.showToast // [EN] the bar harness installs its own `wx`; the page's toast goes to ours. [CN] TabBar 测试工具装入了自己的 `wx`；页面的 toast 要写入我们的。
  bar.cylOnTouchStart({ currentTarget: { dataset: { key: 'tab2' } } })
  t.mock.timers.tick(500)
  bar.cylOnTouchEnd()
  card.cylOnRow({ currentTarget: { dataset: { key: 'press-1' } } })
  t.mock.timers.tick(150)
  const sent = bar.events.filter((event) => event.name === 'longpressitem')
  assert.equal(sent.length, 1)
  assert.equal(sent[0].detail.identifier, 'tab2')
  assert.equal(sent[0].detail.itemIdentifier, 'row2')
  assert.equal(sent[0].detail.title, 't:Tab 2', 'the tab title reaches the page in the page language')
  page.cylOnLongPressItem({ detail: sent[0].detail })
  assert.equal(wx.toasts.at(-1).title, 't:Tab 2: row2', 'the toast names the tab and the chosen row')
  assert.equal(page.data.chosen, 't:Tab 2: row2')
  page.cylOnLongPressItem({ detail: { ...sent[0].detail, itemIdentifier: 'row1' } })
  assert.equal(page.data.chosen, 't:Tab 2: row1', 'another row gives another readout')
})

test('the plus button answers every tap: select, reselect and plustap; the page keeps its selection', () => {
  const { page, wx } = loadPage()
  page.onLoad()
  const patches = []
  const write = page.setData
  page.setData = function recorded(patch, done) { patches.push(patch); return write.call(this, patch, done) }
  page.cylOnSelect({ detail: { identifier: 'plus', isPlusButton: true } })
  page.cylOnSelect({ detail: { identifier: 'plus', isPlusButton: true } })
  page.cylOnPlusTap()
  assert.deepEqual(wx.toasts.map((toast) => toast.title), ['t:Plus', 't:Plus', 't:Plus'], 'one toast per tap, in the page language')
  assert.equal(page.data.selected, 'tab1')
  assert.equal(patches.filter((patch) => patch.selected === 'tab1').length, 2, 'the selection is written again after a plus select, so the bar returns to it')
})

test('the words: the iOS demo words on the controls, and a value for every key the page reads', () => {
  const { page, wx } = loadPage()
  page.onLoad()
  const template = read('pages/symmetry/index.wxml')
  const keys = [...new Set([...template.matchAll(/texts\['([^']+)'\]/g)].map((match) => match[1]))]
  assert.deepEqual(keys.sort(), ['Chosen', 'Index', 'PlusButton page', 'Symmetric', 'Symmetry and More', 'Tabs'], 'the labels of the controls are those of the iOS demo')
  keys.forEach((key) => assert.equal(page.data.texts[key], `t:${key}`, `texts[${key}] has its value`))
  assert.deepEqual(page.data.positions.map((position) => position.text), ['t:First', 't:Middle', 't:Last'])
  ;['Number of tabs', 'Plus button position', 'Keep items symmetric', 'Plus button has a page'].forEach((old) => assert.ok(!template.includes(old), `no ${old}`))
  assert.deepEqual(wx.titles, ['t:Symmetry and More'], 'the navigation bar title is in the page language')
})

test('the bar has the words of the example: its own strings, the tab titles and the right to left direction', () => {
  const { page } = loadPage()
  page.onLoad()
  const strings = page.data.strings
  assert.equal(strings.Back, 'table:Back', 'the configuration table first')
  assert.equal(strings.More, 't:More')
  assert.equal(strings.Close, 't:Close')
  assert.equal(strings.Plus, 't:Plus')
  ;['Row 1', 'Row 2', 'Row 3', 'Row 4', 'New item'].forEach((title) => assert.equal(strings[title], `t:${title}`, title))
  for (let tab = 1; tab <= 12; tab += 1) assert.equal(strings[`Tab ${tab}`], `t:Tab ${tab}`, `Tab ${tab}`)
  assert.equal(page.data.rtl, false)
  const right = loadPage({ rtl: true }).page
  right.onLoad()
  assert.equal(right.data.rtl, true, 'a right to left language turns the page around')
  const template = read('pages/symmetry/index.wxml')
  assert.match(template, /<page-meta page-style="\{\{rtl \? 'direction: rtl;' : ''\}\}"><\/page-meta>/)
  assert.match(template, /dir="\{\{rtl \? 'rtl' : 'ltr'\}\}"/)
})

test('the controls in a sequence: the configuration after each step is the data of all the controls together', () => {
  const { cylSymmetryConfiguration } = demo()
  const { page } = loadPage()
  page.onLoad()
  const state = { tabs: 5, plusPosition: 'middle', symmetry: true, plusHasPage: true }
  const steps = [
    [() => page.cylSetTabs({ currentTarget: { dataset: { value: 7 } } }), { tabs: 7 }],
    [() => page.cylSetPlus({ currentTarget: { dataset: { value: 'last' } } }), { plusPosition: 'last' }],
    [() => page.cylToggleSymmetry({ detail: { value: false } }), { symmetry: false }],
    [() => page.cylTogglePage({ detail: { value: false } }), { plusHasPage: false }],
    [() => page.cylSetTabs({ currentTarget: { dataset: { value: 3 } } }), { tabs: 3 }],
    [() => page.cylSetPlus({ currentTarget: { dataset: { value: 'first' } } }), { plusPosition: 'first' }],
    [() => page.cylToggleSymmetry({ detail: { value: true } }), { symmetry: true }],
    [() => page.cylTogglePage({ detail: { value: true } }), { plusHasPage: true }],
  ]
  steps.forEach(([act, change]) => {
    act()
    Object.assign(state, change)
    assert.deepEqual(page.data.configuration, cylSymmetryConfiguration(state), JSON.stringify(state))
    assert.deepEqual([page.data.tabs, page.data.plusPosition, page.data.symmetry, page.data.plusHasPage], [state.tabs, state.plusPosition, state.symmetry, state.plusHasPage])
  })
})

test('the icons: the tabs differ from each other up to four, and a selected icon is the filled one; the rows have their own', () => {
  const { cylSymmetryConfiguration } = demo()
  const configuration = cylSymmetryConfiguration({ tabs: 4, plusPosition: 'middle', symmetry: true, plusHasPage: true })
  const items = configuration.CYLTabBarControllerTabBarItemsAttributes
  assert.equal(new Set(items.map((item) => item.CYLTabBarItemImage)).size, 4, 'four tabs, four icons')
  items.forEach((item) => assert.equal(item.CYLTabBarItemSelectedImage, `${item.CYLTabBarItemImage}.fill`))
  const rows = items[2].CYLTabBarItemLongPressItems
  assert.deepEqual(rows.map((row) => row.image), ['system:house', undefined, 'system:message', 'system:safari', undefined], 'the second row and the create row have no icon')
})

// [EN] The last tab stays selected when a control changes that keeps the tab count: the bound of the page's own selection is the count itself.
// [CN] 改变不影响 Tab 数量的控件时，最后一个 Tab 保持选中：页面自己选中状态的边界就是数量本身。
test('the last tab stays selected while a control that keeps the count changes', () => {
  const { page } = loadPage()
  page.onLoad()
  page.cylOnSelect({ detail: { identifier: 'tab5', isPlusButton: false } })
  assert.equal(page.data.selected, 'tab5')
  page.cylSetPlus({ currentTarget: { dataset: { value: 'last' } } })
  assert.equal(page.data.selected, 'tab5', 'the index of the plus button')
  page.cylToggleSymmetry({ detail: { value: false } })
  assert.equal(page.data.selected, 'tab5', 'symmetry')
  page.cylTogglePage({ detail: { value: false } })
  assert.equal(page.data.selected, 'tab5', 'the page of the plus button')
  page.cylSetTabs({ currentTarget: { dataset: { value: 5 } } })
  assert.equal(page.data.selected, 'tab5', 'the same count again')
  page.cylSetTabs({ currentTarget: { dataset: { value: 4 } } })
  assert.equal(page.data.selected, 'tab1', 'a count that no longer has it')
})

// [EN] The labels of the controls are on the page: a text node and an aria-label of each pill and of each switch row, bound to the value or to the word of the control.
// [CN] 控件的文字确实在页面上：每个选项与每个开关行都有文本节点和 aria-label，绑定到值或控件的文字。
test('the template: the pills and the switches show their labels as text and as aria-label', () => {
  const tree = wxml.parse(read('pages/symmetry/index.wxml'))
  const findAll = (from, test) => { const found = []; wxml.walk(from, (node) => { if (test(node)) found.push(node) }); return found }
  const pills = findAll(tree, (node) => (node.attrs.class || '').split(/\s+/).includes('cyl-sym-pill'))
  assert.equal(pills.length, 2, 'one pill for the counts and one for the positions')
  const texts = (node) => findAll(node, (child) => child.tag === 'text').map((child) => child.children.map((leaf) => leaf.text).join(''))
  const count = pills.find((node) => node.attrs.bindtap === 'cylSetTabs')
  const position = pills.find((node) => node.attrs.bindtap === 'cylSetPlus')
  assert.equal(count.attrs['aria-label'], '{{item}}')
  assert.deepEqual(texts(count), ['{{item}}'])
  assert.equal(position.attrs['aria-label'], '{{item.text}}')
  assert.deepEqual(texts(position), ['{{item.text}}'])
  const switches = findAll(tree, (node) => node.tag === 'switch')
  assert.deepEqual(switches.map((node) => [node.attrs.bindchange, node.attrs['aria-label']]), [
    ['cylToggleSymmetry', "{{texts['Symmetric']}}"],
    ['cylTogglePage', "{{texts['PlusButton page']}}"],
  ])
  const rows = findAll(tree, (node) => (node.attrs.class || '').split(/\s+/).includes('cyl-sym-row'))
  assert.deepEqual(rows.map((row) => texts(row)), [["{{texts['Symmetric']}}"], ["{{texts['PlusButton page']}}"]])
})

// [EN] The demo's icons are `system:` images, drawn with the light image set whatever the mode; without an icon colour an unselected one is a dark outline that all but
//      vanishes on a dark bar. The demo bar gives its tabs and its plus button an icon colour that reads on a white and on a black bar (contrast 3 or more on both).
// [CN] 演示的图标是 `system:` 图片，无论哪种模式都使用浅色图片集；没有图标颜色时，未选中的图标是深色轮廓，在深色 TabBar 上几乎消失。演示 TabBar 为 Tab 与 PlusButton
//      给出在白色与黑色 TabBar 上都清晰的图标颜色（两者的对比度都不小于 3）。
test('the demo bar gives its system images an icon colour that reads on a light and on a dark bar', () => {
  const { cylReadConfiguration } = require('../src/cyl-tab-bar/cyl_configuration')
  const { cylSymmetryConfiguration } = demo()
  const luminance = (hex) => {
    const channel = (offset) => { const value = parseInt(hex.slice(offset, offset + 2), 16) / 255; return value <= 0.03928 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4 }
    return 0.2126 * channel(1) + 0.7152 * channel(3) + 0.0722 * channel(5)
  }
  const contrast = (a, b) => { const [high, low] = [luminance(a), luminance(b)].sort((x, y) => y - x); return (high + 0.05) / (low + 0.05) }
  const model = cylReadConfiguration(cylSymmetryConfiguration({ tabs: 5, plusPosition: 'middle', symmetry: true, plusHasPage: true }), { systemTheme: 'dark', symbolsByTheme: {} })
  const drawn = [...model.items, model.plusButton]
  assert.equal(drawn.length, 6)
  drawn.forEach((item) => {
    ;[item.iconTint, item.selectedIconTint].forEach((color) => {
      assert.match(color, /^#[0-9a-f]{6}$/i, `${item.identifier} has an icon colour`)
      assert.ok(contrast(color, '#FFFFFF') >= 3, `${color} on a white bar`)
      assert.ok(contrast(color, '#000000') >= 3, `${color} on a black bar`)
    })
  })
})
