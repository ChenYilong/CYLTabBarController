/**
 * [EN] The detail of `longpress`, `doubletap` and `longpressitem` (README, "Events"; docs/Tab-Card.md, "Mini Program (built)"): the page of the pressed tab
 *      or plus button (`pageIdentifier`, a copy of `pageParameters`) is in it, as in the detail of `select`, and the long press on More has no page
 *      (`pageIdentifier` empty, `pageParameters` null). Run: `npm test`.
 * [CN] `longpress`、`doubletap` 与 `longpressitem` 的 detail（README「Events」；docs/Tab-Card.md「Mini Program (built)」）：其中含被按 Tab 或 PlusButton 的页面
 *      （`pageIdentifier`，以及 `pageParameters` 的副本），与 `select` 的 detail 一样；长按 More 没有页面（`pageIdentifier` 为空，`pageParameters` 为 null）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey } = require('./helpers/cyl_bar_harness')

const ROW = [{ identifier: 'r1', title: 'Row 1' }]
const press = (b, key) => b.cylOnTouchStart({ currentTarget: { dataset: { key } } })
const mount = (n, options) => cylMount(cylLoad(), {
  ...configuration(n, { CYLTabBarItemPageParameters: { plus: true }, CYLTabBarItemLongPressItems: ROW }),
  CYLTabBarControllerTabBarItemsAttributes: tabs(n, (i) => (i === 1 ? { CYLTabBarItemPageParameters: { a: 1, nested: { b: 2 } }, CYLTabBarItemLongPressItems: ROW } : {})),
}, undefined, options)
const detailOf = (b, name) => b.events.filter((event) => event.name === name).map((event) => event.detail)

test('the long press of a tab with a page reports the page and a copy of its parameters', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount(4)
  press(b, 't1')
  t.mock.timers.tick(500)
  const [detail] = detailOf(b, 'longpress')
  assert.equal(detail.identifier, 't1')
  assert.equal(detail.pageIdentifier, 'p1')
  assert.deepEqual(detail.pageParameters, { a: 1, nested: { b: 2 } })
  assert.notEqual(detail.pageParameters, b.cylModel.items.find((item) => item.key === 't1').pageParameters, 'a copy, not the configured object')
  assert.equal(detail.isPlusButton, false)
})

test('the long press of the plus button reports its page, and a chosen row reports the page of the pressed tab', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount(4)
  const plusKey = b.cylModel.plusButton.key
  press(b, plusKey)
  t.mock.timers.tick(500)
  b.cylOnTouchEnd({ currentTarget: { dataset: { key: plusKey } } })
  const [plus] = detailOf(b, 'longpress')
  assert.deepEqual([plus.isPlusButton, plus.pageIdentifier, plus.pageParameters], [true, 'pp', { plus: true }])
  b.cylOnCardClosed()
  b.cylOnCardChoose({ detail: { key: 'press-0' } })
  b.cylOnCardClosed()
  const [item] = detailOf(b, 'longpressitem')
  assert.deepEqual([item.itemIdentifier, item.isPlusButton, item.pageIdentifier, item.pageParameters], ['r1', true, 'pp', { plus: true }])
  t.mock.timers.tick(1000)
  press(b, 't1')
  t.mock.timers.tick(500)
  b.cylOnTouchEnd({ currentTarget: { dataset: { key: 't1' } } })
  b.cylOnCardChoose({ detail: { key: 'press-0' } })
  b.cylOnCardClosed()
  const items = detailOf(b, 'longpressitem')
  assert.deepEqual([items[1].itemIdentifier, items[1].pageIdentifier, items[1].pageParameters], ['r1', 'p1', { a: 1, nested: { b: 2 } }])
})

test('the double tap reports the page of the tab and a copy of its parameters', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount(4, { stubs: false })
  b.cylPlayTapAnimation = () => {}
  b.cylPlayTabButtonTapFeedback = () => {}
  tap(b, 't1')
  tap(b, 't1')
  t.mock.timers.tick(1)
  const [detail] = detailOf(b, 'doubletap')
  assert.ok(detail, 'a double tap')
  assert.deepEqual([detail.identifier, detail.pageIdentifier, detail.pageParameters], ['t1', 'p1', { a: 1, nested: { b: 2 } }])
  assert.notEqual(detail.pageParameters, b.cylModel.items.find((item) => item.key === 't1').pageParameters)
})

test('the long press on More has no page: an empty pageIdentifier and null pageParameters', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = mount(5)
  press(b, moreKey(b))
  t.mock.timers.tick(500)
  const [detail] = detailOf(b, 'longpress')
  assert.equal(detail.isMore, true)
  assert.equal(detail.pageIdentifier, '')
  assert.strictEqual(detail.pageParameters, null)
})
