'use strict'

// [EN] `longPressItems` of a tab or the plus button (docs/Tab-Card.md, "Item model"): plain objects {identifier, title, image, showsUnreadDot, kind,
//      enabled}. The reader keeps the valid ones in order (a title is required), localizes the title through `strings`, resolves the image as a
//      tab's, and defaults `kind` to normal and `enabled` to true. Anything else leaves the list empty. Run: `npm test`.
// [CN] Tab 或 PlusButton 的 `longPressItems`（docs/Tab-Card.md「Item model」）：普通对象 {identifier, title, image, showsUnreadDot, kind, enabled}。读取器按顺序保留有效项
//      （必须有标题），标题经 `strings` 本地化，图片按 Tab 的方式解析，`kind` 默认 normal，`enabled` 默认 true。其他情况得到空列表。运行：`npm test`。
const test = require('node:test')
const assert = require('node:assert/strict')
const { cylReadConfiguration } = require('../src/cyl-tab-bar/cyl_configuration')

const read = (items, plusItems, environment) => cylReadConfiguration({
  CYLTabBarControllerTabBarItemsAttributes: [
    { CYLTabBarItemIdentifier: 'a', CYLTabBarItemTitle: 'A', longPressItems: items },
    { CYLTabBarItemIdentifier: 'b', CYLTabBarItemTitle: 'B' },
  ],
  CYLTabBarControllerPlusButton: { CYLTabBarItemIdentifier: 'plus', CYLTabBarItemTitle: 'Post', longPressItems: plusItems },
}, environment)

test('valid entries are kept in order, with the defaults of the item model', () => {
  const model = read([
    { identifier: 'one', title: 'First item' },
    { identifier: 'two', title: 'Second item', showsUnreadDot: true, enabled: false, image: 'two.png' },
    { identifier: 'new', title: 'New item', kind: 'create' },
  ], undefined, { imageBasePath: '/img', strings: { 'First item': 'Erstes Element' } })
  assert.deepEqual(model.items[0].longPressItems, [
    { identifier: 'one', title: 'Erstes Element', image: '', showsUnreadDot: false, kind: 'normal', enabled: true },
    { identifier: 'two', title: 'Second item', image: '/img/two.png', showsUnreadDot: true, kind: 'normal', enabled: false },
    { identifier: 'new', title: 'New item', image: '', showsUnreadDot: false, kind: 'create', enabled: true },
  ])
})

test('a tab without the key, and the plus button, have a list too: empty without it, filled with it', () => {
  const model = read([{ identifier: 'one', title: 'One' }], [{ identifier: 'p', title: 'P' }])
  assert.deepEqual(model.items[1].longPressItems, [])
  assert.deepEqual(model.plusButton.longPressItems.map((item) => item.identifier), ['p'])
  assert.deepEqual(read([{ identifier: 'one', title: 'One' }]).plusButton.longPressItems, [])
})

test('what is not a list, and entries without a title, leave nothing', () => {
  for (const value of [null, 'rows', 7, {}, { title: 'x' }, [null, 'x', 3, { identifier: 'x' }, { title: 5 }]]) {
    assert.deepEqual(read(value).items[0].longPressItems, [], JSON.stringify(value))
  }
  assert.equal(read([{ identifier: 'a', title: 'A', kind: 'other' }]).items[0].longPressItems[0].kind, 'normal', 'an unknown kind is normal')
})

test('a row without an identifier or a title is dropped (docs/Tab-Card.md, "Item model"); an empty identifier or title is kept, as the doc does not check it', () => {
  const rows = read([
    { title: 'No identifier' }, { identifier: 7, title: 'Wrong type' }, { identifier: null, title: 'Null' }, { identifier: 'no-title' }, { identifier: 'bad', title: 5 },
    { identifier: 'kept', title: '' }, { identifier: '', title: 'Empty identifier' }, { identifier: 'ok', title: 'Fine' },
  ]).items[0].longPressItems
  assert.deepEqual(rows.map((row) => [row.identifier, row.title]), [['kept', ''], ['', 'Empty identifier'], ['ok', 'Fine']])
})

