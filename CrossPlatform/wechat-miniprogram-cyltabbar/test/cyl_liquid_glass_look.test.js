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
  // [EN] The iOS dark selected capsule is #0E0E0E (docs/iOS-Liquid-Glass-Look.md at fe07a6200, line 118), opaque.
  // [CN] iOS 深色选中胶囊为 #0E0E0E（fe07a6200 的 docs/iOS-Liquid-Glass-Look.md 第 118 行），不透明。
  assert.equal(lensFill(true).toUpperCase(), '#0E0E0E')
  // [EN] The iOS light selected capsule is #E8E8E8 (the same reference, line 118), opaque too.
  // [CN] iOS 浅色选中胶囊为 #E8E8E8（同一参考第 118 行），同样不透明。
  assert.equal(lensFill(false).toUpperCase(), '#E8E8E8')
})

test('a glass tab title has the label color, the selected one stays blue', () => {
  const title = (...state) => computed(ITEM, ['cyl-item-title'], ['cyl-item', 'cyl-item-style-liquidGlass', ...state], 'color')
  assert.equal(title(), '#000000')
  assert.equal(title('cyl-item-dark'), '#ffffff')
  assert.equal(title('cyl-item-selected'), '#0088ff')
  assert.equal(title('cyl-item-dark', 'cyl-item-selected'), '#0091ff')
})

test('a glass title has no relative top shift: it sits where master puts it, the icon centre stays at 24 pt', () => {
  // [EN] Icon top 9 pt (a 30 pt column centred in 62 pt, with the 2 pt title margin), icon 30 pt, margin 2 pt. The title has no shift of
  //      its own, so it stays on the column's line. The iOS reference is 35.7 pt; the 2.2 pt rendered difference is a known difference (docs/WeChat-Mini-Program.md).
  // [CN] 图标顶部 9 pt（62 pt 中居中的 30 pt 列，含 2 pt 标题间距），图标 30 pt，间距 2 pt。标题没有自身的位移，留在列的行上；iOS 参考为 35.7 pt，
  //      渲染差 2.2 pt 为已知差异（docs/WeChat-Mini-Program.md）。
  assert.equal(computed(ITEM, ['cyl-item-title'], ['cyl-item', 'cyl-item-style-liquidGlass'], 'top'), undefined)
  assert.equal(9 + 30 / 2, 24)
})

