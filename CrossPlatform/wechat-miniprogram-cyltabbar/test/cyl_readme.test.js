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
  // [EN] PROPOSED events are in no README until the owner publishes them: they are named here, so a new event cannot slip in unlisted. [CN] 拟议的事件在所有者发布之前不出现在任何 README 中：在此点名，因此新事件不会漏列。
  const PROPOSED = ['reorder']
  const all = [...new Set([...source.matchAll(/triggerEvent\('([a-z]+)'/g)].map((match) => match[1]))]
  const emitted = all.filter((name) => !PROPOSED.includes(name))
  PROPOSED.forEach((name) => assert.ok(all.includes(name) && !readme.includes(`\`${name}\``), `${name} is emitted and in no README`))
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
  assert.match(flat, /`cylSelectAdjacent\(step\)` returns `true` only when it selected the neighbouring tab and `false` when it selected nothing \(no neighbour, a tab that needs login, or a tap that only closed a card\)/)
  assert.match(flat, /Every title is one line cut with an ellipsis, on every bar and in `cyl-tab-bar-item` used alone, also without a plus button and with `CYLPlusButtonKeepsItemsSymmetric: false`; a title that fitted before only by wrapping at a space is now cut\./)
})

test('the README tells a host author what the recovery does and does not do, and what the catcher and the veil leave out', () => {
  const flat = readme.replace(/\s+/g, ' ')
  // [EN] Each clause to its last word, so a changed sentence is a failing test. [CN] 每个从句都写到最后一个词，改动的句子会让测试失败。
  assert.ok(flat.includes('The recovery applies when `longpress` is bound on the bar or on an ancestor of it; a host\'s handler for it still gets the native `longpress` at about 350 ms (without an `identifier`), '
    + 'and then the recovered `select`, `reselect`, `plustap` or `loginrequired`, which cannot be told from the event of a tap; any `touchmove` cancels the recovery.'), 'the host author sentence')
  assert.ok(flat.includes('The recovery keeps the state of one touch (a second finger replaces the first). It was run in the WeChat DevTools simulator only.'), 'single touch, simulator only')
  assert.ok(flat.includes('a tap on it, wherever it lands (on a tab, the current tab, the plus button or More too), closes the card and goes no further, and so does a hold on it of 340 ms or more (the same recovery); a swipe, a double tap and a long press go no further either, '
    + 'so none of them selects, reselects, sends `plustap`, `longpress` or `longpressitem`, or opens a second card.'), 'the catcher sentence')
  assert.doesNotMatch(flat, /every other touch \([^)]*a long press/, 'a hold on the catcher closes the card, it does not stop there')
  assert.ok(flat.includes('The native navigation bar is outside the page: neither the veil nor the catcher covers it, and it stays usable while a card is open.'), 'the navigation bar')
  assert.ok(flat.includes('(detail: `index`, `identifier`, `title`, `pageIdentifier`, `pageParameters`, `context`, `isPlusButton`,'), 'the detail lists the title')
})
