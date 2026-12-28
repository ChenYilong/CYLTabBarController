/**
 * [EN] The `cyl-tab-card` component (docs/Tab-Card.md): the one card of More and of a long press. In the fake runtime: it takes the control's
 *      rectangle, the window and the items, places itself by `cardLayout`, mounts on open and stays mounted for the 150 ms fade when it
 *      closes, reports a tapped row and the veil, and draws a row as the doc says (icon column only with an image, a dot or a check mark,
 *      a create row with a drawn icon, a disabled row inert). Its template is read against its own data. Run: `npm test`.
 * [CN] `cyl-tab-card` 组件（docs/Tab-Card.md）：More 与长按共用的那一张卡片。在模拟运行时中：接收控件的矩形、窗口与条目，按 `cardLayout` 定位，
 *      打开时挂载，关闭时保持挂载 150 ms 以完成淡出，上报被点击的行与遮罩，并按文档绘制行（只有带图片时才有图标列、圆点或勾选标记、
 *      create 行使用绘制的图标、禁用的行不响应）。模板对照其自身的数据读取。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { cardLoad, cardMount, DIR } = require('./helpers/cyl_card_harness')
const wxml = require('./helpers/wxml')
const { declarations } = require('./helpers/wxss')
const { CARD } = require('../src/cyl-tab-card/cyl_tab_card')

const CASES = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', '..', 'docs', 'PlusButton-Symmetry-Cases.json'), 'utf8')).card.cases
const row = (key, extra) => ({ key, title: `Title ${key}`, image: `${key}.png`, kind: 'normal', enabled: true, accessibilityLabel: `Title ${key}`, ...extra })
const rows = (n) => Array.from({ length: n }, (_, i) => row(`r${i}`))
const props = (c, n, extra) => ({
  open: true,
  anchor: { x: c.anchor[0], y: c.anchor[1], width: c.anchor[2], height: c.anchor[3] },
  metrics: { windowWidth: c.window[0], windowHeight: c.window[1], safeLeft: c.safe[0], safeRight: c.safe[1], safeTop: c.safe[2] },
  items: rows(n === undefined ? c.rows : n),
  ...extra,
})
const near = (actual, expected, label) => assert.ok(Math.abs(actual - expected) <= 1, `${label}: ${actual} against ${expected}`)

test('every case of the shared table: the component places its card within 1 px', () => {
  const definition = cardLoad()
  for (const c of CASES) {
    const card = cardMount(definition, { open: false })
    card.setData(props(c))
    if (c.opens === false) {
      // [EN] No room at all (a bar at the top): no card opens, and the owner is told so it can drop its open state. [CN] 完全没有空间（TabBar 在顶部）：不打开卡片，并通知所有者以便它放弃打开状态。
      assert.equal(card.data.mounted, false, c.name)
      assert.deepEqual(card.events.map((event) => event.name), ['close'], c.name)
      continue
    }
    assert.equal(card.data.mounted, true, c.name)
    const f = card.data.frame
    near(f.x, c.frame[0], `${c.name} x`); near(f.y, c.frame[1], `${c.name} y`); near(f.width, c.frame[2], `${c.name} width`); near(f.height, c.frame[3], `${c.name} height`)
    assert.match(card.data.cardStyle, new RegExp(`left: ${f.x}px`), 'placed by left, bottom and width: nothing is centred')
    assert.match(card.data.cardStyle, /bottom: [\d.]+px/)
    assert.match(card.data.cardStyle, new RegExp(`width: ${f.width}px`))
    assert.doesNotMatch(card.data.cardStyle, /translateX\(-50%\)|left: 50%/, 'no centring rule')
    assert.match(card.data.cardStyle, /border-radius: 36px/)
  }
})

test('closed, or open without a control to anchor on: nothing is mounted', () => {
  const definition = cardLoad()
  const c = CASES[0]
  assert.equal(cardMount(definition, { ...props(c), open: false }).data.mounted, false)
  assert.equal(cardMount(definition, { ...props(c), anchor: null }).data.mounted, false)
  assert.equal(cardMount(definition, { ...props(c), items: [] }).data.mounted, false, 'an empty list is no card')
})

test('closing keeps the card mounted for the 150 ms fade, opening again cancels it', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const definition = cardLoad()
  const card = cardMount(definition, { open: false })
  card.setData(props(CASES[0]))
  assert.deepEqual([card.data.mounted, card.data.closing], [true, false])
  card.setData({ open: false })
  assert.deepEqual([card.data.mounted, card.data.closing], [true, true], 'the fade is playing')
  t.mock.timers.tick(CARD.closeMs - 1)
  assert.equal(card.data.mounted, true)
  t.mock.timers.tick(1)
  assert.deepEqual([card.data.mounted, card.data.closing], [false, false])
  card.setData({ open: true })
  card.setData({ open: false })
  t.mock.timers.tick(100)
  card.setData({ open: true })
  t.mock.timers.tick(500)
  assert.deepEqual([card.data.mounted, card.data.closing], [true, false], 'opened again before the fade ended: it stays')
})

test('a tap on the veil closes; a tap on a row chooses it; a disabled row does nothing', () => {
  const definition = cardLoad()
  const card = cardMount(definition, props(CASES[0], 3))
  card.cylOnVeil()
  assert.deepEqual(card.events, [{ name: 'close', detail: {} }])
  card.cylOnRow({ currentTarget: { dataset: { key: 'r1' } } })
  assert.deepEqual(card.events[1], { name: 'choose', detail: { key: 'r1' } })
  card.setData({ items: [row('a', { enabled: false }), row('b')] })
  card.cylOnRow({ currentTarget: { dataset: { key: 'a' } } })
  assert.equal(card.events.length, 2, 'a disabled row is inert')
})

test('a row draws what the doc lists: icon column with an image, a dot, a check mark for the current one, a drawn icon for create', () => {
  const definition = cardLoad()
  const card = cardMount(definition, props(CASES[0], 0, {
    items: [row('plain', { image: '' }), row('dot', { showsUnreadDot: true }), row('now', { checked: true, showsUnreadDot: true }), row('new', { kind: 'create', image: '', showsUnreadDot: true }), row('count', { count: 3 })],
  }))
  const by = Object.fromEntries(card.data.rows.map((r) => [r.key, r]))
  assert.equal(by.plain.hasIcon, false, 'no image: no icon column')
  assert.equal(by.dot.hasIcon, true)
  assert.deepEqual([by.dot.accessory, by.now.accessory, by.new.accessory, by.count.accessory, by.plain.accessory], ['dot', 'check', 'none', 'dot', 'none'])
  assert.equal(by.new.isCreate, true)
  assert.equal(by.new.hasIcon, true, 'the library draws the icon of a create row')
})

test('the card takes its colours from the style and the mode, never from the items', () => {
  const definition = cardLoad()
  const item = row('x', { titleStyle: 'color: #123456;', titleColor: '#123456' })
  const light = cardMount(definition, props(CASES[0], 0, { items: [item], isDark: false, styleType: 'default' }))
  const dark = cardMount(definition, props(CASES[0], 0, { items: [item], isDark: true, styleType: 'default' }))
  const glass = cardMount(definition, props(CASES[0], 0, { items: [item], isDark: false, styleType: 'liquidGlass' }))
  assert.match(light.data.themeStyle, /--cyl-card-text: #000000/)
  assert.match(dark.data.themeStyle, /--cyl-card-text: #ffffff/)
  assert.doesNotMatch(light.data.themeStyle + dark.data.themeStyle + JSON.stringify(light.data.rows), /123456/, 'a skin\'s title colour reaches neither the card nor its rows')
  assert.equal(light.data.veilStyle, 'background-color: rgba(255, 255, 255, 0.76);')
  assert.equal(dark.data.veilStyle, 'background-color: rgba(0, 0, 0, 0.76);')
  assert.equal('glass' in light.data, false, 'the card has no glass surface')
  assert.equal('styleType' in definition.properties, false, 'and no style property')
  assert.equal(glass.data.themeStyle, light.data.themeStyle, 'the style of the bar changes nothing')
})

test('right to left mirrors the rows by the page direction and keeps the card geometry physical', () => {
  const definition = cardLoad()
  const rtl = cardMount(definition, props(CASES[3], undefined, { rtl: true }))
  assert.match(rtl.data.cardStyle, /direction: rtl/)
  const ltr = cardMount(definition, props(CASES[3], undefined, { rtl: false }))
  assert.match(ltr.data.cardStyle, /direction: ltr/)
})

test('the template reads only names the component has, and has the veil, the card and the rows wired', () => {
  const definition = cardLoad()
  const card = cardMount(definition, props(CASES[0], 2, { items: [row('a'), row('b', { checked: true }), row('c', { kind: 'create', image: '' })] }))
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const keys = new Set([...Object.keys(card.data), 'frame'])
  const fields = { rows: new Set() }
  card.data.rows.forEach((r) => Object.keys(r).forEach((key) => fields.rows.add(key)))
  assert.deepEqual(wxml.unresolved(tree, keys, fields), [])
  const veil = wxml.find(tree, (node) => /cyl-card-veil/.test(node.attrs.class || ''))
  assert.equal(veil.attrs.bindtap, 'cylOnVeil')
  assert.match(veil.attrs.style, /veilStyle/)
  const list = wxml.find(tree, (node) => node.attrs['wx:for'] === '{{rows}}')
  assert.equal(list.attrs.bindtap, 'cylOnRow')
  assert.equal(list.attrs['wx:key'], 'key')
  assert.equal(list.attrs['aria-role'], 'menuitem')
  const surface = wxml.find(tree, (node) => /cyl-card-surface/.test(node.attrs.class || ''))
  assert.match(surface.attrs.style, /cardStyle/)
  assert.match(surface.attrs.style, /themeStyle/)
  assert.equal(surface.attrs['aria-role'], 'menu')
})

test('the rules: veil above the page and below the bar, the card above the bar, row metrics of the doc, logical margins, no separator', () => {
  const css = path.join(DIR, 'index.wxss')
  const veil = declarations(css, '.cyl-card-veil')
  assert.equal(veil.position, 'fixed')
  assert.equal(veil.top + veil.right + veil.bottom + veil.left, '0000')
  assert.equal(Number(veil['z-index']), 99, 'under the bar (z-index 100)')
  assert.equal(Number(declarations(css, '.cyl-card-surface')['z-index']), 101, 'over the bar')
  const surface = declarations(css, '.cyl-card-surface')
  assert.equal(surface.position, 'fixed')
  assert.equal(surface['border-radius'], '36px')
  assert.equal(surface.border, undefined, 'the hairline takes no room: a border would be drawn 1 px wide in the simulator and make the card 1 px taller and 2 px narrower')
  assert.match(surface['box-shadow'], /^inset 0 0 0 0\.5px var\(--cyl-card-border\), /, 'a hairline of about 0.5, inside the edge')
  assert.equal(declarations(css, '.cyl-card-rows').padding, '8.5px 0', '8.5 px above the first and below the last row: the card is 17 + 63.3 x rows high')
  const rowRule = declarations(css, '.cyl-card-row')
  assert.equal(rowRule['min-height'], '63.3px')
  assert.equal(rowRule['border-bottom'], undefined, 'no separators')
  assert.equal(rowRule['padding-inline-start'], '23px', 'the icon box starts 23 from the border')
  assert.equal(rowRule['padding-inline-end'], '24.5px', 'a plain title ends 24.5 before the trailing border')
  assert.equal(declarations(css, '.cyl-card-row-plain')['padding-inline-start'], '23.6px', 'with no icon the title box starts 23.6 from the border')
  const title = declarations(css, '.cyl-card-title')
  assert.equal(title['margin-inline-start'], '14.5px', 'the title box starts 61.5 from the border (23 + 24 + 14.5, as the iOS label), so the first ink, about 1.4 px of side bearing later, is the doc\'s 62.9')
  assert.equal(title['text-overflow'], 'ellipsis')
  assert.equal(title['white-space'], 'nowrap')
  const dot = declarations(css, '.cyl-card-dot')
  assert.equal(dot.width, '9.6px')
  assert.equal(dot['margin-inline-end'], '2.95px', 'the centre is 24.5 + 2.95 + 4.8 = 32.25 from the trailing border')
  assert.equal(dot['margin-inline-start'], '20.95px', 'a title with a dot or a check mark ends 58 before the trailing border: 32.25 + 4.8 + 20.95')
  assert.deepEqual([dot.left, dot.right, dot['inset-inline-end']], [undefined, undefined, undefined], 'a flex child of the row: no physical offset to mirror')
  const all = fs.readFileSync(css, 'utf8')
  assert.doesNotMatch(all, /margin-(left|right)\s*:/, 'logical properties only: a right to left page mirrors the row')
  assert.doesNotMatch(all, /rgba\(0, 0, 0, 0\.2\)/, 'no dim mask')
  const animation = fs.readFileSync(css, 'utf8')
  assert.match(animation, /@keyframes cyl-card-in[\s\S]*scale\(0\.96\)[\s\S]*scale\(1\)/)
  assert.match(animation, /cyl-card-in 200ms ease-out/)
  assert.match(animation, /cyl-card-out 150ms/)
})

test('at a large text size the frame states the card the screen shows: the rows are title line + 16 high, and a card taller than its room scrolls', () => {
  const definition = cardLoad()
  const base = { open: true, anchor: { x: 100, y: 215, width: 80, height: 48 }, items: rows(2) }
  const metrics = { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 }
  const standard = cardMount(definition, { open: false })
  standard.setData({ ...base, metrics })
  assert.deepEqual([standard.data.frame.height, standard.data.frame.scrolls], [143.6, false], 'standard size: 17 + 2 x 63.3 fits the room of 150')
  const large = cardMount(definition, { open: false })
  large.setData({ ...base, metrics: { ...metrics, fontScale: 2 } })
  assert.deepEqual([large.data.frame.height, large.data.frame.scrolls], [150, true], 'text size 2: the rows are 72 high, 161 does not fit the room of 150')
  const roomy = cardMount(definition, { open: false })
  roomy.setData({ ...base, anchor: { x: 100, y: 600, width: 80, height: 48 }, metrics: { ...metrics, fontScale: 2 } })
  assert.deepEqual([roomy.data.frame.height, roomy.data.frame.scrolls, roomy.data.frame.y], [161, false, 429], 'with room the card is 161 high, as the screen draws it')
})

test('a row without enabled is enabled (docs/Tab-Card.md: the default is true); only false disables, and only an enabled row is chosen', () => {
  const definition = cardLoad()
  const card = cardMount(definition, { open: false })
  const bare = { key: 'a', title: 'A', image: 'a.png', kind: 'normal', accessibilityLabel: 'A' }
  card.setData(props(CASES[0], 3, { items: [bare, { ...bare, key: 'b', enabled: false }, { ...bare, key: 'c', enabled: true }] }))
  assert.deepEqual(card.data.rows.map((entry) => entry.enabled), [true, false, true])
  card.cylOnRow({ currentTarget: { dataset: { key: 'a' } } })
  card.cylOnRow({ currentTarget: { dataset: { key: 'b' } } })
  assert.deepEqual(card.events.filter((event) => event.name === 'choose').map((event) => event.detail.key), ['a'])
})
