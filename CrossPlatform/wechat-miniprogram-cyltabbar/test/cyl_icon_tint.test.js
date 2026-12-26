/**
 * [EN] Which tab icons are tinted, as on iOS (item 58, 2026-12-27): names, paths and URLs stay original in "automatic"; "system:" names and
 *      "template" mode are templates, with the bar tint when no icon color is set; URL icons are never tinted; "alwaysOriginal" never tints.
 * [CN] 哪些 Tab 图标着色，与 iOS 一致（第 58 项，2026-12-27）："automatic" 下名称、路径、URL 保持原图；"system:" 名称与 "template" 模式为模板，
 *      没有图标颜色时用 TabBar 着色；网络图标从不着色；"alwaysOriginal" 从不着色。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')
const reader = require('../src/cyl-tab-bar/cyl_configuration')
const { cylAnimatedItemModel } = require('../src/cyl-animated-item/cyl_animated_item_model')

function cylRuntime() {
  global.wx = { getSystemInfoSync: () => ({ theme: 'light' }), getAppBaseInfo: () => ({ theme: 'light' }) }
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, '../src/cyl-tab-bar/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const observed = Object.keys(definition.observers)[0].split(',').map((key) => key.trim())
  /** [EN] Mounts a bar; `frames` holds the selected positions of every render. [CN] 挂载 TabBar；`frames` 记录每次渲染的选中位置。 */
  function mount(properties) {
    const data = { ...definition.data }
    Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
    Object.assign(data, { loggedIn: true, itemStyle: 'liquidGlass' }, properties)
    const bar = {
      data, frames: [], cylBadges: {}, cylCovers: {}, cylBadgeAttributes: {}, selectComponent: () => null, triggerEvent() {},
      setData(patch, callback) {
        const before = this.data.cylSlots
        Object.assign(this.data, patch)
        if (observed.some((key) => key in patch)) this.cylRender()
        if (this.data.cylSlots !== before) this.frames.push(this.data.cylSlots.map((slot) => Boolean(slot.selected)).indexOf(true))
        if (callback) callback()
      },
      ...definition.methods,
    }
    bar.cylSyncLottie = () => {}
    bar.cylPlayTapAnimation = () => {}
    bar.cylPlayTabButtonTapFeedback = () => {}
    bar.cylRecordTap = () => {}
    bar.cylLongPressed = false
    definition.lifetimes.attached.call(bar)
    return bar
  }
  return { definition, mount }
}

const environment = { symbols: { house: '/h.png' } }
const colors = { CYLTabBarItemIconColor: '#111111', CYLTabBarItemSelectedIconColor: '#222222' }
const read = (attributes) => reader.cylReadConfiguration(
  { CYLTabBarControllerTabBarItemsAttributes: [{ CYLTabBarItemIdentifier: 'a', ...attributes }] }, environment).items[0]
const tints = (item) => [item.iconTint, item.selectedIconTint]

test('automatic: names, paths and URLs are never tinted; system: names are', () => {
  for (const image of ['home', '/images/home.png', 'https://example.com/home.png']) {
    assert.deepEqual(tints(read({ CYLTabBarItemImage: image, ...colors })), ['', ''], image)
  }
  assert.deepEqual(tints(read({ CYLTabBarItemImage: 'system:house', ...colors })), ['#111111', '#222222'])
})

test('template tints a name; a URL icon is never tinted', () => {
  const template = { CYLTabBarItemIconRenderingMode: 'template', ...colors }
  assert.deepEqual(tints(read({ CYLTabBarItemImage: 'a.png', ...template })), ['#111111', '#222222'])
  for (const image of ['https://example.com/a.png', 'http://example.com/a.png', 'cloud://env/a.png']) {
    assert.deepEqual(tints(read({ CYLTabBarItemImage: image, ...template })), ['', ''], image)
  }
})

// [EN] The tint each tab is drawn with: `[unselected, selected]`. [CN] 每个 Tab 实际绘制的着色：`[未选中, 选中]`。
function drawn(styleType, attributes) {
  const tab = (identifier) => ({ CYLTabBarItemIdentifier: identifier, CYLTabBarItemTitle: identifier, ...attributes })
  const { mount } = cylRuntime()
  const bar = mount({ configuration: { CYLTabBarControllerStyleType: styleType, CYLTabBarControllerTabBarItemsAttributes: [tab('a'), tab('b')] }, itemStyle: '' })
  const [selected, unselected] = bar.data.cylSlots
  return [unselected.item.iconTint, selected.item.selectedIconTint]
}

const titles = { CYLTabBarItemTitleColor: '#333333', CYLTabBarItemSelectedTitleColor: '#444444' }

for (const styleType of ['default', 'flatDesign', 'liquidGlass']) {
  test(`${styleType}: template without icon colors takes the bar tint; originals stay original`, () => {
    assert.deepEqual(drawn(styleType, { CYLTabBarItemImage: 'a.png', CYLTabBarItemIconRenderingMode: 'template', ...titles }), ['#333333', '#444444'])
    assert.deepEqual(drawn(styleType, { CYLTabBarItemImage: 'system:house', ...titles }), ['#333333', '#444444'])
    assert.deepEqual(drawn(styleType, { CYLTabBarItemImage: 'system:house', CYLTabBarItemIconRenderingMode: 'template' }), ['#8E8E93', '#007AFF'])
    assert.deepEqual(drawn(styleType, { CYLTabBarItemImage: 'a.png', ...titles }), ['', ''])
    assert.deepEqual(drawn(styleType, { CYLTabBarItemImage: 'system:house', CYLTabBarItemIconRenderingMode: 'original', ...titles }), ['', ''])
  })
}

test('alwaysOriginal is not tinted by an explicit icon color', () => {
  const base = { image: 'a.png', selectedImage: 'a-s.png', iconTint: '#111111', selectedIconTint: '#222222', animationRenderingMode: 'alwaysOriginal' }
  for (const selected of [false, true]) {
    const model = cylAnimatedItemModel({ ...base, selected })
    assert.deepEqual([model.iconTint, model.still.normalTint, model.still.selectedTint], ['', '', ''])
  }
  assert.equal(cylAnimatedItemModel({ ...base, animationRenderingMode: '' }).iconTint, '#111111')
})
