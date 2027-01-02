/**
 * [EN] What the docs of the Mini Program say is the code's, for the places this test reads: the numbers of "Limits of the Mini Program code" (docs/Tab-Card.md),
 *      the numbers of the rows E22 and E23 and of the veil row (docs/PlusButton-Symmetry.md and docs/Tab-Card.md): the veil at `z-index` 99 below the bar's 100, the catcher
 *      and the card at 101, the recovery bounds of 340 ms (hold) and 60 ms (wait), the corner radius of 36 px, the check mark of 9.6 px drawn in CSS, the fixed dot
 *      colours, the `data-id` on the card only, `bindtap` on the veil and `catchtap` on the catcher; the three places that say a long press on "More" opens the card
 *      of the folded tabs and its lift opens no sheet (status block, Behavior, D13) and E23, and that none of them still says "as built" or "to change when the More sheet lands"; no tracker number ("item 27") and no word of the history ("base commit").
 *      Not read by this test: the figures of the status block (16 passed, 3 skipped, 2 failed), the 5 rows of the example card, the safe-top formula, the default
 *      long press duration of 0.5 s (they are measurements or constants of other modules).
 *      Run: `npm test`.
 * [CN] 本测试读到的地方，文档中关于小程序的数字就是代码里的数字：docs/Tab-Card.md「Limits of the Mini Program code」、E22 与 E23 行以及遮罩行：遮罩 `z-index` 99（低于 TabBar 的 100），
 *      捕获层与卡片 101，补回的界限 340 ms（按住）与 60 ms（等待），圆角半径 36 px，以 CSS 绘制的 9.6 px 勾选标记，固定的圆点颜色，`data-id` 只在卡片上，遮罩用 `bindtap`、捕获层用 `catchtap`；
 *      三处说明长按「More」打开折叠 Tab 的卡片、其抬起不打开面板（状态块、Behavior、D13）以及 E23，并且其中不再有「as built」或「to change when the More sheet lands」；文档中没有工单编号（「item 27」），也没有只在历史中才有意义的词（「base commit」）。
 *      本测试不读：状态块中的数字（16 通过、3 跳过、2 失败）、示例卡片的 5 行、安全区顶部公式、默认长按时长 0.5 s（它们是测量值或别的模块的常量）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { HOLD_MS, WAIT_MS } = require('../src/cyl-utils/cyl_tap_recovery')
const { CARD } = require('../src/cyl-tab-card/cyl_tab_card')

const DOCS = path.join(__dirname, '..', '..', '..', 'docs')
const read = (...parts) => fs.readFileSync(path.join(...parts), 'utf8').replace(/\r\n/g, '\n')
const tabCard = read(DOCS, 'Tab-Card.md').replace(/\s+/g, ' ')
const symmetry = read(DOCS, 'PlusButton-Symmetry.md').replace(/\s+/g, ' ')
const rowOf = (id) => symmetry.slice(symmetry.indexOf(`| ${id} | Mini Program`), symmetry.indexOf(' accepted, 25 Dec 2026 |', symmetry.indexOf(`| ${id} | Mini Program`)))
const src = (...parts) => read(__dirname, '..', 'src', ...parts)
const limits = tabCard.slice(tabCard.indexOf('## Limits of the Mini Program code'), tabCard.indexOf('## Platform status'))
const rule = (file, selector) => new RegExp(`${selector.replace('.', '\\.')}\\s*\\{[^}]*\\}`).exec(read(__dirname, '..', 'src', file))[0]

test('the limits list says the numbers the stylesheets and the constants have', () => {
  assert.ok(limits.length > 200, 'the section is found')
  assert.match(limits, /`z-index` 99, below the bar's 100, and the transparent catcher and the card are at 101/)
  assert.match(rule('cyl-tab-card/index.wxss', '.cyl-card-veil'), /z-index: 99;/)
  assert.match(rule('cyl-tab-card/index.wxss', '.cyl-card-surface'), /z-index: 101;/)
  assert.match(rule('cyl-tab-bar/index.wxss', '.cyl-bar-catcher'), /z-index: 101;/)
  assert.match(rule('cyl-tab-bar/index.wxss', '.cyl-tab-bar'), /z-index: 100;/)
  assert.match(limits, /an unmoved hold of 340 ms or more that ends without a tap acts as the tap 60 ms after the lift/)
  assert.deepEqual([HOLD_MS, WAIT_MS], [340, 60])
  assert.match(limits, /`border-radius` 36 px, which is `min\(36, height \/ 2\)`/)
  assert.equal(CARD.circularRadius, 36)
  assert.match(limits, /a 9\.6 px box with a rotated corner of two borders/)
  assert.match(read(__dirname, '..', 'src', 'cyl-tab-card', 'index.wxss'), /\.cyl-card-check \{|\.cyl-card-check,/)
})

test('the Mini Program rows of the two docs carry no tracker number and no word of the history', () => {
  for (const file of ['Tab-Card.md', 'PlusButton-Symmetry.md']) {
    const text = read(DOCS, file)
    assert.doesNotMatch(text, /\(item 27\)/, `${file}: no tracker number`)
    assert.doesNotMatch(text, /base commit/i, `${file}: no word that means something only inside the history`)
  }
})

test('E22, E23 and the veil row say the numbers of the code and of the stylesheets', () => {
  const e22 = rowOf('E22')
  const e23 = rowOf('E23')
  assert.ok(e22.length > 200 && e23.length > 100, 'the rows are found')
  assert.match(e22, /the veil is at `z-index` 99, the catcher and the card at 101/)
  assert.match(e22, /corners are CSS circles \(36 px\)/)
  assert.equal(CARD.circularRadius, 36)
  assert.match(e22, /fixed `#007AFF` \/ `#0A84FF`/)
  assert.match(e23, /a hold of 340 ms up to the long press duration \(499 ms at the default 0\.5 s\)/)
  assert.match(e23, /acts as the tap 60 ms after the lift/)
  assert.deepEqual([HOLD_MS, WAIT_MS], [340, 60])
  const veilRow = tabCard.slice(tabCard.indexOf('| Mini Program | a `position: fixed` sibling'), tabCard.indexOf('native components (map, video, canvas)'))
  assert.match(veilRow, /at `z-index` 99, below the bar's 100, plus a transparent catcher above the bar that closes the card \(the catcher and the card at 101\)/)
  assert.match(src('cyl-tab-card', 'cyl_tab_card.js'), /#007aff/)
  assert.match(src('cyl-tab-card', 'cyl_tab_card.js'), /#0a84ff/)
  assert.match(rule('cyl-tab-card/index.wxss', '.cyl-card-check'), /width: 9\.6px;/)
  assert.match(tabCard, /draws it in CSS, a 9\.6 px box/)
})

test('the card carries data-id only on its surface, the veil uses bindtap and the catcher catchtap', () => {
  assert.match(limits, /`data-id="cyl\.tabCard"` is on the card surface only, not on the veil\. The veil uses `bindtap`/)
  assert.match(limits, /the catcher uses `catchtap`/)
  assert.match(tabCard, /The Mini Program puts `cyl\.tabCard` on the card only/)
  const wxml = src('cyl-tab-card', 'index.wxml').split('\n')
  const veil = wxml.find((l) => l.includes('cyl-card-veil '))
  const surface = wxml.find((l) => l.includes('data-id="cyl.tabCard"'))
  assert.ok(veil && surface && veil !== surface, 'the veil and the surface are different elements')
  assert.doesNotMatch(veil, /data-id="cyl\.tabCard"/)
  assert.match(veil, /bindtap="cylOnVeil"/)
  assert.match(src('cyl-tab-bar', 'index.wxml'), /class="cyl-bar-catcher"[^>]*catchtap="cylOnCatcherTap"/)
})

test('a long press on "More" opens the card of the folded tabs: said in the three places and in E23, with no "as built" left', () => {
  const status = tabCard.slice(0, tabCard.indexOf('## '))
  assert.match(status, /a long press on "More" opens the card of the folded tabs/)
  const behavior = tabCard.slice(tabCard.indexOf('## Behavior'), tabCard.indexOf('## Limits of the iOS code'))
  assert.match(behavior, /On the Mini Program the component fires `longpress` .* and opens the card of the folded tabs, because it cannot see whether the page binds `longpress`; the lift selects nothing and opens no sheet/)
  const d13 = tabCard.slice(tabCard.indexOf('| D13 |'), tabCard.indexOf('| D14 |'))
  assert.match(d13, /fires `longpress` \(`isMore: true`\) and opens the card of the folded tabs, and its lift selects nothing and opens no sheet/)
  assert.match(rowOf('E23'), /that hold on "More" opens the More sheet, as a tap does; a long press of "More" \(0\.5 s\) fires `longpress` and opens the card of the folded tabs/)
  for (const text of [status, behavior, d13, rowOf('E23'), symmetry.slice(0, symmetry.indexOf('## '))]) {
    assert.doesNotMatch(text, /to change when the More sheet lands|as built, to change|as built; to change/)
  }
})

test('the card recovery text says a second finger replaces the first, as the module does', () => {
  assert.match(limits, /a second finger replaces the first/)
})

test('no document says the Mini Program More sheet ran in no simulator', () => {
  const readme = fs.readFileSync(path.join(__dirname, '..', 'README.md'), 'utf8')
  for (const text of [tabCard, symmetry, readme]) {
    assert.doesNotMatch(text, /run in no simulator|None of it ran/)
  }
})
