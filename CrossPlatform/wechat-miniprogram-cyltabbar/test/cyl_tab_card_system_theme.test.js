/**
 * [EN] The card follows the system theme, not a skin (docs/Tab-Card.md: skins and bar styles do not change the card; on iOS the skin's style is applied to
 *      the bar only). A skin with `CYLTabBarUserInterfaceStyle: 'dark'` on a light system gives a dark bar and a light card; a light skin on a dark
 *      system gives a light bar and a dark card; the app's own forced style (`CYLTabBarControllerUserInterfaceStyle`) is not a skin and moves the card.
 *      Run: `npm test`.
 * [CN] 卡片跟随系统主题，而不是皮肤（docs/Tab-Card.md：皮肤与 TabBar 样式不改变卡片；iOS 上皮肤的样式只作用于 TabBar）。浅色系统上
 *      `CYLTabBarUserInterfaceStyle: 'dark'` 的皮肤得到深色 TabBar 与浅色卡片；深色系统上的浅色皮肤得到浅色 TabBar 与深色卡片；应用自己强制的样式
 *      （`CYLTabBarControllerUserInterfaceStyle`）不是皮肤，会改变卡片。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { cylLoad, cylMount, configuration, DIR } = require('./helpers/cyl_bar_harness')
const { cylReadConfiguration } = require('../src/cyl-tab-bar/cyl_configuration')
const wxml = require('./helpers/wxml')

const skinned = (style, extra) => ({
  ...configuration(4, {}),
  CYLTabBarControllerThemes: { day: { CYLTabBarUserInterfaceStyle: style }, night: { CYLTabBarUserInterfaceStyle: style } },
  CYLTabBarControllerThemeIdentifier: 'day',
  CYLTabBarControllerDarkThemeIdentifier: 'night',
  ...extra,
})
const mount = (theme, config) => {
  const definition = cylLoad()
  global.wx.getAppBaseInfo = () => ({ theme })
  return cylMount(definition, config)
}

test('a dark skin on a light system: the bar is dark, the card is light', () => {
  const b = mount('light', skinned('dark'))
  assert.equal(b.data.cylIsDark, true)
  assert.equal(b.data.cylCardIsDark, false)
})

test('a light skin on a dark system: the bar is light, the card is dark', () => {
  const b = mount('dark', skinned('light'))
  assert.equal(b.data.cylIsDark, false)
  assert.equal(b.data.cylCardIsDark, true)
})

test('no skin style: bar and card agree with the system; the app\'s forced style moves both', () => {
  assert.deepEqual([mount('light', configuration(4, {})).data.cylCardIsDark, mount('dark', configuration(4, {})).data.cylCardIsDark], [false, true])
  const forced = mount('light', { ...configuration(4, {}), CYLTabBarControllerUserInterfaceStyle: 'dark' })
  assert.deepEqual([forced.data.cylIsDark, forced.data.cylCardIsDark], [true, true], 'an app-wide style is not a skin')
  const both = mount('light', { ...skinned('light'), CYLTabBarControllerUserInterfaceStyle: 'dark' })
  assert.deepEqual([both.data.cylIsDark, both.data.cylCardIsDark], [false, true], 'the skin sets the bar, the app-wide style the card')
})

test('the model says it: cardIsDark is the system theme, isDark the skin\'s', () => {
  const model = cylReadConfiguration(skinned('dark'), { systemTheme: 'light', themeIdentifier: 'day' })
  assert.deepEqual([model.isDark, model.cardIsDark], [true, false])
})

test('the template gives the card cylCardIsDark, never cylIsDark', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const card = wxml.find(tree, (node) => node.tag === 'cyl-tab-card')
  assert.equal(card.attrs['is-dark'], '{{cylCardIsDark}}')
})
