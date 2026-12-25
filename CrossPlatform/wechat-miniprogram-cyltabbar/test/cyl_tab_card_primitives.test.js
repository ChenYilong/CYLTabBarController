/**
 * [EN] The card's drawing primitives, read from the template and the stylesheet: what a row is drawn with (the rows wrapper, the icon column only for a row with an icon, the
 *      title binding, the `mounted` gate that keeps the card alive for the fade), the check mark, the plus of a create icon, the dot, the fade-out end state, and the origin corner
 *      that stays physical when the page runs right to left. Each value is the one the doc draws. Run: `npm test`.
 * [CN] 卡片的绘制基元，从模板与样式表读取：行用什么绘制（行容器、只有带图标的行才有的图标列、标题绑定、让卡片在淡出期间保持挂载的 `mounted` 门）、勾选标记、create 图标的加号、圆点、
 *      淡出的终态，以及页面从右到左时仍保持物理位置的原点角。每个值都是文档所画的值。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { cardLoad, cardMount, DIR } = require('./helpers/cyl_card_harness')
const wxml = require('./helpers/wxml')
const { declarations } = require('./helpers/wxss')
const { cardLayout } = require('../src/cyl-tab-card/cyl_tab_card')

const CSS = path.join(DIR, 'index.wxss')
const RAW_CSS = fs.readFileSync(CSS, 'utf8')
const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
const byClass = (name) => wxml.find(tree, (node) => (node.attrs.class || '').split(/\s+/).includes(name))

test('the template: the rows wrapper, the mounted gate, the icon column and the title binding', () => {
  const rows = byClass('cyl-card-rows')
  assert.ok(rows, 'the rows sit in a wrapper that carries the 8.5 px above and below')
  assert.ok(wxml.find(rows, (node) => node.attrs['wx:for'] === '{{rows}}'), 'the rows are inside it')
  const gate = wxml.find(tree, (node) => node.attrs['wx:if'] === '{{mounted}}')
  assert.ok(gate, 'the card is drawn while it is mounted, so it stays for the fade')
  assert.ok(wxml.find(gate, (node) => (node.attrs.class || '').includes('cyl-card-veil')), 'the veil is behind the gate')
  assert.ok(wxml.find(gate, (node) => (node.attrs.class || '').includes('cyl-card-surface')), 'and the card')
  assert.equal(byClass('cyl-card-icon').attrs['wx:if'], '{{item.hasIcon}}', 'the icon column only for a row with an icon')
  const title = byClass('cyl-card-title')
  assert.deepEqual(title.children.map((child) => child.text), ['{{item.title}}'], 'the title is the row\'s title')
})

test('the stylesheet: the title colour, the rows wrapper, the row direction, the image box', () => {
  assert.equal(declarations(CSS, '.cyl-card-surface').color, 'var(--cyl-card-text)', 'the titles are in the text colour of the mode')
  assert.equal(declarations(CSS, '.cyl-card-rows').padding, '8.5px 0', '8.5 px above the first row and below the last')
  assert.equal(declarations(CSS, '.cyl-card-row')['flex-direction'], 'row', 'icon, title, accessory in a row')
  assert.equal(declarations(CSS, '.cyl-card-image').width, '24px')
  assert.equal(declarations(CSS, '.cyl-card-image').height, '24px')
  assert.equal(declarations(CSS, '.cyl-card-tint').width, '24px')
  assert.equal(declarations(CSS, '.cyl-card-tint').height, '24px')
})

test('the check mark: drawn by its own rule, 4 by 8.5 turned 45 degrees, with the dot\'s box and margins', () => {
  const mark = declarations(CSS, '.cyl-card-check::after')
  assert.equal(mark.content, "''")
  assert.equal(mark.position, 'absolute')
  assert.equal(mark.top, '-1.5px')
  assert.equal(mark.left, '2px')
  assert.equal(mark.width, '4px')
  assert.equal(mark.height, '8.5px')
  assert.equal(mark.transform, 'rotate(45deg)')
  const box = declarations(CSS, '.cyl-card-check')
  assert.deepEqual([box.width, box.height, box['margin-inline-start'], box['margin-inline-end']], ['9.6px', '9.6px', '20.95px', '2.95px'])
  assert.equal(box.flex, 'none')
  assert.equal(box.position, 'relative', 'the mark is placed against its own box')
})

test('the dot is a circle; the create icon draws its plus with two centred bars', () => {
  assert.equal(declarations(CSS, '.cyl-card-dot')['border-radius'], '50%')
  assert.equal(declarations(CSS, '.cyl-card-dot').position, 'relative')
  for (const part of ['.cyl-card-create::before', '.cyl-card-create::after']) {
    const bar = declarations(CSS, part)
    assert.equal(bar.content, "''", part)
    assert.equal(bar.position, 'absolute', part)
    assert.equal(bar.top, '50%', part)
    assert.equal(bar.left, '50%', part)
    assert.equal(bar.transform, 'translate(-50%, -50%)', part)
  }
})

test('the fade out ends at no opacity, as the veil\'s fade in ends at full', () => {
  assert.match(RAW_CSS, /@keyframes cyl-card-out\s*\{\s*from\s*\{\s*opacity:\s*1;\s*\}\s*to\s*\{\s*opacity:\s*0;\s*\}\s*\}/)
  assert.match(RAW_CSS, /@keyframes cyl-card-veil-in\s*\{\s*from\s*\{\s*opacity:\s*0;\s*\}\s*to\s*\{\s*opacity:\s*1;\s*\}\s*\}/)
})

test('right to left keeps the origin corner physical: the corner follows the control on the screen, not the reading direction', () => {
  const window = { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 }
  for (const x of [0, 60, 156, 240, 312]) {
    const at = (rtl) => cardLayout({ ...window, controlRect: { x, y: 776, width: 78, height: 48 }, rows: 2, rtl })
    assert.equal(at(true).originX, at(false).originX, `a control at x ${x}`)
  }
  const definition = cardLoad()
  const mount = (x, rtl) => cardMount(definition, { open: true, rtl, anchor: { x, y: 776, width: 78, height: 48 }, metrics: window, items: [{ key: 'a', title: 'First item', enabled: true }] })
  assert.match(mount(312, true).data.cardStyle, /transform-origin: 300px 100%;[^"]*direction: rtl;/)
  assert.match(mount(0, true).data.cardStyle, /transform-origin: 0px 100%;/)
})
