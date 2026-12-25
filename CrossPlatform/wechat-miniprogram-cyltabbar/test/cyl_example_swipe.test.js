/**
 * [EN] The example's page swipes, from the finger to the selected tab: cyl_swipe_behavior, the custom tab bar's cyl_swipe and a real cyl-tab-bar;
 *      left to right and right to left (rule P7), and the page of the plus button, whose swipe view must fill the screen. Run: `npm test`.
 * [CN] 示例的页面滑动，从手指到选中的 Tab：cyl_swipe_behavior、自定义 TabBar 的 cyl_swipe 与真实的 cyl-tab-bar；从左到右与从右到左（规则 P7），
 *      以及 PlusButton 的页面（其滑动视图必须与屏幕同高）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { DIR, bar } = require('./helpers/cyl_bar_harness')
const { exampleBar, EXAMPLE } = require('./helpers/cyl_example_bar')
const { loadModule } = require('./helpers/cyl_load_module')
const { sheetStringsModule } = require('./helpers/cyl_sheet_strings')
const wxml = require('./helpers/wxml')

const behavior = loadModule(path.join(DIR, 'cyl_swipe_behavior.js'), {}, { Behavior: (definition) => definition }).methods

function swipingPage(rightToLeft) {
  const tabBar = bar(4, {}, undefined, { CYLTabBarControllerSwipeToSwitchTab: true })
  const app = { globalData: { cylTabBarState: {} }, cyl_subscribe: () => () => {} }
  const example = exampleBar({
    '../utils/cyl_demo_localization': { t: (key) => key, cylConfigurationTable: () => ({}), cylIsRightToLeft: () => rightToLeft },
    '../utils/cyl_sheet_strings': sheetStringsModule(),
  })
  const custom = example.bar
  custom.selectComponent = () => tabBar
  custom.cyl_apply = () => {}
  const saved = global.getApp
  global.getApp = () => app
  example.definition.lifetimes.attached.call(custom)
  global.getApp = saved
  const page = { ...behavior, getTabBar: () => custom }
  const finger = (from, to) => {
    page.cylOnSwipeStart({ touches: [{ clientX: from, clientY: 300 }] })
    page.cylOnSwipeEnd({ changedTouches: [{ clientX: to, clientY: 305 }] })
    return tabBar.cylSelectedKey
  }
  return { left: () => finger(320, 60), right: () => finger(60, 320) }
}

test('left to right: a finger to the left selects the next tab, to the right the previous one', () => {
  const page = swipingPage(false)
  assert.equal(page.right(), 't0')
  assert.equal(page.left(), 't1')
  assert.equal(page.left(), 'plus')
  assert.equal(page.right(), 't1')
})

test('P7: right to left is mirrored: a finger to the right selects the next tab, to the left the previous one', () => {
  const page = swipingPage(true)
  assert.equal(page.left(), 't0')
  assert.equal(page.right(), 't1')
  assert.equal(page.right(), 'plus')
  assert.equal(page.left(), 't1')
})

test('P1: the swipe view of the plus button\'s page fills the screen', () => {
  const tree = wxml.readTemplate(path.join(EXAMPLE, 'pages', 'publish', 'index.wxml'))
  const view = wxml.find(tree, (node) => node.attrs.bindtouchstart === 'cylOnSwipeStart')
  assert.equal(view.attrs.bindtouchend, 'cylOnSwipeEnd')
  assert.match(view.attrs.style, /min-height:\s*100vh/)
  assert.match(view.attrs.style, /box-sizing:\s*border-box/)
})
