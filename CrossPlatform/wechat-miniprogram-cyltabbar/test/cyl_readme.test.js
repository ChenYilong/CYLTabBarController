/**
 * [EN] The package README states what the bar does: its Events list names every event the bar emits, and the long press on More and the
 *      `identifier === undefined` filter that the example uses are written down. Run: `npm test`.
 * [CN] 包的 README 写明 TabBar 的行为：Events 列表列出 TabBar 发出的每个事件，并写明长按 More 以及示例所用的 `identifier === undefined` 过滤。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const readme = fs.readFileSync(path.join(__dirname, '..', 'README.md'), 'utf8')
const source = fs.readFileSync(path.join(__dirname, '..', 'src', 'cyl-tab-bar', 'index.js'), 'utf8')

test('the Events list names every event the bar emits', () => {
  const emitted = [...new Set([...source.matchAll(/triggerEvent\('([a-z]+)'/g)].map((match) => match[1]))]
  assert.ok(emitted.includes('longpressitem') && emitted.includes('longpress') && emitted.length >= 7, emitted.join())
  const line = /Events: ([^\n]*)/.exec(readme)[1]
  emitted.forEach((name) => assert.ok(line.includes(`\`${name}\``), `Events lists ${name}`))
})

test('the README says how a handler tells More\'s long press from a native one, and where the card opens', () => {
  assert.match(readme, /identifier === undefined/)
  assert.match(readme, /isMore/)
  assert.match(readme, /centred on the pressed tab or plus button and clamped/)
  assert.doesNotMatch(readme, /above the pressed tab or, centred on it/)
  assert.match(readme, /at most 5 pages/)
})
