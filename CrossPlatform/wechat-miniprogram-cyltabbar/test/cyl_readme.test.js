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
  // [EN] The whole clause on one sentence (a line break may fall inside it), not a stub left behind by an edit. [CN] 整个从句在同一句中（其中可以换行），而不是编辑后遗留的残句。
  assert.match(readme.replace(/\s+/g, ' '), /The card is the one of "More", above the pressed tab or plus button, centred on it and clamped to the window;/)
  assert.doesNotMatch(readme.replace(/\s+/g, ' '), /above the card is centred/)
  assert.match(readme, /by `isMore`, never by an empty `identifier`/)
  assert.match(readme, /at most 5 pages/)
})

test('the README states the closing of the card by a resize without a device switch, the data-id selectors, and the two changed behaviours', () => {
  const flat = readme.replace(/\s+/g, ' ')
  assert.match(flat, /a window resize or rotation \(`wx\.onWindowResize`\)/)
  assert.doesNotMatch(flat, /device switch/, 'a device switch restarts the app: it is no resize the card hears')
  assert.doesNotMatch(flat, /\[id="cyl\.tabCard"\]/, 'the test ids are data-id attributes')
  assert.match(flat, /select them as `\[data-id="cyl\.tabCard"\]`/)
  assert.match(flat, /`cylSelectAdjacent\(step\)` returns `true` only when it selected the neighbouring tab and `false` when it selected nothing \(no neighbour, or a tap that only closed a card\)/)
  assert.match(flat, /Every title is one line cut with an ellipsis, on every bar and in `cyl-tab-bar-item` used alone, also without a plus button and with `CYLPlusButtonKeepsItemsSymmetric: false`; a title that fitted before only by wrapping at a space is now cut\./)
})
