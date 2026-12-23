/**
 * [EN] The open animation of the card (docs/Tab-Card.md, Motion): "scale 0.96 to 1 with a fade, from the corner nearest the pressed control". The
 *      control is below the card, so that is a bottom corner: the right one when the middle of the control is right of the card's middle, else the left
 *      one (no bottom middle: a control exactly under the middle takes the left). The component sets it as the `transform-origin` of the surface. Run: `npm test`.
 * [CN] 卡片的打开动画（docs/Tab-Card.md Motion）：「scale 0.96 to 1 with a fade, from the corner nearest the pressed control」。控件在卡片下方，因此是下方的某个角：
 *      控件中点在卡片中线右侧用右下角，否则用左下角（没有下边缘中点：正好在中线下方时用左下角）。组件把它设为表面的 `transform-origin`。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cardLayout } = require('../src/cyl-tab-card/cyl_tab_card')
const { cardLoad, cardMount } = require('./helpers/cyl_card_harness')

const window = { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 }
const layout = (x, width = 78) => cardLayout({ ...window, controlRect: { x, y: 776, width, height: 48 }, rows: 2 })

test('the origin is a bottom corner: the right one when the control\'s middle is right of the card\'s middle, else the left one', () => {
  assert.equal(layout(0).originX, 0, 'a control at the left edge')
  assert.equal(layout(60).originX, 0, 'left of the card\'s middle')
  const right = layout(312)
  assert.equal(right.originX, right.width, 'a control at the right edge')
  assert.equal(layout(240).originX, 300, 'right of the middle')
  const centred = layout(156)
  assert.equal(centred.originX, 0, 'exactly under the middle: the left corner, there is no bottom middle')
  for (let tenth = 1320; tenth <= 1800; tenth += 1) {
    const x = tenth / 10
    assert.equal(layout(x).originX, 0, `a card centred on the control (x ${x}) has no side to grow from but the left, whatever the rounding`)
  }
  assert.equal(layout(250).originX, 300, 'a card held back by the margin, the control right of its middle: the right corner')
})

test('the surface grows from that corner', () => {
  const definition = cardLoad()
  const mount = (x) => cardMount(definition, { open: true, anchor: { x, y: 776, width: 78, height: 48 }, metrics: window, items: [{ key: 'a', title: 'A', enabled: true }] })
  assert.match(mount(0).data.cardStyle, /transform-origin: 0px 100%;/)
  assert.match(mount(312).data.cardStyle, /transform-origin: 300px 100%;/)
  assert.match(mount(156).data.cardStyle, /transform-origin: 0px 100%;/)
})
