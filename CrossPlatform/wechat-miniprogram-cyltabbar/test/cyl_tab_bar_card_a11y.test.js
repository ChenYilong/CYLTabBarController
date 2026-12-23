/**
 * [EN] The screen reader while a card is open (docs/Tab-Card.md, "The page behind, the bar included, is hidden from the screen reader while the
 *      card is open"): the bar's own root is `aria-hidden` while More's card or the long press card is open (and while the bar is hidden), and it
 *      is readable again once the card is gone. The card is a sibling of the root, never inside it, or hiding the bar would hide the card. The
 *      host page is outside the component and cannot be reached from here: the example declares that. Run: `npm test`.
 * [CN] 卡片打开时的读屏（docs/Tab-Card.md「The page behind, the bar included, is hidden from the screen reader while the card is open」）：
 *      More 的卡片或长按卡片打开时（以及 TabBar 隐藏时），TabBar 自己的根节点为 `aria-hidden`，卡片消失后恢复可读。卡片是根节点的兄弟节点，
 *      绝不在其内部，否则隐藏 TabBar 也会隐藏卡片。宿主页面在组件之外，这里无法触及：示例中对此作了声明。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { DIR, cylLoad, cylMount, configuration, tabs, tap } = require('./helpers/cyl_bar_harness')
const { wireCard, evaluate } = require('./helpers/cyl_card_wiring')
const wxml = require('./helpers/wxml')

const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
const root = wxml.find(tree, (node) => node.attrs.class && /^cyl-tab-bar /.test(node.attrs.class))
const hiddenNow = (b) => evaluate(root.attrs['aria-hidden'], b.data)
const FADE = 150

test('the bar\'s root hides from the screen reader while More\'s card is open, and is read again when it is gone', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = cylMount(cylLoad(), configuration(5, {}))
  const { card } = wireCard(b)
  assert.equal(hiddenNow(b), false)
  tap(b, b.data.cylSlots.find((slot) => slot.isMore).key)
  assert.equal(card.data.mounted, true)
  assert.equal(hiddenNow(b), true, 'the card is open')
  card.cylOnVeil()
  t.mock.timers.tick(FADE)
  assert.equal(hiddenNow(b), false, 'the card is gone')
})

test('the bar\'s root hides while the long press card is open, and is read again when it is gone', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const config = { ...configuration(4, null), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { longPressItems: [{ identifier: 'first', title: 'First item' }] } : {})) }
  const b = cylMount(cylLoad(), config)
  const { card } = wireCard(b)
  b.cylOnTouchStart({ currentTarget: { dataset: { key: 't1' } } })
  t.mock.timers.tick(500)
  b.cylOnTouchEnd()
  assert.equal(card.data.mounted, true)
  assert.equal(hiddenNow(b), true)
  card.cylOnVeil()
  t.mock.timers.tick(FADE)
  assert.equal(hiddenNow(b), false)
})

test('a hidden bar stays hidden from the screen reader, and the card is no child of the root', () => {
  const b = cylMount(cylLoad(), configuration(5, {}))
  b.setData({ tabBarHidden: true })
  assert.equal(hiddenNow(b), true)
  const inside = wxml.find(root, (node) => node.tag === 'cyl-tab-card')
  assert.equal(inside, null, 'hiding the root must not hide the card')
  assert.ok(wxml.find(tree, (node) => node.tag === 'cyl-tab-card'))
})
