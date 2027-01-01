/**
 * [EN] The card's template and stylesheet, read as tables: every attribute the doc's behaviour rests on (the menu roles, the scroll box, the
 *      veil that eats touches, the closing classes, the row accessories) and every value of docs/Tab-Card.md that is a number in the stylesheet
 *      (the icon box, the dot, the fade durations, the opening scale, the blur, the colours of both modes). A row of a table names the doc
 *      value, so a changed number fails with its reason. Run: `npm test`.
 * [CN] 卡片的模板与样式表，按表格读取：文档行为所依赖的每个属性（菜单角色、滚动框、吞掉触摸的遮罩、关闭用的类、行的附件）以及
 *      docs/Tab-Card.md 中在样式表里是数字的每个值（图标框、圆点、淡出时长、打开缩放、模糊、两种模式的颜色）。表中每一行都写明文档值，
 *      因此数字一变就会带着原因失败。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { cardLoad, cardMount, DIR } = require('./helpers/cyl_card_harness')
const wxml = require('./helpers/wxml')
const { declarations } = require('./helpers/wxss')
const { CARD, cardTheme } = require('../src/cyl-tab-card/cyl_tab_card')

const CSS = path.join(DIR, 'index.wxss')
const RAW_CSS = fs.readFileSync(CSS, 'utf8')
const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
const norm = (value) => String(value).replace(/\s+/g, ' ').trim()
const byClass = (name) => wxml.find(tree, (node) => (node.attrs.class || '').split(/\s+/).includes(name))

test('the template, as a table: element by class, the attributes the doc\'s behaviour rests on', () => {
  const TABLE = [
    ['cyl-card-veil', { bindtap: 'cylOnVeil', catchtouchmove: 'cylOnTouchMove', 'aria-hidden': 'true' }, 'the veil closes on a tap, eats the page\'s scroll, and is no screen reader target'],
    ['cyl-card-veil', { class: 'cyl-card-veil {{closing ? \'cyl-card-veil-out\' : \'cyl-card-veil-in\'}}' }, 'the veil fades in 200 ms and out 150 ms by the closing flag'],
    ['cyl-card-surface', { 'aria-role': 'menu', class: 'cyl-card-surface {{closing ? \'cyl-card-out\' : \'cyl-card-in\'}}' }, 'the card is a menu, opaque in every style, in or out by the closing flag'],
    ['cyl-card-scroll', { 'scroll-y': '{{true}}', enhanced: '{{true}}', 'show-scrollbar': '{{false}}', bounces: '{{false}}', style: 'max-height: {{frame.maxHeight}}px;' }, 'a card taller than its room scrolls by itself: no bars, no bounce, the height the layout gave'],
    ['cyl-card-row', { 'aria-role': 'menuitem', 'aria-label': '{{item.label}}', 'aria-disabled': '{{!item.enabled}}', bindtap: 'cylOnRow', 'wx:key': 'key', 'data-key': '{{item.key}}' }, 'a row is a menu item with its spoken label and disabled state'],
    ['cyl-card-row', { class: 'cyl-card-row {{item.hasIcon ? \'\' : \'cyl-card-row-plain\'}} {{item.accessory === \'none\' ? \'\' : \'cyl-card-row-accessory\'}} {{item.enabled ? \'\' : \'cyl-card-row-disabled\'}}', 'hover-class': '{{item.enabled ? \'cyl-card-row-pressed\' : \'none\'}}' }, 'plain without an icon, a pressed look only for an enabled row, 0.4 opacity for a disabled one'],
    ['cyl-card-icon', { 'aria-hidden': 'true' }, 'the icon is decoration: the row\'s label speaks'],
    ['cyl-card-title', { 'aria-hidden': 'true' }, 'the title is spoken once, by the row'],
    ['cyl-card-dot', { 'wx:if': '{{item.accessory === \'dot\'}}', 'aria-hidden': 'true' }, 'the unread dot is drawn only for the dot accessory'],
    ['cyl-card-check', { 'wx:elif': '{{item.accessory === \'check\'}}', 'aria-hidden': 'true' }, 'the check mark only for the current row'],
    ['cyl-card-create', { 'wx:if': '{{item.isCreate}}' }, 'a create row draws its icon by itself'],
    ['cyl-card-tint', { 'wx:else': true }, 'any other icon is tinted by the text colour'],
    ['cyl-card-image', { src: '{{item.image}}', style: '{{item.tintStyle}}', mode: 'aspectFit' }, 'the image is shifted out of its box and its shadow comes back as the tint'],
  ]
  TABLE.forEach(([name, attrs, reason]) => {
    const node = byClass(name)
    assert.ok(node, `${name} is drawn (${reason})`)
    Object.entries(attrs).forEach(([key, value]) => {
      if (value === true) assert.ok(key in node.attrs, `${name} ${key}: ${reason}`)
      else assert.equal(norm(node.attrs[key]), norm(value), `${name} ${key}: ${reason}`)
    })
  })
})

test('the stylesheet, as a table: selector, property, value of the doc', () => {
  const TABLE = [
    ['.cyl-card-surface', 'overflow', 'hidden', 'the radius clips the rows'],
    ['.cyl-card-surface', 'box-sizing', 'border-box', 'the width is the width'],
    ['.cyl-card-row', 'display', 'flex', 'icon, title and accessory in a row'],
    ['.cyl-card-row', 'align-items', 'center', 'centred on the row\'s middle'],
    ['.cyl-card-row-pressed', 'background-color', 'var(--cyl-card-pressed)', 'the pressed look of a row: the gray fill at 20 % light, 36 % dark'],
    ['.cyl-card-check::after', 'border-right', '2px solid var(--cyl-card-text)', 'the check mark is in the title colour'],
    ['.cyl-card-check::after', 'border-bottom', '2px solid var(--cyl-card-text)', 'the check mark is in the title colour'],
    ['.cyl-card-create::before', 'background-color', 'var(--cyl-card-plus)', 'the plus of the create icon is the card fill'],
    ['.cyl-card-row-disabled', 'opacity', '0.4', 'a disabled row is dimmed'],
    ['.cyl-card-row-plain', 'padding-inline-start', '23.6px', 'a row without an icon starts its title box at 23.6'],
    ['.cyl-card-row-plain .cyl-card-title', 'margin-inline-start', '0', 'and the title has no icon gap on top of it (23.6, not 38.1)'],
    ['.cyl-card-icon', 'width', '24px', 'the icon box is 24 pt'],
    ['.cyl-card-icon', 'height', '24px', 'the icon box is 24 pt'],
    ['.cyl-card-icon', 'flex', 'none', 'the icon never shrinks'],
    ['.cyl-card-tint', 'overflow', 'hidden', 'the shifted image is clipped to its box'],
    ['.cyl-card-image', 'transform', 'translateX(-200px)', 'the image is 200 px out of its box; the drop shadow brings it back'],
    ['.cyl-card-create', 'border-radius', '50%', 'a filled circle'],
    ['.cyl-card-create', 'background-color', 'var(--cyl-card-text)', 'in the text colour'],
    ['.cyl-card-create::before', 'width', '12px', 'the plus: 12 by 2'],
    ['.cyl-card-create::before', 'height', '2px', 'the plus: 12 by 2'],
    ['.cyl-card-create::after', 'width', '2px', 'the plus: 2 by 12'],
    ['.cyl-card-create::after', 'height', '12px', 'the plus: 2 by 12'],
    ['.cyl-card-title', 'flex', '1', 'the title takes the rest'],
    ['.cyl-card-title', 'min-width', '0', 'and can shrink below its text'],
    ['.cyl-card-title', 'overflow', 'hidden', 'a long title is cut'],
    ['.cyl-card-title', 'text-overflow', 'ellipsis', 'with an ellipsis'],
    ['.cyl-card-title', 'white-space', 'nowrap', 'on one line'],
    ['.cyl-card-dot', 'width', '9.6px', 'the dot is 9.6 across'],
    ['.cyl-card-dot', 'height', '9.6px', 'the dot is 9.6 across'],
    ['.cyl-card-dot', 'margin-inline-start', '20.95px', 'the dot\'s centre is 32.25 from the trailing border'],
    ['.cyl-card-dot', 'margin-inline-end', '2.95px', 'the dot\'s centre is 32.25 from the trailing border'],
    ['.cyl-card-dot', 'background-color', 'var(--cyl-card-dot)', 'the accent colour'],
    ['.cyl-card-check', 'width', '9.6px', 'the check mark shares the dot\'s box'],
    ['.cyl-card-check', 'margin-inline-start', '20.95px', 'and its margins'],
    ['.cyl-card-in', 'animation', 'cyl-card-in 200ms ease-out both', 'opens in 200 ms, ease-out'],
    ['.cyl-card-out', 'animation', 'cyl-card-out 150ms cubic-bezier(0.42, 0, 0.58, 1) both', 'closes in 150 ms, ease-in-out'],
    ['.cyl-card-veil-out', 'animation', 'cyl-card-out 150ms cubic-bezier(0.42, 0, 0.58, 1) both', 'the veil leaves with the card'],
    ['.cyl-card-veil-in', 'animation', 'cyl-card-veil-in 200ms ease-out both', 'the veil fades in, ease-out, together with the card'],
    ['.cyl-card-out', 'pointer-events', 'none', 'a card that fades out takes no touch'],
  ]
  TABLE.forEach(([selector, property, value, reason]) => {
    assert.equal(norm(declarations(CSS, selector)[property]), value, `${selector} ${property}: ${reason}`)
  })
  assert.equal(declarations(CSS, '.cyl-card-surface')['box-shadow'], 'inset 0 0 0 0.5px var(--cyl-card-border), 0 4px 20px var(--cyl-card-shadow)', 'hairline inside, black 18 % shadow down 4, CSS blur 20 px')
})

test('the motion constants and the stylesheet say the same: 200 ms, 150 ms, scale 0.96', () => {
  assert.equal(CARD.openMs, 200)
  assert.equal(CARD.closeMs, 150)
  assert.equal(CARD.openScale, 0.96)
  assert.match(declarations(CSS, '.cyl-card-in').animation, new RegExp(`\\b${CARD.openMs}ms\\b`))
  assert.match(declarations(CSS, '.cyl-card-out').animation, new RegExp(`\\b${CARD.closeMs}ms\\b`))
  const scale = /@keyframes cyl-card-in\s*\{\s*from\s*\{[^}]*transform:\s*scale\(([\d.]+)\)/.exec(RAW_CSS)
  assert.ok(scale, 'the opening keyframes start from a scale')
  assert.equal(Number(scale[1]), CARD.openScale)
  assert.match(RAW_CSS, /@keyframes cyl-card-in\s*\{[^@]*opacity:\s*0[^@]*opacity:\s*1/, 'and fade in')
})

test('the curves: opening eases out over 200 ms; closing eases in and out (cubic-bezier(0.42, 0, 0.58, 1)) over 150 ms, for the card and the veil, with no scale', () => {
  for (const selector of ['.cyl-card-in', '.cyl-card-veil-in']) {
    assert.match(declarations(CSS, selector).animation, /\b200ms ease-out\b/, selector)
  }
  for (const selector of ['.cyl-card-out', '.cyl-card-veil-out']) {
    assert.match(declarations(CSS, selector).animation, /\b150ms cubic-bezier\(0\.42, 0, 0\.58, 1\)/, selector)
  }
  const closing = /@keyframes cyl-card-out\s*\{([^@]*?\n\})\s*\n/.exec(RAW_CSS)
  assert.ok(closing, 'the closing keyframes')
  assert.doesNotMatch(closing[1], /transform|scale/, 'the close only fades')
})

test('the image\'s tint: the shadow the stylesheet\'s shift needs is as far as the shift', () => {
  const definition = cardLoad()
  const card = cardMount(definition, {
    open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
    metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
    items: [{ key: 'a', title: 'A', image: 'a.png', kind: 'normal', enabled: true, accessoryLabel: 'A' }],
  })
  const shift = Number(/translateX\((-\d+)px\)/.exec(declarations(CSS, '.cyl-card-image').transform)[1])
  const tint = card.data.rows[0].tintStyle
  assert.equal(shift, -200)
  assert.match(tint, new RegExp(`drop-shadow\\(\\S+ ${-shift}px 0\\)`), 'the shadow is cast as far to the right as the image was moved left')
})

test('the theme, as a table: both modes, the same in every style (an opaque card), with the doc\'s roles', () => {
  const TABLE = [
    [{ isDark: false }, { fill: '#ffffff', border: '#c6c6c8', text: '#000000', plus: '#ffffff', rowIcon: '#616161', dot: '#007aff', veil: 'rgba(255, 255, 255, 0.76)', shadow: 'rgba(0, 0, 0, 0.18)', pressed: 'rgba(120, 120, 128, 0.20)' }],
    [{ isDark: true }, { fill: '#1c1c1e', border: '#38383a', text: '#ffffff', plus: '#1c1c1e', rowIcon: '#a9a9aa', dot: '#0a84ff', veil: 'rgba(0, 0, 0, 0.76)', shadow: 'rgba(0, 0, 0, 0.18)', pressed: 'rgba(120, 120, 128, 0.36)' }],
  ]
  TABLE.forEach(([input, expected]) => {
    assert.deepEqual(cardTheme(input), expected, JSON.stringify(input))
    ;['default', 'liquidGlass', 'flatDesign'].forEach((styleType) => assert.deepEqual(cardTheme({ ...input, styleType }), expected, `${styleType}: the card is the same in every style`))
  })
})

test('every colour the component sets is one the stylesheet reads, and the other way round', () => {
  const definition = cardLoad()
  const card = cardMount(definition, {
    open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
    metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
    items: [{ key: 'a', title: 'A', image: 'a.png', kind: 'normal', enabled: true }],
  })
  const set = [...card.data.themeStyle.matchAll(/--(cyl-card-[a-z-]+):/g)].map((match) => match[1]).filter((name) => !/^cyl-card-title-/.test(name))
  const read = new Set([...RAW_CSS.matchAll(/var\(--(cyl-card-[a-z-]+)/g)].map((match) => match[1]).filter((name) => !/^cyl-card-title-/.test(name)))
  assert.deepEqual([...new Set(set)].sort(), [...read].sort())
})

test('a card that is detached while it fades out reports nothing afterwards', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cardLoad()
  const card = cardMount(definition, {
    open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
    metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
    items: [{ key: 'a', title: 'A', image: 'a.png', kind: 'normal', enabled: true }],
  })
  card.setData({ open: false })
  card.cylSync()
  assert.equal(card.data.closing, true)
  definition.lifetimes.detached.call(card)
  t.mock.timers.tick(CARD.closeMs + 50)
  assert.equal(card.events.filter((event) => event.name === 'closed').length, 0)
})

test('an opaque card in every style: no glass class, no backdrop filter, no glass flag, no style property', () => {
  assert.doesNotMatch(RAW_CSS.replace(/\/\*[\s\S]*?\*\//g, ''), /cyl-card-glass|backdrop-filter/, 'the frosted recipe (blur 15 px, alpha 0.78) is kept as a comment only')
  assert.match(RAW_CSS, /blur\(15px\)/, 'kept as a comment, for a later release')
  const surface = byClass('cyl-card-surface')
  assert.doesNotMatch(surface.attrs.class, /glass/)
  const definition = cardLoad()
  assert.equal('styleType' in definition.properties, false)
  const card = cardMount(definition, { open: true, anchor: { x: 100, y: 700, width: 78, height: 48 }, metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 }, items: [{ key: 'a', title: 'A', enabled: true }] })
  assert.equal('glass' in card.data, false)
})

test('the veil fades in with the card: a forward ease-out keyframe, no reversed one', () => {
  assert.match(RAW_CSS, /@keyframes cyl-card-veil-in\s*\{\s*from\s*\{\s*opacity:\s*0;?\s*\}\s*to\s*\{\s*opacity:\s*1;?\s*\}\s*\}/)
  assert.doesNotMatch(declarations(CSS, '.cyl-card-veil-in').animation, /reverse/)
})

test('the row icon has its own colour, the create icon keeps the title colour, and the pressed fill is a theme value', () => {
  const definition = cardLoad()
  const mount = (isDark) => cardMount(definition, {
    open: true, anchor: { x: 100, y: 700, width: 78, height: 48 }, isDark,
    metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
    items: [{ key: 'a', title: 'A', image: 'a.png', kind: 'normal', enabled: true }],
  })
  assert.equal(mount(false).data.rows[0].tintStyle, 'filter: drop-shadow(#616161 200px 0);')
  assert.equal(mount(true).data.rows[0].tintStyle, 'filter: drop-shadow(#a9a9aa 200px 0);')
  assert.match(mount(false).data.themeStyle, /--cyl-card-pressed: rgba\(120, 120, 128, 0\.20\);/)
  assert.match(mount(true).data.themeStyle, /--cyl-card-pressed: rgba\(120, 120, 128, 0\.36\);/)
  assert.match(mount(true).data.themeStyle, /--cyl-card-plus: #1c1c1e;/, 'the plus of the create icon is the fill')
})
