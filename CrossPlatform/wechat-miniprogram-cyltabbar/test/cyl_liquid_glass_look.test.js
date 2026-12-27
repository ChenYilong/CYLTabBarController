// [EN] The Liquid Glass look against the iOS tab bar: the values the stylesheets give, resolved with the CSS cascade.
// [CN] 对照 iOS TabBar 的液态玻璃外观：按 CSS 层叠规则解析样式表给出的取值。
const test = require('node:test')
const assert = require('node:assert')
const fs = require('node:fs')
const path = require('node:path')

const read = (file) => fs.readFileSync(path.join(__dirname, '../src', file), 'utf8')
const rules = (file) => [...read(file).replace(/\/\*[\s\S]*?\*\//g, '').matchAll(/([^{}@;]+)\{([^{}]*)\}/g)]
  .flatMap(([, selectors, body]) => selectors.split(',').map((selector) => ({
    selector: selector.trim(),
    declarations: Object.fromEntries(body.split(';').filter((line) => line.includes(':'))
      .map((line) => [line.slice(0, line.indexOf(':')).trim(), line.slice(line.indexOf(':') + 1).trim()])),
  })))

/**
 * [EN] The winning value of `property` for an element with the classes `own` inside ancestors with the classes `above`
 *      (descendant and class selectors only; specificity = number of classes, then order).
 * [CN] 带有 `own` 类、且祖先带有 `above` 类的元素上 `property` 的生效值（仅支持后代与类选择器；优先级为类的数量，其次为顺序）。
 */
function computed(file, own, above, property) {
  let best
  for (const { selector, declarations } of rules(file)) {
    if (!(property in declarations) || !/^(\.[\w-]+)+( (\.[\w-]+)+)*$/.test(selector)) continue
    const compounds = selector.split(' ').map((compound) => compound.split('.').filter(Boolean))
    const last = compounds.pop()
    if (!last.every((name) => own.includes(name))) continue
    if (!compounds.flat().every((name) => above.includes(name))) continue
    const weight = compounds.flat().length + last.length
    if (!best || weight >= best.weight) best = { weight, value: declarations[property] }
  }
  return best && best.value
}

const alpha = (color) => Number(/rgba\([^)]*,\s*([\d.]+)\)/.exec(color)[1])
const BAR = 'cyl-tab-bar/index.wxss'
const ITEM = 'cyl-tab-bar-item/index.wxss'
const LENS = 'cyl-glass-lens/index.wxss'

test('the glass bar lets the page show through, with a light frost', () => {
  for (const own of [['cyl-style-liquidGlass'], ['cyl-style-liquidGlass', 'cyl-dark']]) {
    assert.ok(alpha(computed(BAR, own, [], 'background-color')) <= 0.6, own.join(' '))
    const blur = Number(/blur\(([\d.]+)px\)/.exec(computed(BAR, own, [], 'backdrop-filter'))[1])
    assert.ok(blur > 0 && blur <= 10, `blur ${blur}`)
  }
})

test('the glass bar has a bright rim inside an edge that a light page does not swallow', () => {
  assert.match(computed(BAR, ['cyl-style-liquidGlass'], [], 'box-shadow'), /inset 0 1px 0 rgba\(255, 255, 255, 0\.9\)/)
  assert.match(computed(BAR, ['cyl-style-liquidGlass'], [], 'border'), /rgba\(0, 0, 0,/)
  assert.match(computed(BAR, ['cyl-style-liquidGlass', 'cyl-dark'], [], 'box-shadow'), /inset 0 1px 0 rgba\(255, 255, 255,/)
})

test('the lens is 4 px inside the capsule and darker than a dark bar', () => {
  assert.match(read(LENS), /:host \{[^}]*top: 4px;[^}]*bottom: 4px;/)
  assert.match(computed(LENS, ['cyl-glass-lens', 'cyl-glass-lens-dark'], [], 'background-color'), /^rgba\(0, 0, 0,/)
})

test('a glass tab title has the label color, the selected one stays blue', () => {
  const title = (...state) => computed(ITEM, ['cyl-item-title'], ['cyl-item', 'cyl-item-style-liquidGlass', ...state], 'color')
  assert.equal(title(), '#000000')
  assert.equal(title('cyl-item-dark'), '#ffffff')
  assert.equal(title('cyl-item-selected'), '#0088ff')
  assert.equal(title('cyl-item-dark', 'cyl-item-selected'), '#0091ff')
})

test('the plus title on glass has the same colors as the tab titles', () => {
  const title = (bar, tab = []) => computed(BAR, ['cyl-title'], ['cyl-tab-bar', 'cyl-style-liquidGlass', ...bar, 'cyl-tab', ...tab], 'color')
  assert.equal(title([]), '#000000')
  assert.equal(title(['cyl-dark']), '#ffffff')
  assert.equal(title([], ['cyl-selected']), '#0088ff')
  assert.equal(title(['cyl-dark'], ['cyl-selected']), '#0091ff')
})

test('the flat bar keeps its own title colors', () => {
  assert.equal(computed(ITEM, ['cyl-item-title'], ['cyl-item', 'cyl-item-style-flat'], 'color'), '#8e8e93')
  assert.equal(computed(BAR, ['cyl-title'], ['cyl-tab-bar', 'cyl-style-default', 'cyl-tab'], 'color'), '#8e8e93')
})

// [EN] The values of docs/iOS-Liquid-Glass-Look.md (branch docs/ios-liquid-glass-reference, 6770c659d), measured at 402 pt. [CN] 取值来自 docs/iOS-Liquid-Glass-Look.md（分支 docs/ios-liquid-glass-reference，6770c659d），在 402 pt 宽度下测得。
/** [EN] `top` drawn over the opaque `under`, as [r, g, b]. [CN] 将 `top` 叠加在不透明的 `under` 上，结果为 [r, g, b]。 */
const over = (top, under) => {
  const [r, g, b, a] = /rgba\(([^)]*)\)/.exec(top)[1].split(',').map(Number)
  return [r, g, b].map((channel, i) => channel * a + under[i] * (1 - a))
}
const near = (actual, expected, tolerance, what) => actual.forEach((channel, i) =>
  assert.ok(Math.abs(channel - expected[i]) <= tolerance, `${what}: ${actual.map(Math.round)} is not ${expected}`))
const fill = (dark) => computed(BAR, dark ? ['cyl-style-liquidGlass', 'cyl-dark'] : ['cyl-style-liquidGlass'], [], 'background-color')
const lensFill = (dark) => computed(LENS, dark ? ['cyl-glass-lens', 'cyl-glass-lens-dark'] : ['cyl-glass-lens'], [], 'background-color')

test('the glass bar fill composites to the iOS bar colors', () => {
  near(over(fill(false), [249, 249, 250]), [246, 246, 248], 2, 'light bar')
  near(over(fill(false), [112, 106, 232]), [184, 178, 252], 14, 'light bar over purple (approximate)')
  near(over(fill(true), [0, 0, 0]), [32, 32, 32], 2, 'dark bar')
  near(over(fill(true), [23, 32, 58]), [50, 61, 92], 10, 'dark bar over blue (approximate)')
})

test('the lens composites to the iOS selected capsule colors', () => {
  near(over(lensFill(false), over(fill(false), [249, 249, 250])), [227, 227, 229], 2, 'light capsule')
  near(over(lensFill(true), [32, 32, 32]), [10, 10, 10], 2, 'dark capsule')
})

test('the dark rim is as bright as on iOS at the top and faint at the bottom', () => {
  const [top, bottom] = [...computed(BAR, ['cyl-style-liquidGlass', 'cyl-dark'], [], 'box-shadow').matchAll(/inset 0 -?1px 0 (rgba\([^)]*\))/g)].map((m) => m[1])
  near(over(top, [32, 32, 32]), [90, 90, 90], 3, 'top rim')
  near(over(bottom, [32, 32, 32]), [43, 43, 43], 3, 'bottom rim')
})

// [EN] 360 pt bar, 5 tabs: pitch 68.6, capsule 77, ends inset 4. [CN] 360 pt 宽、5 个 Tab：间距 68.6，胶囊 77，两端内缩 4。
test('the glass tabs and lens are spaced to give the iOS capsule width and height', () => {
  const [, side] = /^0 (\d+)px$/.exec(computed(BAR, ['cyl-style-liquidGlass'], [], 'padding'))
  const overhang = -parseFloat(/:host \{[^}]*left: (-?[\d.]+)px;/.exec(read(LENS))[1])
  assert.equal(parseFloat(/:host \{[^}]*right: (-?[\d.]+)px;/.exec(read(LENS))[1]), -overhang)
  // [EN] The 1rpx border is drawn 1 px wide on each side. [CN] 1rpx 边框每侧按 1 px 绘制。
  const pitch = (360 - 2 - 2 * side) / 5
  assert.equal(1 + Number(side) - overhang, 4, 'end inset')
  assert.ok(Math.abs(pitch - 68.6) <= 0.5, `pitch ${pitch}`)
  assert.ok(Math.abs(pitch + 2 * overhang - 77) <= 0.6, `capsule ${pitch + 2 * overhang}`)
  assert.equal(rules(BAR).find((rule) => rule.selector === '.cyl-style-liquidGlass > .cyl-tab').declarations.margin, '-1rpx 0')
})

test('a pressed glass item keeps its icon size and only its lens grows, as on iOS', () => {
  assert.equal(computed(ITEM, ['cyl-item-style-liquidGlass', 'cyl-item-pressed'], [], 'transform'), undefined)
  // [EN] The item sets the value, its lens reads it; no stacking change, so neighbors' icons and titles stay above the grown lens. [CN] 由 Item 设定取值、透镜读取；不改变层叠，因此相邻的图标与标题仍在放大的透镜之上。
  assert.equal(computed(ITEM, ['cyl-item-style-liquidGlass', 'cyl-item-pressed'], [], '--cyl-lens-transform'), 'scale(1.2, 1.3)')
  assert.equal(computed(ITEM, ['cyl-item-style-liquidGlass', 'cyl-item-pressed'], [], 'z-index'), undefined)
  assert.equal(computed(ITEM, ['cyl-item-glass-lens'], ['cyl-item-style-liquidGlass'], 'transform'), 'var(--cyl-lens-transform, none)')
})

// [EN] An inline color beats the stylesheet, and the animated icons are tinted with the title colors, so on glass the bar writes the iOS ones when the app set none. [CN] 内联颜色优先于样式表，且动画图标用标题颜色着色，因此 App 未配置时玻璃 TabBar 写入 iOS 的颜色。
test('on glass an unconfigured title and its animated icon get the iOS colors', () => {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, '../src/cyl-tab-bar/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const { cylItemModel } = require('../src/cyl-tab-bar-item/cyl_tab_bar_item_model')
  const item = (itemStyle, systemTheme, titleColor) => {
    const data = { ...definition.data }
    Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
    Object.assign(data, {
      itemStyle,
      configuration: { CYLTabBarControllerTabBarItemsAttributes: [{ CYLTabBarItemTitle: 'A' }, { CYLTabBarItemTitle: 'B', CYLTabBarItemTitleColor: titleColor }] },
    })
    const bar = {
      data, cylBadges: {}, cylCovers: {}, cylBadgeAttributes: {}, cylSystemTheme: systemTheme,
      setData(patch, callback) { Object.assign(this.data, patch); if (callback) callback() },
      selectComponent: () => null,
      triggerEvent() {},
      ...definition.methods,
      cylSyncLottie() {},
    }
    bar.cylRender()
    return bar.data.cylSlots[1].item
  }
  const colors = (...state) => {
    const model = cylItemModel(item(...state))
    return [model.animationIconTint, model.animationSelectedIconTint].map((color) => color.toUpperCase())
  }
  assert.deepEqual(colors('liquidGlass', 'light'), ['#000000', '#0088FF'])
  assert.deepEqual(colors('liquidGlass', 'dark'), ['#FFFFFF', '#0091FF'])
  assert.deepEqual(colors('flat', 'light'), ['#8E8E93', '#007AFF'])
  assert.deepEqual(colors('flat', 'dark'), ['#8E8E93', '#0A84FF'])
  assert.equal(colors('liquidGlass', 'light', '#FF0000')[0], '#FF0000')
})

// [EN] A tab directly in the capsule stretches; one in a wrapper (a scrolling row) keeps a definite height. [CN] 直接位于胶囊中的 Tab 拉伸；位于包装节点（滚动行）中的 Tab 保持确定的高度。
test('a glass tab keeps its height unless it is a direct child of the capsule', () => {
  const height = (selector) => rules(BAR).find((rule) => rule.selector === selector).declarations.height
  assert.equal(height('.cyl-style-liquidGlass .cyl-tab'), '62px')
  assert.equal(height('.cyl-style-liquidGlass > .cyl-tab'), 'auto')
})
