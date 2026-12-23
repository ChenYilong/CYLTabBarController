/**
 * [EN] Where the card is drawn, as the style string the component gives its surface (docs/Tab-Card.md, Layout; docs/PlusButton-Symmetry-Cases.json,
 *      `card`): for every case `left`, `width`, `max-height` and the `bottom` that places it 10 above the control (`bottom` is the distance from the
 *      window's bottom edge, so a card that grows upward needs no second pass) are the table's, not only the frame the component keeps in its data.
 *      Right to left keeps the coordinates physical (the anchor is mirrored, the card stays above the control) for both cards, More and the long press
 *      card, through the real bar and card. Run: `npm test`.
 * [CN] 卡片绘制在哪里，即组件给其表面的样式字符串（docs/Tab-Card.md Layout；docs/PlusButton-Symmetry-Cases.json 的 `card`）：每个用例的 `left`、`width`、`max-height`，以及把卡片
 *      置于控件之上 10 处的 `bottom`（`bottom` 是距窗口下边缘的距离，因此向上增高的卡片无需第二遍计算）都与表一致，而不只是组件保存在数据中的 frame。从右到左时坐标保持
 *      物理坐标（锚点被镜像，卡片仍在控件之上），More 与长按卡片都是如此，经由真实的 TabBar 与卡片。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { cardLoad, cardMount } = require('./helpers/cyl_card_harness')
const { cylLoad, cylMount, configuration, tabs, tap, moreKey, cardTap } = require('./helpers/cyl_bar_harness')
const { wireCard } = require('./helpers/cyl_card_wiring')

const CASES = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', '..', 'docs', 'PlusButton-Symmetry-Cases.json'), 'utf8')).card.cases
const props = (c, extra) => ({
  open: true,
  anchor: { x: c.anchor[0], y: c.anchor[1], width: c.anchor[2], height: c.anchor[3] },
  metrics: { windowWidth: c.window[0], windowHeight: c.window[1], safeLeft: c.safe[0], safeRight: c.safe[1], safeTop: c.safe[2] },
  items: Array.from({ length: c.rows }, (_, i) => ({ key: `r${i}`, title: `Row ${i}`, enabled: true })),
  ...extra,
})
const length = (style, property) => Number(new RegExp(`(?:^|[ ;])${property}: (-?[\\d.]+)px`).exec(style)[1])
const withRoom = CASES.filter((c) => c.opens !== false)

test('every case: the style places the card by left, width, max-height and a bottom 10 above the control', () => {
  const definition = cardLoad()
  for (const c of withRoom) {
    const card = cardMount(definition, props(c))
    const style = card.data.cardStyle
    assert.ok(Math.abs(length(style, 'bottom') - (c.window[1] - (c.anchor[1] - 10))) < 0.01, `${c.name}: bottom is the window's height minus the control's top plus the 10 gap, not the window's bottom`)
    assert.ok(Math.abs(length(style, 'left') - c.frame[0]) <= 1, `${c.name}: left`)
    assert.ok(Math.abs(length(style, 'width') - c.frame[2]) <= 1, `${c.name}: width`)
    assert.ok(Math.abs(length(style, 'max-height') - (c.anchor[1] - 10 - c.safe[2] - 8)) < 0.01, `${c.name}: the room is the bottom edge minus the safe top minus 8`)
  }
})

test('right to left: both right to left cases keep the table\'s physical x, with the rows mirrored', () => {
  const definition = cardLoad()
  const mirrored = CASES.filter((c) => /rightToLeft/.test(c.name))
  assert.equal(mirrored.length, 2)
  for (const c of mirrored) {
    const card = cardMount(definition, props(c, { rtl: true }))
    assert.ok(Math.abs(length(card.data.cardStyle, 'left') - c.frame[0]) <= 1, `${c.name}: left is not mirrored`)
    assert.ok(Math.abs(card.data.frame.x - c.frame[0]) <= 1, `${c.name}: frame x`)
    assert.match(card.data.cardStyle, /direction: rtl;/)
    assert.match(cardMount(definition, props(c, { rtl: false })).data.cardStyle, /direction: ltr;/)
  }
})

test('right to left through the real bar: More and the long press card have the physical x of the left to right bar and the rtl direction', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const place = (direction, open) => {
    const definition = cylLoad()
    const config = { ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, (i) => (i === 1 ? { longPressItems: [{ identifier: 'a', title: 'A' }] } : {})) }
    const b = cylMount(definition, config)
    const { card } = wireCard(b)
    b.cylTestRects.direction = direction
    open(b)
    return card.data
  }
  const more = (b) => cardTap(b)
  const held = (b) => { b.cylOnTouchStart({ currentTarget: { dataset: { key: 't1' } } }); t.mock.timers.tick(500) }
  for (const [name, open] of [['More', more], ['long press', held]]) {
    const ltr = place('ltr', open)
    const rtl = place('rtl', open)
    assert.equal(ltr.mounted && rtl.mounted, true, name)
    assert.match(ltr.cardStyle, /direction: ltr;/, name)
    assert.match(rtl.cardStyle, /direction: rtl;/, `${name}: the direction reaches the card`)
    assert.equal(length(rtl.cardStyle, 'left'), length(ltr.cardStyle, 'left'), `${name}: the x stays physical`)
  }
})
