/**
 * [EN] The demo rows of the long press card (docs/Tab-Card.md, "Acceptance"): with the Home switch "Long press on tabs" on, the first tab has 1 row, the
 *      second 2 with a dot on one, the third 5 (one without an image, one with a dot, one `create`), the plus button 2 (one `create`), and the other
 *      tabs have rows with images (a dot, a `create`). The titles are generic, and each is a key of the example's strings table. Without the switch
 *      the configuration is untouched. Run: `npm test`.
 * [CN] 长按卡片的演示行（docs/Tab-Card.md「Acceptance」）：首页开关「长按 Tab」打开时，第一个 Tab 有 1 行，第二个有 2 行（其中一行带圆点），第三个有 5 行（一行没有
 *      图片、一行带圆点、一行 `create`），PlusButton 有 2 行（一行 `create`），其他 Tab 的行带图片（含圆点与 `create`）。标题是通用的，且都是示例字符串表的键。开关关闭时
 *      配置保持不变。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { exampleBar, EXAMPLE } = require('./helpers/cyl_example_bar')

const GENERIC = ['Row 1', 'Row 2', 'Row 3', 'Row 4', 'New item']
const configuration = () => ({
  CYLTabBarControllerTabBarItemsAttributes: ['home', 'city', 'message', 'mine', 'extra'].map((identifier) => ({ CYLTabBarItemIdentifier: identifier })),
  CYLTabBarControllerPlusButton: { CYLTabBarItemIdentifier: 'plus' },
})
const rows = (on = true) => {
  const { bar } = exampleBar()
  const result = bar.cylWithLongPressItems(configuration(), { longPressEnabled: on })
  return { result, tabs: (result.CYLTabBarControllerTabBarItemsAttributes || []).map((tab) => tab.CYLTabBarItemLongPressItems), plus: result.CYLTabBarControllerPlusButton.CYLTabBarItemLongPressItems }
}
const summary = (list) => list.map((row) => `${row.title}${row.image || row.kind === 'create' ? '' : ' (no image)'}${row.showsUnreadDot ? ' (dot)' : ''}${row.kind === 'create' ? ' (create)' : ''}`)

test('the rows per tab: 1, 2 with a dot, 5 with one without an image, a dot and a create row; the plus button 2; the others have images', () => {
  const { tabs, plus } = rows()
  assert.deepEqual(summary(tabs[0]), ['Row 1'])
  assert.deepEqual(summary(tabs[1]), ['Row 1 (dot)', 'Row 2'])
  assert.deepEqual(summary(tabs[2]), ['Row 1', 'Row 2 (no image)', 'Row 3 (dot)', 'Row 4', 'New item (create)'])
  assert.deepEqual(summary(plus), ['Row 1', 'New item (create)'])
  assert.deepEqual(summary(tabs[3]), ['Row 1', 'Row 2 (dot)', 'New item (create)'])
  assert.deepEqual(summary(tabs[4]), ['Row 1', 'Row 2 (dot)', 'New item (create)'])
})

// [EN] The rows of the acceptance table of docs/Tab-Card.md, by identifier and title: other platforms' demos must supply the same ones.
// [CN] docs/Tab-Card.md 验收表中的行（标识与标题）：其他平台的演示必须提供相同的行。
test('the identifiers and titles are those of the acceptance table: row1 to row4 and create', () => {
  const { tabs, plus } = rows()
  const pairs = (list) => list.map((row) => [row.identifier, row.title, row.kind === 'create' ? 'create' : 'normal'])
  assert.deepEqual(pairs(tabs[0]), [['row1', 'Row 1', 'normal']])
  assert.deepEqual(pairs(tabs[1]), [['row1', 'Row 1', 'normal'], ['row2', 'Row 2', 'normal']])
  assert.deepEqual(pairs(tabs[2]), [['row1', 'Row 1', 'normal'], ['row2', 'Row 2', 'normal'], ['row3', 'Row 3', 'normal'], ['row4', 'Row 4', 'normal'], ['create', 'New item', 'create']])
  assert.deepEqual(pairs(plus), [['row1', 'Row 1', 'normal'], ['create', 'New item', 'create']])
  assert.deepEqual(tabs[1].map((row) => Boolean(row.showsUnreadDot)), [true, false], 'row1 of the second tab has the dot')
  assert.deepEqual(tabs[2].map((row) => [Boolean(row.image), Boolean(row.showsUnreadDot)]), [[true, false], [false, false], [true, true], [true, false], [false, false]], 'row2 has no icon, row3 the dot')
})

test('every row has an identifier (unique in its list), every normal row but one has an image the example ships, and the titles are generic', () => {
  const { tabs, plus } = rows()
  ;[...tabs, plus].forEach((list) => {
    assert.equal(new Set(list.map((row) => row.identifier)).size, list.length)
    list.forEach((row) => {
      assert.ok(row.identifier)
      assert.ok(GENERIC.includes(row.title), row.title)
      if (row.image) assert.ok(fs.existsSync(path.join(EXAMPLE, row.image)), row.image)
    })
  })
  assert.equal([...tabs, plus].flat().filter((row) => !row.image && row.kind !== 'create').length, 1, 'exactly one normal row without an image')
})

test('without the switch the configuration is the one given', () => {
  const { bar } = exampleBar()
  const config = configuration()
  assert.equal(bar.cylWithLongPressItems(config, { longPressEnabled: false }), config)
})

test('each title is a key of the example\'s strings (the bar passes them down) and of the demo strings of every language', () => {
  const source = fs.readFileSync(path.join(EXAMPLE, 'custom-tab-bar', 'index.js'), 'utf8')
  const titles = /\['Home',([^\]]*)\]\.forEach/.exec(source)[1]
  GENERIC.forEach((title) => assert.ok(titles.includes(`'${title}'`), `${title} is in the bar's title list`))
  const strings = fs.readFileSync(path.join(EXAMPLE, 'utils', 'cyl_demo_strings.js'), 'utf8')
  GENERIC.forEach((title) => assert.ok((strings.match(new RegExp(`"${title}":`, 'g')) || []).length >= 3, `${title} has a text in en, zh-Hans and zh-Hant`))
})
