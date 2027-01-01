/**
 * [EN] The example app's wiring that the component tests cannot see, read from its templates and sources: a bar with a plus button that has a page
 *      emits `select` for it (not `plustap`), so every page with a bar binds `select`; the pushed pages' handler answers the plus button's tap with
 *      the toast; a `wx.switchTab` that WeChat refuses (more than 5 pages in `tabBar.list`, a page that is not a tab) shows the error instead of
 *      doing nothing; the example's long press handler ignores a native `longpress` (no `identifier`) and shows More's title for More; the example's
 *      strings have a row for each title the example adds. Run: `npm test`.
 * [CN] 组件测试看不到的示例应用接线，读取其模板与源码：带有页面的 PlusButton 发出的是 `select`（不是 `plustap`），因此每个带 TabBar 的页面都绑定 `select`；
 *      push 页面的处理函数以 Toast 回应 PlusButton 的点击；WeChat 拒绝的 `wx.switchTab`（`tabBar.list` 超过 5 个页面、页面不是 Tab）显示错误而不是
 *      无声无息；示例的长按处理函数忽略原生 `longpress`（没有 `identifier`），并为 More 显示 More 的标题；示例的字符串为示例添加的每个标题提供一行。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const { sheetStringsModule } = require('./helpers/cyl_sheet_strings')

const wxml = require('./helpers/wxml')

const EXAMPLE = path.join(__dirname, '..', 'example', 'miniprogram')
const read = (file) => fs.readFileSync(path.join(EXAMPLE, file), 'utf8')
// [EN] The bar of the page's own frame (a demo page also has a scaled preview bar). [CN] 页面自己框架中的 TabBar（演示页还有一个缩放的预览 TabBar）。
const barOf = (file) => wxml.find(wxml.parse(read(file)), (node) => node.tag === 'cyl-tab-bar' && /^cyl-(demo|pushed)-tab-bar$/.test(node.attrs.id || ''))

// [EN] The page's source, run with stubs for its three requires (the generated shared files are not in the repository). [CN] 以三个 require 的桩运行页面源码（生成的 shared 文件不在仓库中）。
function pushedPage() {
  const wx = { showToast: (options) => { wx.toasts.push(options) }, toasts: [] }
  global.wx = wx
  const stubs = { './cyl_demo_localization': { t: (key) => key }, './cyl_demo_configuration': { cylDemoConfiguration: () => ({}) }, '../shared/symbols': {} }
  const module = { exports: {} }
  new Function('require', 'module', 'exports', read('utils/cyl_pushed_page.js'))((name) => stubs[name], module, module.exports)
  return module.exports.cylPushedPage()
}

// [EN] Every example template with a cyl-tab-bar: the bar's id, its script, and the events it must bind (each handler must exist in the script).
//      A bar that does not bind loginrequired must pass logged-in (without either, a login-required tab does nothing when tapped).
// [CN] 每个带 cyl-tab-bar 的示例模板：TabBar 的 id、脚本，以及必须绑定的事件（处理函数必须存在于脚本中）。
//      未绑定 loginrequired 的 TabBar 必须传 logged-in（两者皆无时，需要登录的 Tab 点击后没有任何反应）。
const BARS = [
  ['custom-tab-bar/index.wxml', 'cyl-tab-bar', 'custom-tab-bar/index.js', ['select', 'reselect', 'plustap', 'loginrequired', 'longpress', 'longpressitem']],
  ['pages/demo/index.wxml', 'cyl-demo-tab-bar', 'pages/demo/index.js', ['select', 'reselect', 'plustap']],
  ['pages/pushed/index.wxml', 'cyl-pushed-tab-bar', 'utils/cyl_pushed_page.js', ['select', 'reselect', 'plustap']],
  ['pages/pushed/locked.wxml', 'cyl-pushed-tab-bar', 'utils/cyl_pushed_page.js', ['select', 'reselect', 'plustap']],
  ['pages/glass/index.wxml', 'cyl-gallery-tab-bar', 'pages/glass/index.js', ['select']],
  ['pages/symmetry/index.wxml', 'cyl-symmetry-tab-bar', 'pages/symmetry/index.js', ['select', 'reselect', 'plustap', 'longpressitem']],
  ['pages/tab-scroll/index.wxml', 'cyl-scroll-tab-bar', 'pages/tab-scroll/index.js', ['select', 'reselect', 'plustap', 'longpressitem']],
  ['pages/more-sheet/index.wxml', 'cyl-more-sheet-tab-bar', 'pages/more-sheet/index.js', ['select', 'reselect', 'plustap', 'longpressitem']],
  ['pages/remote-config/index.wxml', 'cyl-remote-tab-bar', 'pages/remote-config/index.js', ['select']],
  ['pages/remote-config-skin/index.wxml', 'cyl-skin-tab-bar', 'pages/remote-config-skin/index.js', ['select']],
]

test('every example bar binds the events it needs, each handler exists, and a bar without loginrequired is logged in', () => {
  BARS.forEach(([template, id, script, events]) => {
    const bar = wxml.find(wxml.parse(read(template)), (node) => node.tag === 'cyl-tab-bar' && node.attrs.id === id)
    assert.ok(bar, `${template} has the bar ${id}`)
    events.forEach((event) => {
      const handler = bar.attrs[`bind:${event}`]
      assert.ok(handler, `${template} binds ${event}`)
      assert.match(read(script), new RegExp(`\\b${handler}\\s*[(:]`), `${template}: ${handler} exists in ${script}`)
    })
    if (!events.includes('loginrequired')) {
      assert.ok(bar.attrs['logged-in'], `${template} passes logged-in: a login-required tab would be dead`)
    }
  })
})

test('every example template with a cyl-tab-bar is in the table above', () => {
  const found = []
  const walk = (dir) => fs.readdirSync(path.join(EXAMPLE, dir), { withFileTypes: true }).forEach((entry) => {
    const relative = `${dir}/${entry.name}`.replace(/^\.\//, '')
    if (entry.isDirectory()) {
      if (entry.name !== 'miniprogram_npm' && entry.name !== 'node_modules') walk(relative)
    } else if (entry.name.endsWith('.wxml') && /<cyl-tab-bar[\s>]/.test(read(relative))) {
      found.push(relative)
    }
  })
  walk('.')
  assert.deepEqual(found.sort(), BARS.map((row) => row[0]).sort())
})

test('a tap on the plus button of a pushed page answers with its title; another tab does not', () => {
  const page = pushedPage()
  page.data.configuration = { CYLTabBarControllerPlusButton: { CYLTabBarItemTitle: 'Post' } }
  const bar = barOf('pages/pushed/index.wxml')
  const handler = page[bar.attrs['bind:select']]
  assert.equal(typeof handler, 'function')
  handler.call(page, { detail: { isPlusButton: true, identifier: 'plus' } })
  assert.deepEqual(global.wx.toasts.map((toast) => toast.title), ['Post'])
  handler.call(page, { detail: { isPlusButton: false, identifier: 'home' } })
  assert.equal(global.wx.toasts.length, 1)
})

test('every wx.switchTab of the example bar shows why WeChat refused it', () => {
  const source = read('custom-tab-bar/index.js')
  const calls = [...source.matchAll(/wx\.switchTab\(\{[\s\S]*?\}\);/g)]
  assert.ok(calls.length >= 1)
  calls.forEach((call) => assert.match(call[0], /fail:/, 'a refused switchTab is shown'))
  assert.match(source, /icon: 'none'/)
  assert.equal(calls.length, 1, 'one helper does the switch, and both the select and the login answer call it')
  assert.match(source, /cyl_onSelect[\s\S]*?this\.cyl_switchTab\(/)
  assert.match(source, /success: \(result\) => \{[\s\S]*?this\.cyl_switchTab\(/)
})

test('the long press handler ignores a native longpress and names More by its title', () => {
  const toasts = []
  global.wx = { showToast: (options) => toasts.push(options.title) }
  global.getApp = () => ({ globalData: { cylTabBarState: { longPressEnabled: true } } })
  let definition
  global.Component = (value) => { definition = value }
  const stubs = {
    '../utils/cyl_demo_configuration': { cylDemoConfiguration: () => ({}) },
    '../utils/cyl_demo_skins': { cylEffectiveSkin: () => ({}) },
    '../utils/cyl_demo_localization': { t: (key) => key, cylConfigurationTable: () => ({}), cylIsRightToLeft: () => false },
    '../utils/cyl_sheet_strings': sheetStringsModule(),
    '../shared/symbols': {},
  }
  const module = { exports: {} }
  new Function('require', 'module', 'exports', read('custom-tab-bar/index.js'))((name) => stubs[name], module, module.exports)
  delete global.Component
  const handler = definition.methods.cylOnLongPress
  const press = (detail) => handler({ detail })
  press({ identifier: undefined, index: 1 })
  assert.deepEqual(toasts, [], 'a native longpress that bubbles from a slot has no identifier: no toast')
  press({ identifier: 'home', isMore: false, title: 'Home' })
  press({ identifier: '', isMore: true, title: 'More' })
  assert.deepEqual(toasts, ['home', 'More'], 'a tab shows its identifier, More (an empty identifier, no falsy test) its title')
  global.getApp = () => ({ globalData: { cylTabBarState: { longPressEnabled: false } } })
  press({ identifier: 'home', isMore: false })
  assert.equal(toasts.length, 2, 'the switch is off: nothing')
  delete global.getApp
})

test('the example strings have a row for More and for each row title the example adds, in every table it owns', () => {
  const strings = require('../example/miniprogram/utils/cyl_demo_strings')
  ;['More', 'Close', 'Row 1', 'Row 2', 'New item'].forEach((key) => {
    assert.equal(strings.en[key], key, `en ${key}`)
    ;['zh-Hans', 'zh-Hant'].forEach((language) => assert.ok(strings[language][key] && strings[language][key] !== key, `${language} ${key}`))
  })
  assert.match(read('custom-tab-bar/index.js'), /\['Home', [^\]]*'More'[^\]]*'Close'[^\]]*\]\.forEach/, 'the bar hands the titles, More and Close included, to the component')
})

test('the UI test hides tabs that the example has, and checks that the More it relies on is drawn', () => {
  const ui = fs.readFileSync(path.join(EXAMPLE, '..', 'test-ui', 'cyl_tab_bar.ui.test.js'), 'utf8')
  const hidden = /for \(const hidden of \[\[\], \[([^\]]*)\]\]\)/.exec(ui)
  assert.ok(hidden, 'the centring test loops over a pass with nothing hidden and one with a hidden tab')
  const ids = [...hidden[1].matchAll(/'([^']+)'/g)].map((match) => match[1])
  // [EN] Exactly one tab: hiding more of the example's tabs leaves too few to fold, so the pass would find no More. [CN] 恰好一个 Tab：隐藏更多示例 Tab 会让剩余数量不足以折叠，该轮就不会出现 More。
  assert.equal(ids.length, 1)
  const configuration = read('utils/cyl_demo_configuration.js')
  ids.forEach((id) => assert.match(configuration, new RegExp(`CYLTabBarItemIdentifier: '${id}'`), `${id} is a tab of the example: hiding another one changes nothing`))
  assert.match(ui, /slot\.isMore/, 'the test asserts the More before it measures')
  assert.match(ui, /assert\.equal\(hasMore, hidden\.length > 0,/, 'More is there exactly when a tab is hidden, not compared with itself')
  assert.match(ui, /for \(const hidden of[^\n]*\n\s*await restore\(\);/, 'and puts the configuration back at the start of every pass')
})
