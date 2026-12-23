/**
 * [EN] Titles and identifiers of the card's rows (docs/Tab-Card.md, "Item model" and "Accessibility"): the title of a More row is the folded tab's
 *      title, else its identifier, else empty; a row of a long press card keeps the title it was given (no fallback, so an empty title is spoken
 *      as empty); the card has the `data-id` `cyl.tabCard` and a row `cyl.tabCard.row.<identifier>` (for UI tests), the identifier being the
 *      item's own, a folded tab's included. Run: `npm test`.
 * [CN] 卡片各行的标题与标识（docs/Tab-Card.md「Item model」「Accessibility」）：More 行的标题为折叠 Tab 的标题，否则为其 identifier，否则为空；长按卡片的行保持
 *      给定的标题（没有回退，因此空标题读作空）；卡片的标识为 `cyl.tabCard`，行为 `cyl.tabCard.row.<identifier>`（供 UI 测试使用），identifier 是条目自己的，折叠 Tab 的也一样。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { cylLoad, cylMount, configuration, tabs, moreSlot } = require('./helpers/cyl_bar_harness')
const { cardLoad, cardMount, DIR } = require('./helpers/cyl_card_harness')
const wxml = require('./helpers/wxml')

const folded = (extra) => cylMount(cylLoad(), { ...configuration(9, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(9, extra) })

test('a More row: the folded tab\'s title, else its identifier, else empty', () => {
  const b = folded((i) => (i === 7 ? { CYLTabBarItemTitle: '' } : i === 8 ? { CYLTabBarItemTitle: '', CYLTabBarItemIdentifier: '' } : {}))
  const rows = moreSlot(b).rows
  assert.equal(rows.length, 2)
  assert.equal(rows[0].title, 't7', 'no title: the identifier')
  assert.equal(rows[1].title, '', 'no title and no identifier: empty')
  const titled = moreSlot(folded(() => ({}))).rows
  assert.deepEqual(titled.map((row) => row.title), ['Tab 7', 'Tab 8'])
})

test('a More row carries the identifier of its tab, for the card\'s row identifier', () => {
  const rows = moreSlot(folded(() => ({}))).rows
  assert.deepEqual(rows.map((row) => row.identifier), ['t7', 't8'])
})

test('a row of a long press card keeps the title it has: no fallback to the identifier, an empty title is spoken as empty', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const config = { ...configuration(4, null), CYLTabBarControllerTabBarItemsAttributes: tabs(4, (i) => (i === 1 ? { CYLTabBarItemLongPressItems: [{ identifier: 'blank', title: '' }, { identifier: 'named', title: 'Named' }] } : {})) }
  const b = cylMount(cylLoad(), config)
  b.cylOnTouchStart({ currentTarget: { dataset: { key: 't1' } } })
  t.mock.timers.tick(500)
  b.cylOnTouchEnd()
  assert.deepEqual(b.data.cylPressRows.map((row) => [row.identifier, row.title, row.accessibilityLabel]), [['blank', '', ''], ['named', 'Named', 'Named']])
})

test('the card surface is `data-id="cyl.tabCard"` and a row `data-id="cyl.tabCard.row.<identifier>"`, never an `id`; a row without an identifier has none', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const surface = wxml.find(tree, (node) => (node.attrs.class || '').split(/\s+/).includes('cyl-card-surface'))
  assert.equal(surface.attrs['data-id'], 'cyl.tabCard')
  assert.equal(surface.attrs.id, undefined, 'an id with dots needs a special selector form and is not what the doc says')
  const row = wxml.find(tree, (node) => (node.attrs.class || '').split(/\s+/).includes('cyl-card-row'))
  assert.equal(row.attrs['data-id'], '{{item.testId}}')
  assert.equal(row.attrs.id, undefined)
  const card = cardMount(cardLoad(), {
    open: true, anchor: { x: 100, y: 700, width: 78, height: 48 },
    metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47 },
    items: [
      { key: 'a', identifier: 'sales', title: 'A', enabled: true, accessibilityIdentifier: 'other' },
      { key: 'b', identifier: '', title: 'B', enabled: true },
      { key: 'c', title: 'C', enabled: true },
    ],
  })
  assert.deepEqual(card.data.rows.map((entry) => entry.testId), ['cyl.tabCard.row.sales', '', ''])
})
