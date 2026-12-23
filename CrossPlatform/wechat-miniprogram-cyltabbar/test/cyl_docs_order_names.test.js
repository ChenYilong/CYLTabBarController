/**
 * [EN] The three names of the tab order that are not embargoed have their rows: `moreSheetReorderingEnabled`, `tabOrderStorageKey` ("default: set by the library",
 *      with no value) and `resetTabOrder()`, in the README and in docs/More-Sheet.md. The PROPOSED names stay out of every README, document and skill: the default key
 *      and the event `reorder` are written in code only. Run: `npm test`.
 * [CN] 不受禁令限制的三个 Tab 顺序名称各有一行：`moreSheetReorderingEnabled`、`tabOrderStorageKey`（「default: set by the library」，不写具体值）与 `resetTabOrder()`，
 *      在 README 与 docs/More-Sheet.md 中。拟议的名称不出现在任何 README、文档与 skill 中：默认键与事件 `reorder` 只写在代码里。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { PROPOSED_DEFAULT_KEY } = require('../src/cyl-utils/cyl_more_sheet_session')

const PACKAGE = path.join(__dirname, '..')
const ROOT = path.join(PACKAGE, '..', '..')
const read = (...parts) => fs.readFileSync(path.join(...parts), 'utf8').replace(/\r\n/g, '\n')
const readme = read(PACKAGE, 'README.md')
const sheetDoc = read(ROOT, 'docs', 'More-Sheet.md')

function documents(dir, out = []) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.name === 'node_modules' || entry.name === '.git') continue
    const full = path.join(dir, entry.name)
    if (entry.isDirectory()) documents(full, out)
    else if (/\.(md|json)$/.test(entry.name)) out.push(full)
  }
  return out
}

test('the three names have a row in the README and in the More sheet document', () => {
  for (const name of ['moreSheetReorderingEnabled', 'tabOrderStorageKey', 'resetTabOrder()']) {
    assert.ok(readme.includes(`\`${name}\``), `README: ${name}`)
    assert.ok(sheetDoc.includes(`| \`${name}\` |`), `docs/More-Sheet.md: ${name}`)
  }
  assert.match(readme, /`tabOrderStorageKey` \(String, default: set by the library;/)
  assert.match(sheetDoc, /\| `tabOrderStorageKey` \| String, default: set by the library\./)
})

test('the proposed default key and the proposed event are in no README, document or skill', () => {
  const files = [...documents(path.join(ROOT, 'docs')), ...documents(PACKAGE), ...documents(path.join(ROOT, '.agents'))]
  assert.ok(files.length > 20, 'the documents were found')
  for (const file of files) {
    const text = read(file)
    assert.equal(text.includes(PROPOSED_DEFAULT_KEY), false, `${path.relative(ROOT, file)} names the proposed key`)
    assert.equal(/`reorder`/.test(text.replace(/`reorder` of the sheet/g, '')), false, `${path.relative(ROOT, file)} names the proposed event`)
  }
})
