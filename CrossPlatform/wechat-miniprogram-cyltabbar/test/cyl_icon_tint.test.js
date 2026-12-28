/**
 * [EN] Which tab icons are tinted, as on iOS (item 58, 2026-12-27): names, paths and URLs stay original in "automatic"; "system:" names and
 *      "template" mode are templates, with the bar tint when no icon color is set; URL icons are never tinted; "alwaysOriginal" never tints.
 * [CN] 哪些 Tab 图标着色，与 iOS 一致（第 58 项，2026-12-27）："automatic" 下名称、路径、URL 保持原图；"system:" 名称与 "template" 模式为模板，
 *      没有图标颜色时用 TabBar 着色；网络图标从不着色；"alwaysOriginal" 从不着色。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const reader = require('../src/cyl-tab-bar/cyl_configuration')
const { cylAnimatedItemModel } = require('../src/cyl-animated-item/cyl_animated_item_model')
const { cylRuntime } = require('./cyl_tab_bar_runtime')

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

test('template: each state is decided by the image it shows; a URL state is never tinted', () => {
  const template = { CYLTabBarItemIconRenderingMode: 'template', ...colors }
  const url = 'https://example.com/a.png'
  assert.deepEqual(tints(read({ CYLTabBarItemImage: 'a.png', CYLTabBarItemSelectedImage: url, ...template })), ['#111111', ''])
  assert.deepEqual(tints(read({ CYLTabBarItemImage: url, CYLTabBarItemSelectedImage: 'a.png', ...template })), ['', '#222222'])
  const dark = reader.cylReadConfiguration({ CYLTabBarControllerTabBarItemsAttributes: [
    { CYLTabBarItemIdentifier: 'a', CYLTabBarItemImage: 'a.png', CYLTabBarItemDarkImage: url, ...template },
  ] }, { ...environment, systemTheme: 'dark' }).items[0]
  assert.deepEqual(tints(dark), ['', ''])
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
    assert.deepEqual(drawn(styleType, { CYLTabBarItemImage: 'a.png', CYLTabBarItemSelectedImage: 'https://example.com/a.png',
      CYLTabBarItemIconRenderingMode: 'template', ...titles }), ['#333333', ''])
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

// [EN] A tab with only an animation file shows the placeholder image while the file cannot play; this is the tint it is drawn with.
// [CN] 只有动画文件的 Tab 在文件无法播放时显示占位图；这是它绘制时的着色。
const animationOnly = { CYLTabBarAnimationFilePath: '/a/b.pag', ...titles }

test('flatDesign: the unselected placeholder of an animation-only tab keeps the title color in automatic', () => {
  assert.deepEqual(drawn('flatDesign', animationOnly), ['#333333', ''])
})

test('flatDesign: in automatic an icon color leaves that placeholder in the title color', () => {
  assert.deepEqual(drawn('flatDesign', { ...animationOnly, ...colors }), ['#333333', ''])
})

test('the placeholder of an animation-only tab is untinted in original, and in automatic outside flatDesign', () => {
  for (const styleType of ['default', 'flatDesign', 'liquidGlass']) {
    assert.deepEqual(drawn(styleType, { ...animationOnly, ...colors, CYLTabBarItemIconRenderingMode: 'original' }), ['', ''], styleType)
  }
  for (const styleType of ['default', 'liquidGlass']) {
    assert.deepEqual(drawn(styleType, { ...animationOnly, ...colors }), ['', ''], styleType)
  }
  assert.deepEqual(drawn('flatDesign', { ...animationOnly, CYLTabBarItemImage: 'a.png' }), ['', ''], 'a static image stays original')
})