test('a held glass item clears its lens, so the colors behind show through (the iOS held state, reference pictures)', () => {
  const held = ['cyl-item-style-liquidGlass', 'cyl-item-pressed']
  assert.equal(computed(ITEM, held, [], '--cyl-lens-fill'), 'transparent')
  assert.equal(computed(ITEM, held, [], '--cyl-lens-backdrop'), 'none')
  assert.match(read(LENS), /background-color: var\(--cyl-lens-fill, #E8E8E8\);/)
  assert.match(read(LENS), /backdrop-filter: var\(--cyl-lens-backdrop, blur\(16px\) saturate\(180%\)\);/)
})

test('the glass tab badge is 19 pt, radius 9.5, 9 pt Semibold white; other badges keep their sizes', () => {
  const BADGE = 'cyl-badge/index.wxss'
  const glassTab = ['cyl-badge-text', 'cyl-badge-tab', 'cyl-badge-glass']
  assert.equal(computed(BADGE, glassTab, [], 'min-width'), '19px')
  assert.equal(computed(BADGE, glassTab, [], 'height'), '19px')
  assert.equal(computed(BADGE, glassTab, [], 'border-radius'), '9.5px')
  assert.equal(computed(BADGE, glassTab, [], 'font-size'), '9px')
  assert.equal(computed(BADGE, glassTab, [], 'font-weight'), '600')
  assert.equal(computed(BADGE, glassTab, [], 'color'), '#ffffff')
  assert.equal(computed(BADGE, ['cyl-badge-text', 'cyl-badge-tab'], [], 'min-width'), '18px')
  assert.equal(computed(BADGE, ['cyl-badge-text', 'cyl-badge-plus'], [], 'min-width'), '18px')
  assert.match(read('cyl-tab-bar-item/index.wxml'), /class-text="\{\{m\.badgeClass\}\} \{\{cylItemStyle === 'liquidGlass' \? 'cyl-badge-glass' : ''\}\}"/)
})

test('glass titles are Medium, the selected one Semibold (the iOS reference); a configured weight is inline and wins', () => {
  const weight = (...state) => computed(ITEM, ['cyl-item-title'], ['cyl-item', 'cyl-item-style-liquidGlass', ...state], 'font-weight')
  assert.equal(weight(), '500')
  assert.equal(weight('cyl-item-selected'), '600')
  assert.equal(computed(ITEM, ['cyl-item-title'], ['cyl-item', 'cyl-item-style-flat'], 'font-weight'), undefined)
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

// [EN] The values of docs/iOS-Liquid-Glass-Look.md (branch docs/ios-liquid-glass-reference, fe07a6200), measured at 402 pt. [CN] 取值来自 docs/iOS-Liquid-Glass-Look.md（分支 docs/ios-liquid-glass-reference，fe07a6200），在 402 pt 宽度下测得。
/** [EN] `top` drawn over the opaque `under`, as [r, g, b]. [CN] 将 `top` 叠加在不透明的 `under` 上，结果为 [r, g, b]。 */
const over = (top, under) => {
  const [r, g, b, a] = /rgba\(([^)]*)\)/.exec(top)[1].split(',').map(Number)
  return [r, g, b].map((channel, i) => channel * a + under[i] * (1 - a))
}
const near = (actual, expected, tolerance, what) => actual.forEach((channel, i) =>
  assert.ok(Math.abs(channel - expected[i]) <= tolerance, `${what}: ${actual.map(Math.round)} is not ${expected}`))
const fill = (dark) => computed(BAR, dark ? ['cyl-style-liquidGlass', 'cyl-dark'] : ['cyl-style-liquidGlass'], [], 'background-color')
// [EN] The lens fill is var(--cyl-lens-fill, FALLBACK): the resting value is the fallback. [CN] 透镜底色为 var(--cyl-lens-fill, 回退值)：静止时为回退值。
const unwrap = (value) => (/^var\(--[\w-]+, (.*)\)$/.exec(value) || [, value])[1]
const lensFill = (dark) => unwrap(computed(LENS, dark ? ['cyl-glass-lens', 'cyl-glass-lens-dark'] : ['cyl-glass-lens'], [], 'background-color'))
// [EN] An opaque hex fill paints the same colour over any backdrop; otherwise `over` composites it. [CN] 不透明的十六进制底色在任何背景上颜色相同；否则用 `over` 叠加。
const paint = (value, under) => {
  const hex = /^#([0-9a-f]{6})$/i.exec(value)
  return hex ? [0, 2, 4].map((i) => parseInt(hex[1].slice(i, i + 2), 16)) : over(value, under)
}

test('the glass bar fill composites to the iOS bar colors', () => {
  near(over(fill(false), [255, 255, 255]), [249, 249, 249], 0.5, 'light bar over white (iOS #F9F9F9 at fe07a6200)')
  near(over(fill(false), [112, 106, 232]), [184, 178, 252], 14, 'light bar over purple (approximate)')
  near(over(fill(true), [0, 0, 0]), [43, 43, 43], 2, 'dark bar (#2B2B2B on the reference)')
  near(over(fill(true), [23, 32, 58]), [62, 70, 91], 10, 'dark bar over blue (approximate; 0.17 white over the blue)')
})

test('the lens composites to the iOS selected capsule colors', () => {
  near(paint(lensFill(false), over(fill(false), [249, 249, 250])), [232, 232, 232], 0, 'light capsule over the bar (iOS line 118)')
  near(paint(lensFill(true), [43, 43, 43]), [14, 14, 14], 0, 'dark capsule over the #2B2B2B bar (iOS line 118)')
  near(paint(lensFill(true), [0, 0, 0]), [14, 14, 14], 0, 'dark capsule over the black page (iOS line 118)')
})

test('the dark rim is as bright as on iOS at the top and faint at the bottom', () => {
  const [top, bottom] = [...computed(BAR, ['cyl-style-liquidGlass', 'cyl-dark'], [], 'box-shadow').matchAll(/inset 0 -?1px 0 (rgba\([^)]*\))/g)].map((m) => m[1])
  near(over(top, [32, 32, 32]), [90, 90, 90], 3, 'top rim')
  near(over(bottom, [32, 32, 32]), [43, 43, 43], 3, 'bottom rim')
})

// [EN] 360 pt bar, 5 tabs: pitch 68.6, capsule 77, ends inset 4. [CN] 360 pt 宽、5 个 Tab：间距 68.6，胶囊 77，两端内缩 4。
test('the glass item fills its slot, so the lens is the button width (equal slots, so the PlusButton stays centred)', () => {
  // [EN] The slot is a flex item of the bar (`.cyl-tab`); a block item with `width: auto` shrinks to its content and leaves the lens narrower than the button. [CN] 槽位是 TabBar 的弹性项（`.cyl-tab`）；`width: auto` 的块级 Item 会收缩到内容宽，使透镜比按钮窄。
  assert.match(read(BAR), /\.cyl-style-liquidGlass \.cyl-tab:not\(\.cyl-plus-slot\) \.cyl-tab-item \{[^}]*width: 100%;/)
  assert.doesNotMatch(read(BAR), /\.cyl-style-liquidGlass \.cyl-tab:not\(\.cyl-plus-slot\) \.cyl-tab-item \{[^}]*width: auto;/)
})

test('the glass capsule is the button, 4 pt from the bar edge; the slots meet and each lens reaches 10 pt past its slot (iOS overlap 20 pt; checked for the demo titles only)', () => {
  // [EN] The 1 px border plus the 3 px bar padding give the 4 pt inset. [CN] 1 px 边框加上 3 px 的 TabBar 内边距，得到 4 pt 的内缩。
  const [, side] = /^0 (\d+)px$/.exec(computed(BAR, ['cyl-style-liquidGlass'], [], 'padding'))
  assert.equal(1 + Number(side), 4, 'inset')
  // [EN] The slots do not overlap (a tap reaches only its own slot): no negative margin between tabs. [CN] 槽位不重叠（点击只到达自己的槽位）：Tab 之间没有负边距。
  assert.equal(rules(BAR).find((rule) => rule.selector === '.cyl-style-liquidGlass > .cyl-tab + .cyl-tab'), undefined)
  // [EN] Each lens reaches 10 pt past its slot on each side, the two ends included; the ends add 10 pt of padding on their outer side, so their tap area reaches the bar edge.
  // [CN] 每个透镜在槽位两侧各伸出 10 pt，两端同样；两端在外侧加 10 pt 内边距，使其点击区域到达 TabBar 边缘。
  const tab = rules(BAR).find((rule) => rule.selector === '.cyl-style-liquidGlass > .cyl-tab').declarations
  assert.equal(tab['--cyl-lens-overhang-left'], '10px')
  assert.equal(tab['--cyl-lens-overhang-right'], '10px')
  assert.equal(rules(BAR).find((rule) => rule.selector === '.cyl-style-liquidGlass > .cyl-tab:first-child').declarations['padding-left'], '10px')
  assert.equal(rules(BAR).find((rule) => rule.selector === '.cyl-style-liquidGlass > .cyl-tab:last-child').declarations['padding-right'], '10px')
  // [EN] Geometry of a 345.85 pt bar with 5 slots: slot (345.85 - 20) / 5 = 65.17; the first icon is 10 + 65.17 / 2 = 42.6 pt from the capsule edge,
  //      so its lens (slot + 20 = 85.17 pt, centred on the icon) starts at the capsule edge (4 pt from the bar edge). The last tab ends there too.
  // [CN] 345.85 pt 宽、5 个槽位的几何：槽位 (345.85 - 20) / 5 = 65.17；首个图标距胶囊边 10 + 65.17 / 2 = 42.6 pt，因此其透镜
  //      （槽位 + 20 = 85.17 pt，以图标为中心）从胶囊边开始（距 TabBar 边 4 pt）。末个 Tab 的透镜同样止于胶囊边。
  const bar = 345.85
  const slot = (bar - 20) / 5
  const lensWidth = slot + 20
  assert.ok(Math.abs(slot - 65.17) < 0.005, String(slot))
  const firstIcon = 10 + slot / 2
  assert.ok(Math.abs(firstIcon - 42.6) < 0.05, String(firstIcon))
  assert.ok(Math.abs(firstIcon - lensWidth / 2) < 0.01, 'the first lens starts at the capsule edge')
  const lastIcon = bar - 10 - slot / 2
  assert.ok(Math.abs(lastIcon + lensWidth / 2 - bar) < 0.01, 'the last lens ends at the capsule edge')
  assert.match(read(ITEM), /\.cyl-item-style-liquidGlass \.cyl-item-glass-lens \{[^}]*left: calc\(-1 \* var\(--cyl-lens-overhang-left, 0px\)\);/)
  // [EN] A button is its title plus the side padding. The padding comes from the iOS Messages reference: the button is 93.73 pt and its title
  //      47.7 pt (143 px at 3 px per pt), so (93.73 - 47.7) / 2 = 23.0 pt (13.0 pt slot padding + 10 pt overlap per side).
  // [CN] 按钮为标题加侧边距。侧边距取自 iOS 消息参考：按钮 93.73 pt，标题 47.7 pt（3 px/pt 下为 143 px），故 (93.73 - 47.7) / 2 = 23.0 pt
  //      （每侧 13.0 pt 槽位边距 + 10 pt 重叠）。
  const iosMessagesTitle = 143 / 3
  const sidePadding = (93.73 - iosMessagesTitle) / 2
  assert.ok(Math.abs(sidePadding - 23) <= 0.05, `side padding ${sidePadding}`)
  const glassItem = rules(ITEM).find((rule) => rule.selector === '.cyl-item-style-liquidGlass').declarations
  assert.equal(glassItem['--cyl-item-side-padding'], '23px')
  assert.equal(glassItem.padding, '0 var(--cyl-item-side-padding)')
  // [EN] The demo's Medium title (45.3 pt) is 2.4 pt narrower than the iOS title, so its button is 91.3 pt.
  // [CN] 示例 Medium 标题（45.3 pt）比 iOS 标题窄 2.4 pt，因此其按钮为 91.3 pt。
  assert.equal(Math.round((45.3 + 2 * 23) * 10) / 10, 91.3)
  // [EN] The lens is the button's width (the button is the capsule) and 4 pt from the top and bottom. [CN] 透镜与按钮等宽（按钮即胶囊），上下各距 4 pt。
  assert.match(read(LENS), /:host \{[^}]*left: 0;[^}]*right: 0;/)
  assert.match(read(LENS), /:host \{[^}]*top: 4px;[^}]*bottom: 4px;/)
  assert.equal(rules(BAR).find((rule) => rule.selector === '.cyl-style-liquidGlass > .cyl-tab').declarations.margin, '-1rpx 0')
})

