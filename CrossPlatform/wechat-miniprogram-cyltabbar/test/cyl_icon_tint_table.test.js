/**
 * [EN] The rows of the item 100 iOS tint table (iOS 27.2), read from the tab bar's render data: (1) a template tab without a selected image
 *      shows the same outline image in both states and changes only its color; (2) an original icon never changes (Fishpond, the Post plus
 *      button); (3) a name without a rendering mode is original. Alpha compositing is not measured here (node has no renderer).
 * [CN] 第 100 项 iOS 着色表的行（iOS 27.2），读取 TabBar 的渲染数据：（1）没有选中图片的模板 Tab 两种状态显示同一张轮廓图，只改变颜色；
 *      （2）原图图标从不改变（Fishpond、Post PlusButton）；（3）没有渲染模式的图片名按原图。alpha 合成不在此测量（node 没有渲染器）。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const { cylItemModel } = require('../src/cyl-tab-bar-item/cyl_tab_bar_item_model')
const { cylRuntime } = require('./cyl_tab_bar_runtime')

const STYLES = ['default', 'flatDesign', 'liquidGlass']

// [EN] For each style, what tab `home` draws in both states, and the plus button. [CN] 各样式下 `home` Tab 两种状态的绘制结果与 PlusButton。
function eachStyle(attributes, check) {
  for (const styleType of STYLES) {
    const { mount } = cylRuntime()
    const configuration = {
      CYLTabBarControllerStyleType: styleType,
      CYLTabBarControllerTabBarItemsAttributes: [
        { CYLTabBarItemIdentifier: 'home', CYLTabBarItemTitle: 'Home', ...attributes },
        { CYLTabBarItemIdentifier: 'other', CYLTabBarItemTitle: 'Other', CYLTabBarItemImage: 'other.png' },
      ],
      CYLTabBarControllerPlusButton: {
        CYLTabBarItemTitle: 'Post', CYLTabBarItemImage: 'post.png', CYLTabBarItemIconColor: '#111111', CYLTabBarItemIconRenderingMode: 'template',
      },
    }
    const bar = mount({ configuration, itemStyle: '' })
    const slot = bar.data.cylSlots.find((candidate) => candidate.item && candidate.title === 'Home')
    // [EN] The render model holds both states: the images and their tints. [CN] 渲染模型包含两种状态的图片与着色。
    const model = cylItemModel(slot.item)
    check({ styleType, plus: bar.data.cylSlots.find((candidate) => candidate.isPlusButton),
      normal: { image: model.normalImage, tint: model.normalStillTint },
      selected: { image: model.selectedStillImage || model.normalImage, tint: model.selectedStillTint } })
  }
}

const template = { CYLTabBarItemImage: 'home.png', CYLTabBarItemIconRenderingMode: 'template',
  CYLTabBarItemTitleColor: '#333333', CYLTabBarItemSelectedTitleColor: '#444444' }

test('rule 1: a template tab without a selected image keeps the outline image and changes only the color', () => {
  eachStyle({ ...template, CYLTabBarItemIconColor: '#111111', CYLTabBarItemSelectedIconColor: '#222222' }, ({ selected, normal, styleType }) => {
    assert.deepEqual([normal.image, selected.image], ['home.png', 'home.png'], styleType)
    assert.deepEqual([normal.tint, selected.tint], ['#111111', '#222222'], styleType)
  })
  eachStyle(template, ({ selected, normal, styleType }) => {
    assert.deepEqual([normal.tint, selected.tint], ['#333333', '#444444'], styleType)
  })
})

test('rule 1: with only the unselected icon color set, the selected state takes the bar tint', () => {
  eachStyle({ ...template, CYLTabBarItemIconColor: '#111111' }, ({ selected, normal, styleType }) => {
    assert.deepEqual([normal.tint, selected.tint], ['#111111', '#444444'], styleType)
  })
})

test('rule 2: an original tab never changes; the plus button image is never tinted', () => {
  eachStyle({ CYLTabBarItemImage: 'fishpond.png', CYLTabBarItemIconRenderingMode: 'original',
    CYLTabBarItemIconColor: '#111111', CYLTabBarItemSelectedIconColor: '#222222' }, ({ selected, normal, plus, styleType }) => {
    assert.deepEqual([normal.tint, selected.tint], ['', ''], styleType)
    assert.equal(plus.image, 'post.png', styleType)
    // [EN] The plus button is set to "template" with an icon color; its image style holds the size only and the slot has no tint or filter.
    // [CN] PlusButton 设为 "template" 并带图标颜色；其图片样式只含尺寸，渲染数据中没有着色或滤镜。
    assert.match(plus.imageStyle, /^width: [\d.]+px; height: [\d.]+px;$/, styleType)
    assert.deepEqual(Object.keys(plus).filter((key) => /tint|filter/i.test(key)), [], styleType)
  })
})

test('rule 3: a name without a rendering mode is original', () => {
  eachStyle({ CYLTabBarItemImage: 'home', CYLTabBarItemIconColor: '#111111', CYLTabBarItemSelectedIconColor: '#222222' },
    ({ selected, normal, styleType }) => assert.deepEqual([normal.tint, selected.tint], ['', ''], styleType))
})
