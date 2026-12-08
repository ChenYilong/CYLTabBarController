'use strict'

// [EN] Badges set by a configuration (docs/Configuration-File.md, "Badges in a configuration"): `CYLTabBarItemBadgeValue`,
//      `CYLTabBarItemBadgeAttributes`, the plus button's badge, `CYLTabBarControllerBadgeAnimationType`, the skin keys, and the rules
//      (a filtered tab takes its badge along, shown once per configuration, a badge the app set wins). The same cases as Android's
//      CYLConfigurationBadgesTest and HarmonyOS' CYLConfigurationBadges.test.mjs. Run: `npm test`.
// [CN] 由配置设置的角标（docs/Configuration-File.md，“配置中的角标”）：`CYLTabBarItemBadgeValue`、`CYLTabBarItemBadgeAttributes`、PlusButton 的角标、
//      `CYLTabBarControllerBadgeAnimationType`、皮肤键，以及规则（被过滤的 Tab 连同角标移除、每份配置只显示一次、App 设置的角标优先）。与 Android 的
//      CYLConfigurationBadgesTest、HarmonyOS 的 CYLConfigurationBadges.test.mjs 用例相同。运行：`npm test`。
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')
const reader = require('../src/cyl-tab-bar/cyl_configuration')

function cylDefinition() {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, '../src/cyl-tab-bar/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

function cylBar() {
  const bar = { cylBadges: {}, cylBadgeAttributes: {}, cylCovers: {}, cylModel: null, data: {} }
  Object.assign(bar, cylDefinition().methods)
  bar.cylPostBadgeEvent = () => {}
  bar.cylRender = () => {}
  return bar
}

const tab = (identifier, extra) => ({ CYLTabBarItemTitle: identifier, CYLTabBarItemIdentifier: identifier, CYLTabBarItemImage: 'system:house', ...extra })

test('a number becomes its text, a whole number without a fraction', () => {
  assert.equal(reader.cylBadgeValueText(5), '5')
  assert.equal(reader.cylBadgeValueText(5.0), '5')
  assert.equal(reader.cylBadgeValueText(2.5), '2.5')
  assert.equal(reader.cylBadgeValueText('12'), '12')
  assert.equal(reader.cylBadgeValueText(null), '')
})

test('the value wins over the value of the attributes, "dot" is a dot, the top-level animation fills in', () => {
  assert.deepEqual(reader.cylConfigurationBadge({ CYLTabBarItemBadgeValue: 3, CYLTabBarItemBadgeAttributes: { value: 'old', color: '#00FF00' } }, 'scale'),
    { value: '3', attributes: { color: '#00FF00', animation: 'scale' } })
  assert.deepEqual(reader.cylConfigurationBadge({ CYLTabBarItemBadgeValue: 'dot' }, ''), { value: '•', attributes: {} })
  assert.deepEqual(reader.cylConfigurationBadge({ CYLTabBarItemBadgeValue: '1', CYLTabBarItemBadgeAttributes: { animation: 'shake' } }, 'scale'),
    { value: '1', attributes: { animation: 'shake' } }, "the tab's own animation wins")
  assert.equal(reader.cylConfigurationBadge({ CYLTabBarItemTitle: 'A' }, ''), null)
})

test('the reader carries the badges of the kept tabs and the plus button', () => {
  const model = reader.cylReadConfiguration({
    CYLTabBarControllerBadgeAnimationType: 'bounce',
    CYLTabBarControllerTabBarItemsAttributes: [
      tab('home'),
      tab('phone', { CYLTabBarItemPlatforms: ['ios'], CYLTabBarItemBadgeValue: '9' }),
      tab('me', { CYLTabBarItemBadgeValue: '1' }),
    ],
    CYLTabBarControllerPlusButton: { CYLTabBarItemImage: 'system:plus', CYLTabBarItemIdentifier: 'publish', CYLTabBarItemBadgeValue: 'NEW' },
  }, {})
  assert.deepEqual(model.items.map((item) => item.identifier), ['home', 'me'])
  assert.equal(model.items[0].configurationBadge, null, 'the neighbour does not get the iOS-only tab\'s badge')
  assert.deepEqual(model.items[1].configurationBadge, { value: '1', attributes: { animation: 'bounce' } })
  assert.equal(model.plusButton.configurationBadge.value, 'NEW')
  assert.equal(model.badgeAnimationType, 'bounce')
})

test('the skin badge keys: the skin first, then the top level, offsets also as a list', () => {
  const model = reader.cylReadConfiguration({
    CYLTabBarItemBadgeBackgroundColor: '#123456',
    CYLTabBarItemBadgePositionAdjustment: [1, 1],
    CYLTabBarControllerThemeIdentifier: 'orange',
    CYLTabBarControllerThemes: { orange: { CYLTabBarItemBadgeBackgroundColor: '#FF9500' }, plain: {} },
    CYLTabBarControllerTabBarItemsAttributes: [tab('home')],
  }, {})
  assert.equal(model.badgeBackgroundColor, '#FF9500')
  assert.equal(model.badgePositionAdjustment, '{1, 1}')
  const plain = reader.cylReadConfiguration({
    CYLTabBarItemBadgeBackgroundColor: '#123456',
    CYLTabBarControllerThemeIdentifier: 'plain',
    CYLTabBarControllerThemes: { plain: {} },
    CYLTabBarControllerTabBarItemsAttributes: [tab('home')],
  }, {})
  assert.equal(plain.badgeBackgroundColor, '#123456')
})

test('the bar shows the file badges once, a badge the app set wins, a new configuration replaces the file badges', () => {
  const bar = cylBar()
  const read = (configuration) => reader.cylReadConfiguration(configuration, {})
  const first = { CYLTabBarControllerTabBarItemsAttributes: [tab('home', { CYLTabBarItemBadgeValue: 'dot' }), tab('message', { CYLTabBarItemBadgeValue: 12 }), tab('me')] }
  bar.cylShowBadgeValue('me', '5')
  bar.cylApplyConfigurationBadges(read(first))
  assert.equal(bar.cylBadgeValue('home'), '•')
  assert.equal(bar.cylBadgeValue('message'), '12')
  assert.equal(bar.cylBadgeValue('me'), '5')
  bar.cylClearBadge('home')
  bar.cylApplyConfigurationBadges(read(JSON.parse(JSON.stringify(first))))
  assert.equal(bar.cylBadgeValue('home'), '', 'the same configuration again (a setData copy) does not bring a cleared badge back')
  const second = { CYLTabBarControllerTabBarItemsAttributes: [tab('home'), tab('message', { CYLTabBarItemBadgeValue: '' }), tab('me', { CYLTabBarItemBadgeValue: 'NEW' })] }
  bar.cylApplyConfigurationBadges(read(second))
  assert.equal(bar.cylBadgeValue('message'), '', '"" removes the badge the previous configuration gave')
  assert.equal(bar.cylBadgeValue('me'), '5', 'the badge the app set still wins')
})

// [EN] Edge cases (step 12). [CN] 边界情况（第 12 步）。
test('invalid styles: attributes that are not a dictionary are ignored, a value that is neither text nor a number is no badge', () => {
  assert.deepEqual(reader.cylConfigurationBadge({ CYLTabBarItemBadgeValue: '2', CYLTabBarItemBadgeAttributes: 'red' }, ''), { value: '2', attributes: {} })
  assert.deepEqual(reader.cylConfigurationBadge({ CYLTabBarItemBadgeValue: [1, 2] }, ''), { value: '', attributes: {} })
  const badge = reader.cylConfigurationBadge({ CYLTabBarItemBadgeValue: '3', CYLTabBarItemBadgeAttributes: { radius: 'big', animation: 'wiggle' } }, '')
  const model = require('../src/cyl-badge/cyl_badge_model')
  assert.deepEqual(model.cylBadgeParseAttributes(badge.attributes), {}, 'an unreadable radius and an unknown animation are dropped')
})

test('a dot animates only with an animation of its own, as on iOS and Android', () => {
  assert.deepEqual(reader.cylConfigurationBadge({ CYLTabBarItemBadgeValue: 'dot' }, 'scaleOnce'), { value: '•', attributes: {} })
  assert.deepEqual(reader.cylConfigurationBadge({ CYLTabBarItemBadgeValue: 'dot', CYLTabBarItemBadgeAttributes: { animation: 'shake' } }, 'scaleOnce'),
    { value: '•', attributes: { animation: 'shake' } })
})

test('the shared sample (Example-Shared/Configurations) gives the example its badges', () => {
  const configuration = require('../example/miniprogram/shared/configuration.js')
  const light = reader.cylReadConfiguration(configuration, {})
  assert.deepEqual(light.items.map((item) => [item.identifier, item.configurationBadge]), [
    ['home', null],
    ['discover', { value: 'NEW', attributes: { color: '#FF9500', animation: 'scaleOnce' } }],
    ['me', { value: '•', attributes: {} }],
  ], 'the iOS and Android only Message tab is left out with its badge')
  assert.equal(light.badgeBackgroundColor, '', 'the light skin keeps the default red')
  assert.equal(reader.cylReadConfiguration(configuration, { systemTheme: 'dark' }).badgeBackgroundColor, '#FF453A')
})