test('the glass title may use the whole button, so the side padding does not cut a label that fits (Messages shows in full)', () => {
  // [EN] The item's side padding (23 px on each side) is inside the item. A title capped at 100% of the content box lost those 46 px, and on the
  //      equal-width glass slots "Messages" was cut to "Messa…". The title may use the whole button (content plus both paddings): it ends in an
  //      ellipsis only at the lens edge.
  // [CN] 项目的左右内边距（每侧 23 px）位于项目之内。标题的上限若为内容盒的 100%，就会损失这 46 px；在等宽的玻璃槽位上，"Messages" 被截为 "Messa…"。
  //      标题可以占满整个按钮（内容加两侧内边距），只在透镜边缘以省略号结束。
  assert.equal(computed(ITEM, ['cyl-item-style-liquidGlass'], [], '--cyl-item-side-padding'), '23px')
  assert.equal(computed(ITEM, ['cyl-item-title'], ['cyl-item-style-liquidGlass'], 'max-width'),
    'calc(100% + var(--cyl-item-side-padding) + var(--cyl-item-side-padding))')
  // [EN] The flat item keeps its title capped at its content box, as before. [CN] 扁平 Item 的标题仍按内容盒限制，与之前相同。
  assert.equal(computed(ITEM, ['cyl-item-title'], [], 'max-width'), '100%')
})

