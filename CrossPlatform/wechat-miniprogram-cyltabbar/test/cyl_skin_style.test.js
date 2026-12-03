/**
 * [EN] A skin's own interface style (`CYLTabBarUserInterfaceStyle`), as on iOS: a dark skin makes the tab bar resolve like
 *      Dark Mode while the system is light. It styles the bar only; the system theme and which skin follows it stay. Run: `npm test`.
 * [CN] 皮肤自己的界面样式（`CYLTabBarUserInterfaceStyle`），与 iOS 一致：系统为浅色时，深色皮肤让 TabBar 按深色模式解析。只影响
 *      TabBar；系统主题以及跟随系统选择哪个皮肤不变。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const { cylReadConfiguration } = require('../src/cyl-tab-bar/cyl_configuration')

const configuration = (skins) => ({
  CYLTabBarControllerThemes: { day: {}, night: {}, noir: {}, ...skins },
  CYLTabBarControllerThemeIdentifier: 'day',
  CYLTabBarControllerDarkThemeIdentifier: 'night',
  CYLTabBarControllerTabBarItemsAttributes: [{
    CYLTabBarItemTitle: 'A', CYLTabBarItemImage: 'a.png', CYLTabBarItemDarkImage: 'a-dark.png',
    CYLTabBarItemSelectedImage: 'b.png', CYLTabBarItemSelectedDarkImage: 'b-dark.png',
    CYLTabBarLottieFilePath: '/a.json', CYLTabBarLottieDarkFilePath: '/a-dark.json',
  }],
})
const read = (skins, environment) => cylReadConfiguration(configuration(skins), environment)

test('in a light system the dark skin without the key is dark: bar, images and animation', () => {
  const model = read({}, { systemTheme: 'light', themeIdentifier: 'night' })
  assert.equal(model.isDark, true)
  assert.match(model.items[0].image, /a-dark\.png$/)
  assert.match(model.items[0].selectedImage, /b-dark\.png$/)
})

test('a skin with an explicit style sets it, in either system theme', () => {
  const skins = { noir: { CYLTabBarUserInterfaceStyle: 'Dark' }, night: { CYLTabBarUserInterfaceStyle: 'light' } }
  const noir = read(skins, { systemTheme: 'light', themeIdentifier: 'noir' })
  assert.equal(noir.isDark, true)
  assert.match(noir.items[0].image, /a-dark\.png$/)
  const night = read(skins, { systemTheme: 'dark' })
  assert.equal(night.themeIdentifier, 'night', 'the system still chooses the skin')
  assert.equal(night.isDark, false)
  assert.match(night.items[0].image, /a\.png$/)
})

test('"system" or no style on a skin follows the app, also after a dark skin', () => {
  assert.equal(read({}, { systemTheme: 'light', themeIdentifier: 'noir' }).isDark, false)
  assert.equal(read({}, { systemTheme: 'dark', themeIdentifier: 'noir' }).isDark, true)
  assert.equal(read({ night: { CYLTabBarUserInterfaceStyle: 'system' } }, { systemTheme: 'light', themeIdentifier: 'night' }).isDark, false)
  const forced = { ...configuration({}), CYLTabBarControllerUserInterfaceStyle: 'dark' }
  assert.equal(cylReadConfiguration(forced, { systemTheme: 'light', themeIdentifier: 'day' }).isDark, true, 'the app\'s own override')
})

test('the dark skin inherits an explicit style of the base skin', () => {
  const model = read({ day: { CYLTabBarUserInterfaceStyle: 'light' } }, { systemTheme: 'light', themeIdentifier: 'night' })
  assert.equal(model.isDark, false)
})

test('with a dark-style skin chosen by nobody, a system change still switches the skin', () => {
  const skins = { day: { CYLTabBarUserInterfaceStyle: 'dark' } }
  assert.deepEqual([read(skins, { systemTheme: 'light' }).themeIdentifier, read(skins, { systemTheme: 'dark' }).themeIdentifier], ['day', 'night'])
})

test('a skin that is both the base and the dark identifier is not a dark skin by that alone', () => {
  // [EN] An app (the example's skin picker) names one skin for both to keep it in either system theme; its colors may be light.
  // [CN] 应用（示例的换肤面板）把同一皮肤同时用于两者，使其在任一系统主题下都生效；它的配色可能是浅色的。
  const both = { ...configuration({}), CYLTabBarControllerThemeIdentifier: 'noir', CYLTabBarControllerDarkThemeIdentifier: 'noir' }
  assert.equal(cylReadConfiguration(both, { systemTheme: 'light' }).isDark, false)
  assert.equal(cylReadConfiguration(both, { systemTheme: 'dark' }).isDark, true)
  both.CYLTabBarControllerThemes = { ...both.CYLTabBarControllerThemes, noir: { CYLTabBarUserInterfaceStyle: 'dark' } }
  assert.equal(cylReadConfiguration(both, { systemTheme: 'light' }).isDark, true)
})

test('the example\'s Dark skin is dark in a light system; its other skins are not', () => {
  const { cylSkinnedConfiguration, cylSkinNamed } = require('../example/miniprogram/utils/cyl_demo_skins')
  const light = (name) => cylReadConfiguration(cylSkinnedConfiguration(configuration({}), cylSkinNamed(name), (s) => s), { systemTheme: 'light' }).isDark
  assert.deepEqual([light('Dark'), light('Ocean'), light('Summer')], [true, false, false])
})

test('on Liquid Glass the skin style has no effect and the system decides; FlatDesign and the classic bar keep it', () => {
  const style = (type, theme) => cylReadConfiguration({ ...configuration({}), CYLTabBarControllerStyleType: type },
    { systemTheme: theme, themeIdentifier: 'night' }).isDark
  assert.equal(style('liquidGlass', 'light'), false, 'dark skin on glass, light system')
  assert.equal(style(3, 'light'), false, 'the numeric style type')
  assert.equal(style('flatDesign', 'light'), true, 'FlatDesign keeps the skin')
  assert.equal(style('default', 'light'), true, 'the classic bar keeps the skin')
})
