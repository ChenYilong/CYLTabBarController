/**
 * [EN] The names of the tab order have their rows: `moreSheetReorderingEnabled`, `tabOrderStorageKey` (with its default key and how to change it), `resetTabOrder()` and the event
 *      `reorder` (with its detail field `identifiers`), in the README and in docs/More-Sheet.md; the bilingual table of docs/WeChat-Mini-Program.md has the event and the key too. Run: `npm test`.
 * [CN] Tab 顺序的各个名称各有一行：`moreSheetReorderingEnabled`、`tabOrderStorageKey`（含默认键及其更换方式）、`resetTabOrder()` 与事件 `reorder`（含 detail 字段 `identifiers`），
 *      位于 README 与 docs/More-Sheet.md；docs/WeChat-Mini-Program.md 的双语表中同样有事件与键。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { DEFAULT_ORDER_KEY } = require('../src/cyl-utils/cyl_more_sheet_session')

const PACKAGE = path.join(__dirname, '..')
const ROOT = path.join(PACKAGE, '..', '..')
const read = (...parts) => fs.readFileSync(path.join(...parts), 'utf8').replace(/\r\n/g, '\n')
const readme = read(PACKAGE, 'README.md')
const sheetDoc = read(ROOT, 'docs', 'More-Sheet.md')

test('the three names have a row in the README and in the More sheet document', () => {
  for (const name of ['moreSheetReorderingEnabled', 'tabOrderStorageKey', 'resetTabOrder()']) {
    assert.ok(readme.includes(`\`${name}\``), `README: ${name}`)
    assert.ok(sheetDoc.includes(`| \`${name}\` |`), `docs/More-Sheet.md: ${name}`)
  }
  assert.match(readme, /`tabOrderStorageKey` \(String, default `cyl\.tabOrder\.cyl-tab-bar`,/)
  assert.match(sheetDoc, /\| `tabOrderStorageKey` \| String, default `cyl\.tabOrder\.cyl-tab-bar`;/)
})

test('the default key and the event are named where a reader needs them: the event with its detail field, the key with how to change it', () => {
  const wechat = read(ROOT, 'docs', 'WeChat-Mini-Program.md')
  for (const [name, text] of [['README', readme], ['docs/More-Sheet.md', sheetDoc]]) {
    assert.ok(text.includes(DEFAULT_ORDER_KEY), `${name} names the default key`)
    assert.match(text, /`reorder`/, `${name} names the event`)
    assert.match(text, /identifiers/, `${name} names the detail field`)
  }
  assert.ok(sheetDoc.includes('| `reorder` (event) | `detail.identifiers`'), 'docs/More-Sheet.md: the row of the event')
  assert.match(readme, /set the property to use another key/)
  assert.match(sheetDoc, /set the property to use another key/)
  assert.ok(wechat.includes(DEFAULT_ORDER_KEY) && /\| `reorder` \| 事件 \/ event \|/.test(wechat), 'the bilingual table has both')
})
