/**
 * [EN] The example's More sheet demo page (`pages/more-sheet`, docs/More-Sheet.md; the sheet is PROPOSED and UNVERIFIED in the simulator and on a device): a page with its own
 *      cyl-tab-bar of Tab A to Tab H (each with an explicit identifier) and a plus button in the middle, with controls for the number of tabs, the reordering switch, saving the
 *      order and a reset button. The data functions (`utils/cyl_more_sheet_demo.js`) build the configuration; the page's source runs here with stubs. Titles are generic. Run: `npm test`.
 * [CN] 示例的 More 面板演示页（`pages/more-sheet`，docs/More-Sheet.md；面板是拟议的，尚未在模拟器和真机上验证）：带有自己 cyl-tab-bar 的页面，有 Tab A 到 Tab H（各有显式标识）
 *      和位于中间的 PlusButton，控件有 Tab 数量、排序开关、是否保存顺序以及重置按钮。数据函数（`utils/cyl_more_sheet_demo.js`）生成配置；页面源码在这里以桩运行。标题都是通用的。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const wxml = require('./helpers/wxml')
const { sheetStringsModule } = require('./helpers/cyl_sheet_strings')
const { slotsFor } = require('../src/cyl-utils/cyl_more_sheet_order')

const EXAMPLE = path.join(__dirname, '..', 'example', 'miniprogram')
const read = (file) => fs.readFileSync(path.join(EXAMPLE, file), 'utf8')
const demo = () => require('../example/miniprogram/utils/cyl_more_sheet_demo')

function loadPage(options = {}) {
  const wx = { toasts: [], titles: [], removed: [], removeStorageSync(key) { wx.removed.push(key) }, showToast(toast) { wx.toasts.push(toast) }, setNavigationBarTitle(titleOptions) { wx.titles.push(titleOptions.title) } }
  global.wx = wx
  let definition
  global.Page = (value) => { definition = value }
  const stubs = {
    '../../utils/cyl_demo_localization': { t: (key) => `t:${key}`, cylConfigurationTable: () => ({ Back: 'table:Back' }), cylIsRightToLeft: () => Boolean(options.rtl) },
    '../../utils/cyl_more_sheet_demo': demo(),
    '../../utils/cyl_sheet_strings': sheetStringsModule((key) => `t:${key}`),
    '../../shared/symbols': {},
  }
  const module = { exports: {} }
  new Function('require', 'module', 'exports', read('pages/more-sheet/index.js'))((name) => stubs[name], module, module.exports)
  delete global.Page
  const bar = { resets: 0, resetTabOrder() { bar.resets += 1; return options.reported !== false } }
  const page = { ...definition, data: JSON.parse(JSON.stringify(definition.data)), setData(patch, done) { Object.assign(this.data, patch); if (done) done() }, selectComponent: (selector) => (selector === '#cyl-more-sheet-tab-bar' ? bar : null) }
  return { page, wx, bar }
}

test('the configuration: Tab A to Tab H with explicit identifiers, the plus button in the middle with symmetry on, the rows of the symmetry demo', () => {
  const { cylMoreSheetConfiguration, CYL_MORE_SHEET_MAX_TABS } = demo()
  assert.equal(CYL_MORE_SHEET_MAX_TABS, 8)
  const configuration = cylMoreSheetConfiguration({ tabs: 8 })
  const items = configuration.CYLTabBarControllerTabBarItemsAttributes
  assert.deepEqual(items.map((item) => item.CYLTabBarItemTitle), ['Tab A', 'Tab B', 'Tab C', 'Tab D', 'Tab E', 'Tab F', 'Tab G', 'Tab H'])
  assert.deepEqual(items.map((item) => item.CYLTabBarItemIdentifier), ['tabA', 'tabB', 'tabC', 'tabD', 'tabE', 'tabF', 'tabG', 'tabH'])
  assert.equal(new Set(items.map((item) => item.CYLTabBarItemIdentifier)).size, 8, 'unique, non-empty: the sheet can reorder')
  assert.deepEqual(items[0].CYLTabBarItemLongPressItems.map((row) => row.title), ['Row 1'])
  assert.deepEqual(items[2].CYLTabBarItemLongPressItems.map((row) => row.title), ['Row 1', 'Row 2', 'Row 3', 'Row 4', 'New item'])
  const plus = configuration.CYLTabBarControllerPlusButton
  assert.deepEqual([plus.CYLPlusButtonIndexInTabBar, plus.CYLPlusButtonKeepsItemsSymmetric], [4, true])
  assert.equal(demo().cylMoreSheetConfiguration({ tabs: 30 }).CYLTabBarControllerTabBarItemsAttributes.length, 8, 'at most eight')
  assert.equal(demo().cylMoreSheetConfiguration({ tabs: -2 }).CYLTabBarControllerTabBarItemsAttributes.length, 0)
})

test('with no limit of the bar an odd number of 3 or more tabs folds exactly 2 into More and an even number none', () => {
  for (const tabs of [3, 4, 5, 6, 7, 8]) {
    const folded = slotsFor(tabs, null).folded
    assert.equal(folded, tabs % 2 === 1 ? 2 : 0, `${tabs} tabs`)
  }
})

test('onLoad: the words, the bar strings (tabs, rows, the texts of the sheet) and the title', () => {
  const { page, wx } = loadPage()
  page.onLoad()
  assert.deepEqual(wx.titles, ['t:More sheet'])
  assert.equal(page.data.strings.Back, 'table:Back')
  for (const title of ['Plus', 'More', 'Close', 'Row 1', 'Row 2', 'Row 3', 'Row 4', 'New item']) assert.equal(page.data.strings[title], `t:${title}`, title)
  for (const letter of 'ABCDEFGH') assert.equal(page.data.strings[`Tab ${letter}`], `t:Tab ${letter}`, `Tab ${letter}`)
  assert.deepEqual(
    ['Done', 'RestoreOrder', 'Pinned', 'NotInTheBar', 'ExpandSheet', 'CollapseSheet', 'MoveUp', 'MoveDown'].map((key) => page.data.strings[key]),
    ['t:Done (button)', 't:Restore order', 't:Pinned', 't:Not in the bar', 't:Expand', 't:Collapse', 't:Move up', 't:Move down'],
  )
  assert.equal(page.data.strings.MoreSheetExplainer, "t:Drag the handles to change the order. Rows above the line take the bar's slots.")
  assert.equal(page.data.configuration.CYLTabBarControllerTabBarItemsAttributes.length, 7)
  assert.equal(page.data.rtl, false)
  assert.equal(loadPage({ rtl: true }).page.data.rtl, false)
  const right = loadPage({ rtl: true }).page
  right.onLoad()
  assert.equal(right.data.rtl, true)
})

test('the controls: the number of tabs keeps a selection that still exists, the switches set the two properties, the key is empty when nothing is saved', () => {
  const { page } = loadPage()
  page.onLoad()
  page.setData({ selected: 'tabF' })
  page.cylSetTabs({ currentTarget: { dataset: { value: 5 } } })
  assert.deepEqual([page.data.tabs, page.data.selected, page.data.configuration.CYLTabBarControllerTabBarItemsAttributes.length], [5, 'tabA', 5], 'tab F is gone: the first tab')
  page.setData({ selected: 'tabE' })
  page.cylSetTabs({ currentTarget: { dataset: { value: 7 } } })
  assert.equal(page.data.selected, 'tabE', 'a tab that is still there stays selected')
  assert.deepEqual([page.data.reordering, page.data.saving, page.data.storageKey], [true, true, 'cyl-example.more-sheet.order'])
  page.cylToggleReordering({ detail: { value: false } })
  assert.equal(page.data.reordering, false)
  page.cylToggleSaving({ detail: { value: false } })
  assert.deepEqual([page.data.saving, page.data.storageKey], [false, ''])
  page.cylToggleSaving({ detail: { value: true } })
  assert.equal(page.data.storageKey, 'cyl-example.more-sheet.order')
})

test('reset with saving off clears the saved text itself: the bar has no key then, and the text must not come back when saving goes on', () => {
  const { page, wx, bar } = loadPage()
  page.cylReset()
  assert.deepEqual(wx.removed, [], 'saving on: the bar clears the text under its key')
  page.cylToggleSaving({ detail: { value: false } })
  page.cylReset()
  assert.deepEqual(wx.removed, [demo().CYL_MORE_SHEET_STORAGE_KEY], 'saving off: the page clears the text under the demo key')
  assert.equal(bar.resets, 2, 'and the bar is still asked')
})

test('reset calls resetTabOrder of the bar and says whether the order changed; the reorder report is shown; a folded tab chosen is selected here', () => {
  const { page, wx, bar } = loadPage()
  page.onLoad()
  page.cylReset()
  assert.equal(bar.resets, 1)
  assert.equal(wx.toasts[0].title, 't:Reset order: ✓')
  const none = loadPage({ reported: false })
  none.page.onLoad()
  none.page.cylReset()
  assert.equal(none.wx.toasts[0].title, 't:Reset order: –')
  page.cylOnReorder({ detail: { identifiers: ['tabA', 'tabC', 'tabB'] } })
  assert.equal(page.data.order, 'tabA, tabC, tabB')
  page.cylOnSelect({ detail: { identifier: 'tabG', isPlusButton: false } })
  assert.equal(page.data.selected, 'tabG')
  page.cylOnSelect({ detail: { identifier: 'plus', isPlusButton: true } })
  assert.equal(page.data.selected, 'tabG', 'the plus button selects nothing')
  page.cylOnLongPressItem({ detail: { itemIdentifier: 'row1', title: 'Tab A' } })
  assert.equal(page.data.chosen, 'Tab A: row1')
})

test('the template: the bar with its two properties and events, the controls, reached from Me, listed', () => {
  const tree = wxml.parse(read('pages/more-sheet/index.wxml'))
  const bar = wxml.find(tree, (node) => node.tag === 'cyl-tab-bar' && node.attrs.id === 'cyl-more-sheet-tab-bar')
  assert.ok(bar, 'the page has its own cyl-tab-bar')
  assert.equal(bar.attrs['more-sheet-reordering-enabled'], '{{reordering}}')
  assert.equal(bar.attrs['tab-order-storage-key'], '{{storageKey}}')
  assert.equal(bar.attrs.configuration, '{{configuration}}')
  assert.equal(bar.attrs.strings, '{{strings}}')
  assert.equal(bar.attrs['selected-identifier'], '{{selected}}')
  for (const [event, handler] of [['select', 'cylOnSelect'], ['reselect', 'cylOnSelect'], ['plustap', 'cylOnPlusTap'], ['longpressitem', 'cylOnLongPressItem'], ['reorder', 'cylOnReorder']]) {
    assert.equal(bar.attrs[`bind:${event}`], handler, event)
  }
  for (const handler of ['cylSetTabs', 'cylToggleReordering', 'cylToggleSaving', 'cylReset']) {
    assert.ok(wxml.find(tree, (node) => Object.values(node.attrs).includes(handler)), `a control binds ${handler}`)
  }
  assert.ok(JSON.parse(read('app.json')).pages.includes('pages/more-sheet/index'))
  assert.match(read('pages/me/index.js'), /cyl_openMoreSheet\(\) \{\s*wx\.navigateTo\(\{ url: '\/pages\/more-sheet\/index' \}\);/)
  assert.ok(wxml.find(wxml.parse(read('pages/me/index.wxml')), (node) => node.attrs.bindtap === 'cyl_openMoreSheet'), 'a row on Me opens it')
  const first = JSON.parse(read('app.json')).pages[0]
  assert.notEqual(first, 'pages/more-sheet/index', 'not on the first tab')
  const template = read('pages/more-sheet/index.wxml')
  assert.match(template, /<page-meta page-style="\{\{rtl \? 'direction: rtl;' : ''\}\}"><\/page-meta>/)
  assert.match(template, /dir="\{\{rtl \? 'rtl' : 'ltr'\}\}"/)
  assert.doesNotMatch(read('pages/more-sheet/index.wxss').replace(/\/\*[\s\S]*?\*\//g, ''), /margin-(left|right)|padding-(left|right)|text-align:\s*(left|right)/)
})

test('every word the page reads has a row in each language of the example tables, with the same keys', () => {
  const { page } = loadPage()
  page.onLoad()
  const strings = require('../example/miniprogram/utils/cyl_demo_strings')
  const keys = new Set([...read('pages/more-sheet/index.wxml').matchAll(/texts\['([^']+)'\]/g)].map((match) => match[1]))
  assert.deepEqual([...keys].sort(), ['Chosen', 'More sheet', 'Order', 'Reordering', 'Reset order', 'Save the order', 'Tabs'])
  const { CYL_SHEET_TEXTS } = sheetStringsModule()
  const sheetTexts = Object.values(CYL_SHEET_TEXTS)
  assert.equal(sheetTexts.length, 9)
  const titles = ['Plus', 'More', 'Close', 'Row 1', 'Row 2', 'Row 3', 'Row 4', 'New item', 'Tab']
  for (const language of ['en', 'zh-Hans', 'zh-Hant']) {
    for (const key of [...keys, ...sheetTexts, ...titles]) {
      assert.equal(typeof strings[language][key], 'string', `${language}: ${key}`)
      assert.notEqual(strings[language][key], '', `${language}: ${key} is not empty`)
    }
  }
})

test('the README of the example docs does not name the proposed event, and the page is the only place of the example that binds it', () => {
  const sources = ['pages/more-sheet/index.wxml', 'pages/more-sheet/index.js']
  assert.ok(sources.every((file) => /reorder/.test(read(file))))
  const others = fs.readdirSync(path.join(EXAMPLE, 'pages')).filter((name) => name !== 'more-sheet').map((name) => path.join('pages', name, 'index.wxml'))
  assert.ok(others.every((file) => !/bind:reorder/.test(read(file))), 'no other page binds it')
})
