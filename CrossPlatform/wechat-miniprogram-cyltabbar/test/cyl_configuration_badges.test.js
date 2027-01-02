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

test('the skin badge color key colors no badge; the offset key still applies, the skin first, then the top level', () => {
  const configuration = (identifier) => ({
    CYLTabBarItemBadgeBackgroundColor: '#123456',
    CYLTabBarItemBadgePositionAdjustment: [1, 1],
    CYLTabBarControllerThemeIdentifier: identifier,
    CYLTabBarControllerThemes: { orange: { CYLTabBarItemBadgeBackgroundColor: '#FF9500', CYLTabBarItemBadgePositionAdjustment: '{2, -2}' }, plain: {} },
    CYLTabBarControllerTabBarItemsAttributes: [tab('home'), tab('me')],
  })
  for (const [skin, offset] of [['orange', '{2, -2}'], ['plain', '{1, 1}']]) {
    const bar = cylBar()
    bar.cylModel = reader.cylReadConfiguration(configuration(skin), {})
    bar.cylShowBadgeValue('home', '1')
    bar.cylShowBadgeValue('publish', 'NEW')
    bar.cylShowBadgeValue('me', '2', { color: '#0000FF', centerOffset: [3, 4] })
    assert.equal(bar.cylBadgeItem('home', false).color, '', `${skin}: no skin or top level color on a tab badge`)
    assert.equal(bar.cylBadgeItem('home', false).positionAdjustment, offset)
    assert.doesNotMatch(bar.cylPlusBadge('publish').style, /background-color/, `${skin}: nor on the plus button badge`)
    assert.equal(bar.cylBadgeItem('me', false).color, '#0000FF', 'the color set through the badge API stays')
    assert.equal(bar.cylBadgeItem('me', false).positionAdjustment, '{3, 4}')
  }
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
  for (const systemTheme of ['light', 'dark']) {
    const bar = cylBar()
    bar.cylModel = reader.cylReadConfiguration(configuration, { systemTheme })
    assert.equal(bar.cylBadgeItem('home', false).color, '', `${systemTheme}: the badge keeps its own color`)
  }
})

// [EN] "@name" in badge attributes: the Mini Program resolves no "@name", so a skin map named this way colors nothing (nor applies).
// [CN] 角标属性中的 "@name"：小程序不解析 "@name"，因此这样引用的皮肤 map 不上色（也不生效）。
const nameSkins = (attributes) => ({
  CYLTabBarControllerThemeIdentifier: 'first',
  CYLTabBarControllerThemes: { first: { look: { color: '#800080', textColor: '#000000', borderColor: '#000000', radius: 3 }, accent: '#00FF00' } },
  CYLTabBarControllerTabBarItemsAttributes: [tab('home', { CYLTabBarItemBadgeValue: '1', CYLTabBarItemBadgeAttributes: attributes })],
})

function shownBadge(attributes) {
  const model = reader.cylReadConfiguration(nameSkins(attributes), {})
  const bar = cylBar()
  bar.cylModel = model
  bar.cylApplyConfigurationBadges(model)
  return { attributes: model.items[0].configurationBadge.attributes, item: bar.cylBadgeItem('home', false) }
}

test('badge attributes "@name" is not resolved: no key of the skin map reaches the badge', () => {
  const badge = shownBadge('@look')
  assert.deepEqual(badge.attributes, {})
  assert.equal(badge.item.color, '')
  assert.equal(badge.item.box, '')
})

test('an inline badge attributes map keeps its colors', () => {
  const inline = { color: '#800080', textColor: '#112233', borderColor: '#445566' }
  const badge = shownBadge(inline)
  assert.deepEqual(badge.attributes, inline)
  assert.equal(badge.item.color, '#800080')
})

test('"@name" inside an inline badge attributes map is not resolved', () => {
  const inline = { color: '@accent', textColor: '@accent', borderColor: '@accent' }
  const badge = shownBadge(inline)
  assert.deepEqual(badge.attributes, inline, 'the names stay as written')
  const parsed = require('../src/cyl-badge/cyl_badge_model').cylBadgeParseAttributes(badge.attributes)
  assert.doesNotMatch(JSON.stringify(parsed), /00ff00|0, 255, 0/i, 'the skin value never appears')
})