test('a list the base library hands over as an index-keyed object is read as the list (measured in simulator version 2.02, base library 3.18.1)', () => {
  const model = read({ 0: { identifier: 'one', title: 'One' }, 1: { identifier: 'two', title: 'Two', kind: 'create' } }, { 0: { identifier: 'p', title: 'P' } })
  assert.deepEqual(model.items[0].longPressItems.map((item) => [item.identifier, item.kind]), [['one', 'normal'], ['two', 'create']])
  assert.deepEqual(model.plusButton.longPressItems.map((item) => item.identifier), ['p'])
  assert.deepEqual(read({ a: { title: 'x' } }).items[0].longPressItems, [], 'an object with other keys is no list')
})

test('the key is `CYLTabBarItemLongPressItems` on a tab and on the plus button; `longPressItems` stays an alias and the key wins when both are set', () => {
  const model = cylReadConfiguration({
    CYLTabBarControllerTabBarItemsAttributes: [
      { CYLTabBarItemIdentifier: 'a', CYLTabBarItemTitle: 'A', CYLTabBarItemLongPressItems: [{ identifier: 'key', title: 'Key' }] },
      { CYLTabBarItemIdentifier: 'b', CYLTabBarItemTitle: 'B', longPressItems: [{ identifier: 'alias', title: 'Alias' }] },
      { CYLTabBarItemIdentifier: 'c', CYLTabBarItemTitle: 'C', CYLTabBarItemLongPressItems: [{ identifier: 'key', title: 'Key' }], longPressItems: [{ identifier: 'alias', title: 'Alias' }] },
      { CYLTabBarItemIdentifier: 'd', CYLTabBarItemTitle: 'D', CYLTabBarItemLongPressItems: 'bad', longPressItems: [{ identifier: 'alias', title: 'Alias' }] },
    ],
    CYLTabBarControllerPlusButton: { CYLTabBarItemIdentifier: 'plus', CYLTabBarItemTitle: 'Post', CYLTabBarItemLongPressItems: [{ identifier: 'p', title: 'P' }] },
  })
  assert.deepEqual(model.items.map((item) => item.longPressItems.map((row) => row.identifier)), [['key'], ['alias'], ['key'], []])
  assert.deepEqual(model.plusButton.longPressItems.map((row) => row.identifier), ['p'])
})

// [EN] A key that is set to null is set: it wins over the alias and leaves no row; a dot needs the value true, not a truthy word.
// [CN] 设为 null 的键也算已设置：它优先于别名，并且不产生任何行；圆点要求值为 true，而不是其他看似为真的词。
test('a null key wins over the alias and leaves no row; showsUnreadDot is a dot only when it is true', () => {
  const model = cylReadConfiguration({
    CYLTabBarControllerTabBarItemsAttributes: [
      { CYLTabBarItemIdentifier: 'a', CYLTabBarItemTitle: 'A', CYLTabBarItemLongPressItems: null, longPressItems: [{ identifier: 'alias', title: 'Alias' }] },
    ],
  })
  assert.deepEqual(model.items[0].longPressItems, [])
  const rows = read([
    { identifier: 'yes', title: 'Yes', showsUnreadDot: 'yes' },
    { identifier: 'one', title: 'One', showsUnreadDot: 1 },
    { identifier: 'true', title: 'True', showsUnreadDot: true },
  ]).items[0].longPressItems
  assert.deepEqual(rows.map((row) => [row.identifier, row.showsUnreadDot]), [['yes', false], ['one', false], ['true', true]])
})

test('a row whose title is an empty string is kept (the title only has to be a string); a title that is no string leaves no row', () => {
  const rows = read([{ identifier: 'blank', title: '' }, { identifier: 'no' }, { identifier: 'num', title: 5 }, { identifier: 'ok', title: 'Ok' }]).items[0].longPressItems
  assert.deepEqual(rows.map((row) => [row.identifier, row.title]), [['blank', ''], ['ok', 'Ok']])
})