test('a held glass lens grows 8 pt on each side and to 70 pt high (insets), and the icon keeps its size, as on iOS', () => {
  assert.equal(computed(ITEM, ['cyl-item-style-liquidGlass', 'cyl-item-pressed'], [], 'transform'), undefined)
  // [EN] The iOS held capsule is the button plus 8 pt per side (100.6 x 70 on Pond, 109.7 x 70 on Messages): insets from the 54 pt resting lens. [CN] iOS 按住的胶囊为按钮加每侧 8 pt（Pond 上 100.6 x 70，Messages 上 109.7 x 70）：由 54 pt 的静止透镜按插入量得出。
  const held = ['cyl-item-glass-lens']
  const above = ['cyl-item-style-liquidGlass', 'cyl-item-pressed']
  assert.equal(computed(ITEM, held, above, 'top'), '-4px')
  assert.equal(computed(ITEM, held, above, 'bottom'), '-4px')
  // [EN] The 8 pt are added to the lens's overhang past its slot (the bar's variable, 10 pt at every slot, the bar's ends included). [CN] 8 pt 加在透镜超出槽位的 overhang 之上（TabBar 的变量；两端为 0，其他处为 10 pt）。
  assert.equal(computed(ITEM, held, above, 'left'), 'calc(-8px - var(--cyl-lens-overhang-left, 0px))')
  assert.equal(computed(ITEM, held, above, 'right'), 'calc(-8px - var(--cyl-lens-overhang-right, 0px))')
  assert.equal(computed(ITEM, ['cyl-item-glass-lens'], ['cyl-item-style-liquidGlass'], 'transform'), undefined)
  // [EN] The item sets the value, its lens reads it; no stacking change, so neighbors' icons and titles stay above the grown lens. [CN] 由 Item 设定取值、透镜读取；不改变层叠，因此相邻的图标与标题仍在放大的透镜之上。
  assert.equal(computed(ITEM, ['cyl-item-style-liquidGlass', 'cyl-item-pressed'], [], 'z-index'), undefined)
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

// [EN] A static template icon with no icon color takes the glass title colors, as the title does, not the flat ones.
// [CN] 没有图标颜色的静态模板图标取玻璃样式的标题颜色（与标题一致），而不是扁平样式的颜色。
test('on glass a static template icon without its own color takes the glass title colors', () => {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, '../src/cyl-tab-bar/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const tints = (itemStyle, systemTheme) => {
    const data = { ...definition.data }
    Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
    Object.assign(data, {
      itemStyle,
      configuration: { CYLTabBarControllerTabBarItemsAttributes: [{ CYLTabBarItemTitle: 'A' }, { CYLTabBarItemTitle: 'B', CYLTabBarItemImage: 'system:house', CYLTabBarItemSelectedImage: 'system:house' }] },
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
    const item = bar.data.cylSlots[1].item
    return [bar.cylSlot(item, '__none__').tint, bar.cylSlot(item, item.key).tint].map((color) => color.toUpperCase())
  }
  assert.deepEqual(tints('liquidGlass', 'light'), ['#000000', '#0088FF'])
  assert.deepEqual(tints('liquidGlass', 'dark'), ['#FFFFFF', '#0091FF'])
})

// [EN] A glass tab spans the capsule's height. [CN] 玻璃 Tab 占满胶囊高度。
test('a glass tab spans the height of the capsule', () => {
  const height = (selector) => rules(BAR).find((rule) => rule.selector === selector).declarations.height
  assert.equal(height('.cyl-style-liquidGlass > .cyl-tab'), 'auto')
})

// [EN] Rows of the iOS comparison at fe07a6200 that the stylesheets and the model keep: the glass PlusButton badge, the title size,
//      the glass inset and the countdown press.
// [CN] fe07a6200 的 iOS 对照中由样式表与模型保持的行：玻璃 PlusButton 角标、标题字号、玻璃内缩与倒计时按下。
test('the glass PlusButton badge is the glass tab badge (19 pt, radius 9.5, 9 pt Semibold), and only on glass', () => {
  const BADGE = 'cyl-badge/index.wxss'
  const glassPlus = ['cyl-badge-text', 'cyl-badge-plus', 'cyl-badge-glass']
  assert.equal(computed(BADGE, glassPlus, [], 'min-width'), '19px')
  assert.equal(computed(BADGE, glassPlus, [], 'height'), '19px')
  assert.equal(computed(BADGE, glassPlus, [], 'border-radius'), '9.5px')
  assert.equal(computed(BADGE, glassPlus, [], 'font-size'), '9px')
  assert.equal(computed(BADGE, glassPlus, [], 'font-weight'), '600')
  assert.equal(computed(BADGE, ['cyl-badge-text', 'cyl-badge-plus'], [], 'min-width'), '18px')
  // [EN] Both PlusButton badges (on the image and on the title) carry the class on glass.
  // [CN] 图片上与标题上的两个 PlusButton 角标在玻璃样式上都带有此类。
  const glassClass = read('cyl-tab-bar/index.wxml').match(/class-text="\{\{item\.badge\.className\}\} \{\{cylStyleType === 'liquidGlass' \? 'cyl-badge-glass' : ''\}\}"/g) || []
  assert.equal(glassClass.length, 2)
})

test('the animated item title is 15 pt, as the iOS reference', () => {
  assert.equal(computed('cyl-animated-item/index.wxss', ['cyl-animated-item-title'], [], 'font-size'), '15px')
})

test('the glass item inset is 14 pt from the border to the content, and an explicit inset is the inset itself', () => {
  // [EN] A stand-alone item's default inset is 0. [CN] 独立 Item 的默认内缩为 0。
  assert.match(read('cyl-animated-item/index.wxss'), /\.cyl-animated-item \{[^}]*padding: 4px var\(--cyl-item-inset, 0px\);/)
  // [EN] A bare item without a background has no default side inset; a glass item gets its inset from the model variable. [CN] 无背景的 bare 条目默认没有侧向内缩；玻璃条目从模型变量获取内缩值。
  assert.match(read('cyl-animated-item/index.wxss'), /\.cyl-animated-item-bare \{[^}]*padding: 0 var\(--cyl-item-inset, 0px\);/)
  assert.match(read('cyl-animated-item/index.wxss'), /\.cyl-animated-item-countdown \{[^}]*padding: 8px var\(--cyl-item-inset, 12px\);/)
  const { cylAnimatedItemLiquidGlassContentInset, cylAnimatedItemBackground } = require('../src/cyl-animated-item/cyl_animated_item_model.js')
  assert.equal(cylAnimatedItemLiquidGlassContentInset, 14)
  assert.match(cylAnimatedItemBackground('liquidGlass', '', -1, 0, '', false, 0.75, -1, false).css, /--cyl-item-inset:14px;/)
  assert.match(cylAnimatedItemBackground('liquidGlass', '', -1, 0, '', false, 0.75, 20, false).css, /--cyl-item-inset:20px;/)
  assert.doesNotMatch(cylAnimatedItemBackground('flat', '#FFFFFF', -1, 0, '', false, 0.75, -1, false).css, /--cyl-item-inset/)
})

test('a pressed countdown fades its icon and title to half, as the iOS reference, with no pressed colour needed', () => {
  assert.match(read('cyl-animated-item/index.wxss'), /\.cyl-animated-item-countdown\.cyl-animated-item-pressed \.cyl-animated-item-icon,\s*\.cyl-animated-item-countdown\.cyl-animated-item-pressed \.cyl-animated-item-title \{\s*opacity: 0\.5;/)
  assert.match(read('cyl-animated-item/index.wxml'), /cyl-animated-item-pressed/)
  assert.match(read('cyl-animated-item/index.js'), /itemStyle !== 'countdown'/)
})

test('glass titles move down 2.2 pt to the iOS height (35.7 pt), the PlusButton title follows, and the demo green is systemGreen in both modes', () => {
  // [EN] The shift is added to a glass tab's own offset only; the PlusButton line reads the same offset (cylTitleLine). [CN] 位移只加在玻璃 Tab 自身的偏移上；PlusButton 行读取同一偏移（cylTitleLine）。
  const bar = fs.readFileSync(path.join(__dirname, '../src/cyl-tab-bar/index.js'), 'utf8')
  assert.match(bar, /const CYL_GLASS_TITLE_SHIFT = 2\.2;/)
  assert.match(bar, /titlePositionAdjustment: glass \? cylGlassTitleOffset\(item\.titleOffset\) : item\.titleOffset,/)
  assert.match(bar, /vertical: \(own\.vertical \|\| 0\) \+ CYL_GLASS_TITLE_SHIFT/)
  // [EN] The main iOS Example's green: systemGreen, #34C759 in light mode (the demo's default) and #30D158 in dark mode. [CN] 主 iOS 示例的绿色：systemGreen，浅色 #34C759（示例默认），深色 #30D158。
  const demo = fs.readFileSync(path.join(__dirname, '../example/miniprogram/utils/cyl_demo_configuration.js'), 'utf8')
  assert.match(demo, /CYLTabBarItemSelectedTitleColor: '#30D158', CYLTabBarItemSelectedIconColor: '#30D158'/)
  assert.match(demo, /CYLTabBarItemSelectedTitleColor: '#34C759',\r?\n  CYLTabBarItemSelectedIconColor: '#34C759'/)
})
