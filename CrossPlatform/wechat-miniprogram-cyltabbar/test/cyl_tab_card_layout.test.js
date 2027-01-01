/**
 * [EN] The tab card's geometry (docs/Tab-Card.md, "Layout"): the pure function `cardLayout` against the `card` cases of
 *      docs/PlusButton-Symmetry-Cases.json (within 1 px, the table every platform shares) and the edges the table does not list: a narrow
 *      window, a control at the left edge, the right-most More, the mirror image for right to left, a room smaller than the card (it scrolls),
 *      one row (a capsule), rows that grow with the text. Also the theme of the card (its own colours, never the tab titles'). Run: `npm test`.
 * [CN] 标签卡片的几何（docs/Tab-Card.md「Layout」）：纯函数 `cardLayout` 对照 docs/PlusButton-Symmetry-Cases.json 的 `card` 用例
 *      （误差 1 px，各平台共用的表），以及表中没有的边界：窄窗口、位于左边缘的控件、最右侧的 More、从右到左的镜像、空间小于卡片（可滚动）、
 *      单行（胶囊）、随文字增高的行。还有卡片的主题（自己的颜色，绝不使用 Tab 标题的颜色）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { cardLayout, cardTheme, CARD } = require('../src/cyl-tab-card/cyl_tab_card')

const CASES = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', '..', 'docs', 'PlusButton-Symmetry-Cases.json'), 'utf8')).card
const near = (actual, expected, label, tolerance = 1) => assert.ok(Math.abs(actual - expected) <= tolerance, `${label}: ${actual} against ${expected}`)

const place = (c, extra) => cardLayout({
  windowWidth: c.window[0], windowHeight: c.window[1], safeLeft: c.safe[0], safeRight: c.safe[1], safeTop: c.safe[2],
  controlRect: { x: c.anchor[0], y: c.anchor[1], width: c.anchor[2], height: c.anchor[3] }, rows: c.rows, ...extra,
})

test('the constants are the ones of the case table', () => {
  // [EN] `circularRadius` (36) is for platforms with circular corners; the Mini Program is such a platform (CSS `border-radius` draws circular arcs): it draws `circularRadius`, while `maxRadius` (40) stays the doc's continuous value. [CN] `circularRadius`（36）供圆形圆角的平台使用；小程序绘制 `maxRadius` 的圆角矩形（已声明）。
  const { circularRadius, ...shared } = CASES.constants
  assert.equal(circularRadius, 36)
  assert.equal(CARD.circularRadius, circularRadius, 'the radius drawn: CSS corners are circular arcs, not a continuous curve')
  assert.deepEqual(shared, {
    maxWidth: CARD.maxWidth, windowInset: CARD.windowInset, sideMargin: CARD.sideMargin, gap: CARD.gap, rowPitch: CARD.rowPitch,
    padding: CARD.padding, maxRadius: CARD.maxRadius, topMargin: CARD.topMargin,
  })
})

test('every geometry case of the shared table: frame and radius within 1 px', () => {
  assert.ok(CASES.cases.length >= 18)
  for (const c of CASES.cases) {
    const card = place(c)
    // [EN] A case with `opens: false` has no card at all (no room), not a card of height 0. [CN] `opens: false` 的用例根本没有卡片（没有空间），而不是高度为 0 的卡片。
    assert.equal(card.hasRoom, c.opens !== false, `${c.name} opens`)
    if (c.opens === false) continue
    const [x, y, width, height] = c.frame
    near(card.x, x, `${c.name} x`)
    near(card.y, y, `${c.name} y`)
    near(card.width, width, `${c.name} width`)
    near(card.height, height, `${c.name} height`)
    near(card.radius, c.radiusCircular, `${c.name} radius`, 0.1)
    near(card.y + card.height, c.anchor[1] - CARD.gap, `${c.name} bottom edge is ${CARD.gap} above the control`)
  }
})

test('narrow window: the width is the window minus 40, centred', () => {
  const card = cardLayout({ windowWidth: 320, windowHeight: 568, safeTop: 20, controlRect: { x: 128, y: 520, width: 64, height: 48 }, rows: 2 })
  assert.equal(card.width, 280)
  assert.equal(card.x, 20)
})

test('the width is the safe width minus 40: a notch on both sides narrows the card', () => {
  const c = CASES.cases.find((candidate) => candidate.name === 'narrowSafeWidth')
  const card = place(c)
  assert.equal(card.width, 390 - 47 - 47 - 40)
  assert.equal(card.x, 47 + CARD.sideMargin)
})

test('no room at all (a bar at the top) is told apart from a card that scrolls', () => {
  const none = place(CASES.cases.find((candidate) => candidate.name === 'barAtTop'))
  assert.deepEqual([none.height, none.hasRoom], [0, false])
  const short = place(CASES.cases.find((candidate) => candidate.name === 'shortRoom'))
  assert.deepEqual([short.height, short.hasRoom, short.scrolls], [55, true, true])
  assert.equal(place(CASES.cases[0]).hasRoom, true)
})

test('a control at the left edge and the right-most More sit against the margins', () => {
  const left = cardLayout({ windowWidth: 390, windowHeight: 844, safeTop: 47, controlRect: { x: 0, y: 776, width: 78, height: 48 }, rows: 3 })
  assert.equal(left.x, CARD.sideMargin)
  const right = cardLayout({ windowWidth: 390, windowHeight: 844, safeTop: 47, controlRect: { x: 312, y: 776, width: 78, height: 48 }, rows: 3 })
  assert.equal(right.x + right.width, 390 - CARD.sideMargin)
  assert.ok(right.originX > right.width / 2 && left.originX < left.width / 2, 'it grows from the corner nearest the control')
})

test('the safe area moves the margins: a notch on both sides of a landscape window', () => {
  const card = cardLayout({ windowWidth: 844, windowHeight: 390, safeLeft: 47, safeRight: 47, safeTop: 0, controlRect: { x: 730, y: 320, width: 67, height: 48 }, rows: 2 })
  assert.equal(card.x, 477)
  const farLeft = cardLayout({ windowWidth: 844, windowHeight: 390, safeLeft: 47, safeRight: 47, safeTop: 0, controlRect: { x: 0, y: 320, width: 60, height: 48 }, rows: 2 })
  assert.equal(farLeft.x, 47 + CARD.sideMargin)
})

test('right to left is the mirror image: the mirrored control gives the mirrored card', () => {
  const window = 390
  for (const c of CASES.cases.filter((candidate) => candidate.window[0] === 390)) {
    const normal = place(c)
    const mirrored = place({ ...c, safe: [c.safe[1], c.safe[0], c.safe[2]], anchor: [window - c.anchor[0] - c.anchor[2], c.anchor[1], c.anchor[2], c.anchor[3]] }, { rtl: true })
    near(mirrored.x, window - normal.x - normal.width, `${c.name} mirrored x`, 0.001)
    assert.equal(mirrored.y, normal.y)
    assert.equal(mirrored.rtl, true)
    assert.equal(normal.rtl, false)
  }
})

test('room smaller than the card: the height is the room and it scrolls; a card that fits does not', () => {
  const tall = CASES.cases.find((c) => c.name === 'tallerThanRoom')
  const card = place(tall)
  assert.equal(card.scrolls, true)
  near(card.y, 55, 'top is the safe top plus 8', 0.1)
  near(card.height, card.maxHeight, 'the room')
  assert.equal(place(CASES.cases[0]).scrolls, false)
})

test('the radius is min(36, height / 2): one row (80.3) and more rows draw 36, a short room half its height', () => {
  const one = place({ ...CASES.cases[0], rows: 1 })
  assert.ok(one.height < 81 && one.height > 79)
  assert.equal(one.radius, 36)
  assert.equal(place({ ...CASES.cases[0], rows: 3 }).radius, 36)
  const short = place(CASES.cases.find((candidate) => candidate.name === 'shortRoom'))
  near(short.radius, short.height / 2, 'half the height', 0.01)
})

test('rows that grow with the text make the card taller; the bottom edge stays', () => {
  const base = place(CASES.cases[1])
  const grown = place(CASES.cases[1], { rowHeights: [63.3, 110] })
  near(grown.height, 17 + 63.3 + 110, 'padding plus the rows', 0.01)
  near(grown.y + grown.height, base.y + base.height, 'the bottom edge')
})

test('the card has no pixel at all when there is nothing to show: no rows is no card', () => {
  assert.equal(cardLayout({ windowWidth: 390, windowHeight: 844, controlRect: { x: 0, y: 700, width: 78, height: 48 }, rows: 0 }), null)
})

test('the theme: the card\'s own fill and text, the veil black or white, an opaque card in every style', () => {
  const light = cardTheme({ styleType: 'default', isDark: false })
  const dark = cardTheme({ styleType: 'default', isDark: true })
  assert.equal(light.veil, 'rgba(255, 255, 255, 0.76)')
  assert.equal(dark.veil, 'rgba(0, 0, 0, 0.76)')
  assert.notEqual(light.fill, dark.fill)
  assert.notEqual(light.text, dark.text)
  assert.equal('glass' in light, false, 'no glass surface')
  assert.deepEqual(cardTheme({ styleType: 'liquidGlass', isDark: false }), light, 'Liquid Glass has the same opaque card')
  assert.deepEqual(cardTheme({ styleType: 'flatDesign', isDark: true }), dark, 'and FlatDesign')
  for (const theme of [light, dark]) {
    assert.match(theme.dot, /^#[0-9a-f]{6}$/i)
    assert.notEqual(theme.text, theme.fill, 'text can be read on its own fill')
  }
})

test('the width is never below 0 (docs/Tab-Card.md): a window narrower than its insets gives a card of width 0, never a negative one', () => {
  for (const [windowWidth, safeLeft, safeRight] of [[30, 0, 0], [40, 0, 0], [60, 20, 20], [20, 47, 47]]) {
    const card = cardLayout({ windowWidth, windowHeight: 600, safeLeft, safeRight, safeTop: 20, controlRect: { x: 0, y: 520, width: 10, height: 48 }, rows: 2 })
    assert.equal(card.width, 0, `window ${windowWidth}, insets ${safeLeft}/${safeRight}`)
    assert.ok(Number.isFinite(card.x), 'x is a number')
  }
  assert.equal(cardLayout({ windowWidth: 41, windowHeight: 600, safeTop: 20, controlRect: { x: 0, y: 520, width: 10, height: 48 }, rows: 2 }).width, 1, 'one pixel of room stays one pixel')
})

test('a row grows with the text: the layout can take the real row heights (title line + 16, at least 63.3)', () => {
  const { rowHeight } = require('../src/cyl-tab-card/cyl_tab_card')
  assert.equal(rowHeight(1), 63.3)
  assert.equal(rowHeight(2), 72)
  assert.equal(rowHeight(3), 100)
  assert.equal(rowHeight(0.5), 63.3, 'never below the pitch')
})
