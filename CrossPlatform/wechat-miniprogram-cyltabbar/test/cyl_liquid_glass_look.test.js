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
  assert.equal(title(), '#1c1c1e')
  assert.equal(title('cyl-item-dark'), '#ffffff')
  assert.equal(title('cyl-item-selected'), '#007aff')
  assert.equal(title('cyl-item-dark', 'cyl-item-selected'), '#0a84ff')
})

test('the plus title on glass has the same colors as the tab titles', () => {
  const title = (bar, tab = []) => computed(BAR, ['cyl-title'], ['cyl-tab-bar', 'cyl-style-liquidGlass', ...bar, 'cyl-tab', ...tab], 'color')
  assert.equal(title([]), '#1c1c1e')
  assert.equal(title(['cyl-dark']), '#ffffff')
  assert.equal(title([], ['cyl-selected']), '#007aff')
  assert.equal(title(['cyl-dark'], ['cyl-selected']), '#0a84ff')
})

test('the flat bar keeps its own title colors', () => {
  assert.equal(computed(ITEM, ['cyl-item-title'], ['cyl-item', 'cyl-item-style-flat'], 'color'), '#8e8e93')
  assert.equal(computed(BAR, ['cyl-title'], ['cyl-tab-bar', 'cyl-style-default', 'cyl-tab'], 'color'), '#8e8e93')
})

test('a pressed glass item swells, as on iOS', () => {
  const scale = /scale\(([\d.]+)\)/.exec(computed(ITEM, ['cyl-item-style-liquidGlass', 'cyl-item-pressed'], [], 'transform'))
  assert.ok(Number(scale[1]) > 1)
})

// [EN] An inline color beats the stylesheet, so on glass the bar writes only a title color the app configured. [CN] 内联颜色优先于样式表，因此玻璃上 TabBar 只写入 App 配置的标题颜色。
test('on glass an unconfigured unselected title color is left to the stylesheet', () => {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, '../src/cyl-tab-bar/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const color = (itemStyle, titleColor) => {
    const data = { ...definition.data }
    Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
    Object.assign(data, {
      itemStyle,
      configuration: { CYLTabBarControllerTabBarItemsAttributes: [{ CYLTabBarItemTitle: 'A' }, { CYLTabBarItemTitle: 'B', CYLTabBarItemTitleColor: titleColor }] },
    })
    const bar = {
      data, cylBadges: {}, cylCovers: {}, cylBadgeAttributes: {},
      setData(patch, callback) { Object.assign(this.data, patch); if (callback) callback() },
      selectComponent: () => null,
      triggerEvent() {},
      ...definition.methods,
      cylSyncLottie() {},
    }
    bar.cylRender()
    return bar.data.cylSlots[1].item.titleTextAttributes.normal.color
  }
  assert.equal(color('liquidGlass'), '')
  assert.equal(color('flat'), '#8E8E93')
  assert.equal(color('liquidGlass', '#FF0000').toUpperCase(), '#FF0000')
})

// [EN] A tab directly in the capsule stretches; one in a wrapper (a scrolling row) keeps a definite height. [CN] 直接位于胶囊中的 Tab 拉伸；位于包装节点（滚动行）中的 Tab 保持确定的高度。
test('a glass tab keeps its height unless it is a direct child of the capsule', () => {
  const height = (selector) => rules(BAR).find((rule) => rule.selector === selector).declarations.height
  assert.equal(height('.cyl-style-liquidGlass .cyl-tab'), '62px')
  assert.equal(height('.cyl-style-liquidGlass > .cyl-tab'), 'auto')
})
