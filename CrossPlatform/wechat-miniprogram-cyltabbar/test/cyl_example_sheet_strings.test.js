/**
 * [EN] The More sheet of the example in the example's language (UNVERIFIED in DevTools and on a device; docs/More-Sheet.md "Strings"): one helper maps the sheet's texts to the example's tables, and
 *      the main bar, the Symmetry page and the More sheet page all hand them to their bar, so every bar shows the sheet alike: every text in en, zh-Hans and zh-Hant; in another language what shared/strings_more.js has, else English; the Done button has its own key (the existing "Done" is
 *      the status word of the check-in days); every bar of the example that can reorder has its own storage key, so reordering on one page does not overwrite another's order. Run: `npm test`.
 * [CN] 示例的 More 面板使用示例的语言（尚未在 DevTools 和真机上验证；docs/More-Sheet.md「Strings」）：一个辅助函数把面板的文字映射到示例的表，主 TabBar、Symmetry 页面与 More 面板页面都把它们交给自己的 TabBar，
 *      因此每个 TabBar 显示的面板一致：en、zh-Hans、zh-Hant 有全部文字；其他语言显示 shared/strings_more.js 中已有的文字，其余为英文；「完成」按钮有自己的键（已有的「Done」是签到天数的状态词）；示例中每个可排序的 TabBar 都有自己的存储键，
 *      因此在一个页面上排序不会覆盖另一个页面的顺序。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { exampleBar, EXAMPLE } = require('./helpers/cyl_example_bar')
const { sheetStringsModule } = require('./helpers/cyl_sheet_strings')
const wxml = require('./helpers/wxml')
const tables = require('../example/miniprogram/utils/cyl_demo_strings')

const read = (file) => fs.readFileSync(path.join(EXAMPLE, file), 'utf8')
const BAR = path.join(__dirname, '..', 'src', 'cyl-tab-bar', 'index.js')
// [EN] The example's `t` over its own tables for one language, as the localization module reads them. [CN] 示例的 `t`：按其自己的表读取某一种语言，与本地化模块的读法相同。
const translate = (language) => (key) => (tables[language] && tables[language][key]) || tables.en[key] || key

test('the helper maps exactly the string keys the bar reads for the sheet', () => {
  const { CYL_SHEET_TEXTS } = sheetStringsModule()
  const source = fs.readFileSync(BAR, 'utf8')
  const body = source.slice(source.indexOf('cylSheetStrings() {'), source.indexOf('cylSheetData() {'))
  const read_ = [...body.matchAll(/strings\.([A-Za-z]+) \|\|/g)].map((match) => match[1]).filter((key) => key !== 'More')
  assert.deepEqual(Object.keys(CYL_SHEET_TEXTS).sort(), read_.sort(), 'every key the bar looks up has a mapping, and the other way round')
})

test('the bar reads each sheet text from its own key: a distinct value for every key arrives under the matching name, and nothing is read twice', () => {
  const { cylLoad } = require('./helpers/cyl_bar_harness')
  const { methods } = cylLoad()
  const strings = { More: 'm', Done: 'd', ExpandSheet: 'e', CollapseSheet: 'c', MoveUp: 'u', MoveDown: 'w', RestoreOrder: 'r', Pinned: 'p', NotInTheBar: 'n', MoreSheetExplainer: 'x' }
  assert.deepEqual(methods.cylSheetStrings.call({ data: { strings } }), {
    More: 'm', Done: 'd', Expand: 'e', Collapse: 'c', MoveUp: 'u', MoveDown: 'w', Restore: 'r', Pinned: 'p', Divider: 'n', Explainer: 'x',
  })
  assert.deepEqual(methods.cylSheetStrings.call({ data: { strings: {} } }), {
    More: 'More', Done: 'Done', Expand: 'Expand', Collapse: 'Collapse', MoveUp: 'Move up', MoveDown: 'Move down', Restore: 'Restore order', Pinned: 'Pinned', Divider: 'Not in the bar',
    Explainer: "Drag the handles to change the order. Rows above the line take the bar's slots.",
  })
})

test('the sheet texts are in each language: the buttons, the pinned text, the divider, the explainer, the grabber and the steps; the Done button is "完成", not the status word', () => {
  const expected = {
    en: { Done: 'Done', RestoreOrder: 'Restore order', Pinned: 'Pinned', NotInTheBar: 'Not in the bar', ExpandSheet: 'Expand', CollapseSheet: 'Collapse', MoveUp: 'Move up', MoveDown: 'Move down' },
    'zh-Hans': { Done: '完成', RestoreOrder: '还原顺序', Pinned: '已固定', NotInTheBar: '不在栏中', ExpandSheet: '展开', CollapseSheet: '收起', MoveUp: '上移', MoveDown: '下移' },
    'zh-Hant': { Done: '完成', RestoreOrder: '還原順序', Pinned: '已固定', NotInTheBar: '不在列中', ExpandSheet: '展開', CollapseSheet: '收合', MoveUp: '上移', MoveDown: '下移' },
  }
  for (const [language, words] of Object.entries(expected)) {
    const strings = sheetStringsModule(translate(language)).cylSheetStrings()
    for (const [key, text] of Object.entries(words)) {
      assert.equal(strings[key], text, `${language} ${key}`)
    }
    const english = "Drag the handles to change the order. Rows above the line take the bar's slots."
    if (language === 'en') assert.equal(strings.MoreSheetExplainer, english)
    else assert.notEqual(strings.MoreSheetExplainer, english, `${language}: the explainer is translated`)
  }
  assert.equal(tables['zh-Hans'].Done, '已完成', 'the status word of the check-in days is untouched')
  assert.equal(tables['zh-Hans']['Done (button)'], '完成')
  assert.equal(tables['zh-Hant']['Done (button)'], '完成')
})

test('the main bar, the Symmetry page and the More sheet page hand the translated sheet texts to their bar', () => {
  const language = 'zh-Hans'
  const t = translate(language)
  const sheetModule = sheetStringsModule(t)
  const wanted = sheetModule.cylSheetStrings()
  // The main bar.
  global.getApp = () => ({ globalData: { cylTabBarState: {} }, cyl_subscribe: () => () => {} })
  global.wx = { getAppBaseInfo: () => ({ language: 'zh_CN' }) }
  const { definition, bar } = exampleBar({
    '../utils/cyl_demo_localization': { t, cylConfigurationTable: () => ({ Back: 'back' }), cylIsRightToLeft: () => false },
    '../utils/cyl_sheet_strings': sheetModule,
  })
  bar.cyl_apply = () => {}
  bar.cyl_subscribe = undefined
  definition.lifetimes.attached.call(bar)
  for (const [key, text] of Object.entries(wanted)) {
    assert.equal(bar.data.strings[key], text, `main bar: ${key}`)
  }
  assert.equal(bar.data.strings.Back, 'back', 'the configuration table is still there')
  // The two pages.
  for (const [file, name] of [['pages/symmetry/index.js', 'symmetry'], ['pages/more-sheet/index.js', 'more-sheet']]) {
    const wx = { setNavigationBarTitle() {}, showToast() {} }
    global.wx = wx
    let page
    global.Page = (value) => { page = value }
    const stubs = {
      '../../utils/cyl_demo_localization': { t, cylConfigurationTable: () => ({}), cylIsRightToLeft: () => false },
      '../../utils/cyl_sheet_strings': sheetModule,
      '../../shared/symbols': {},
      '../../utils/cyl_symmetry_demo': require('../example/miniprogram/utils/cyl_symmetry_demo'),
      '../../utils/cyl_more_sheet_demo': require('../example/miniprogram/utils/cyl_more_sheet_demo'),
    }
    const module = { exports: {} }
    new Function('require', 'module', 'exports', read(file))((request) => stubs[request], module, module.exports)
    delete global.Page
    const instance = { ...page, data: JSON.parse(JSON.stringify(page.data)), setData(patch) { Object.assign(this.data, patch) } }
    instance.onLoad()
    for (const [key, text] of Object.entries(wanted)) {
      assert.equal(instance.data.strings[key], text, `${name}: ${key}`)
    }
  }
  delete global.getApp
})

test('the example bars that can reorder have their own storage keys: the main bar the default, the Symmetry page and the More sheet page their own', () => {
  const key = (file) => {
    const node = wxml.find(wxml.parse(read(file)), (n) => n.tag === 'cyl-tab-bar')
    return node.attrs['tab-order-storage-key']
  }
  const main = key('custom-tab-bar/index.wxml')
  const symmetry = key('pages/symmetry/index.wxml')
  const sheetPage = key('pages/more-sheet/index.wxml')
  assert.equal(main, undefined, 'the main bar keeps the default key (the order of every tab page, which share this bar)')
  assert.equal(symmetry, 'cyl-example.symmetry.order')
  assert.equal(sheetPage, '{{storageKey}}')
  const { CYL_MORE_SHEET_STORAGE_KEY } = require('../example/miniprogram/utils/cyl_more_sheet_demo')
  assert.notEqual(symmetry, CYL_MORE_SHEET_STORAGE_KEY)
  const { DEFAULT_ORDER_KEY } = require('../src/cyl-utils/cyl_more_sheet_session')
  assert.notEqual(symmetry, DEFAULT_ORDER_KEY)
  assert.notEqual(CYL_MORE_SHEET_STORAGE_KEY, DEFAULT_ORDER_KEY)
})
