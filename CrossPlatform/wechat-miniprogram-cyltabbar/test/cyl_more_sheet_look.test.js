/**
 * [EN] How the More sheet looks (run in the WeChat DevTools simulator, unverified on a device; docs/More-Sheet.md "Accessibility" and the Mini Program section): the rows are keyed by their tab, not
 *      by position (a reader that presses "Move up" twice must not undo the first move), the divider has a key of its own and takes its text from the strings; a row icon is tinted for light and
 *      dark as the card's rows are; the end of the list keeps the bottom safe area free at both heights; the text size scales the texts and the row and divider heights, and a drag places
 *      a row by the same heights; the grabber's tap box is larger than its bar. Run: `npm test`.
 * [CN] More 面板的外观（已在微信开发者工具模拟器中运行，尚未在真机上验证；docs/More-Sheet.md「Accessibility」与小程序一节）：各行以其 Tab 为 key，而不是位置（读屏用户连按两次「上移」不能撤销第一次移动），
 *      分隔行有自己的 key 并取字符串中的文字；行图标与卡片的行一样按浅色与深色着色；列表末尾为底部安全区留出空白（两种高度都是如此）；文字大小缩放文字与行高、分隔行高度，
 *      拖动按相同的高度放置行；抓手的点击区域大于它的条。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const wxml = require('./helpers/wxml')
const { target } = require('../src/cyl-utils/cyl_more_sheet_order')
const { cardTheme } = require('../src/cyl-tab-card/cyl_tab_card')

const DIR = path.join(__dirname, '..', 'src', 'cyl-more-sheet')
const source = fs.readFileSync(path.join(DIR, 'index.wxml'), 'utf8')
const wxss = fs.readFileSync(path.join(DIR, 'index.wxss'), 'utf8')
const tree = wxml.parse(source)
const nodeOf = (test_) => wxml.find(tree, test_)

function mount(properties) {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(DIR, 'index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  Object.assign(data, properties)
  const sheet = {
    data, events: [],
    setData(patch) { Object.assign(this.data, patch) },
    triggerEvent(name, detail) { this.events.push({ name, detail }) },
    ...definition.methods,
  }
  sheet.cylBuild()
  return sheet
}

const items = ['A', 'B', 'C', 'D', 'E', 'F'].map((identifier) => ({ identifier, title: `Tab ${identifier}`, image: `${identifier}.png` }))
const open = (extra) => mount({ open: true, items, slots: 3, locked: 1, ...extra })

test('the rows are keyed by their tab: a tab keeps its key when it moves, so a reader button that is pressed twice moves the same row twice', () => {
  const before = open()
  const keyOf = (sheet, id) => sheet.data.list.find((row) => row.id === id).key
  const moved = open({ items: [items[0], items[1], items[2], items[4], items[3], items[5]] })
  for (const id of ['A', 'B', 'C', 'D', 'E', 'F']) {
    assert.equal(keyOf(moved, id), keyOf(before, id), `${id}: the same key at another place`)
    assert.equal(keyOf(before, id), id, `${id}: the tab's own identifier`)
  }
  assert.notDeepEqual(moved.data.list.map((row) => row.key), before.data.list.map((row) => row.key), 'the places differ')
  assert.match(source, /wx:key="key"/)
  assert.doesNotMatch(source, /wx:key="index"/)
})

test('every key is unique, also for tabs with no or a repeated identifier, and no tab takes the divider\'s key', () => {
  const odd = [undefined, '', 'X', 'X', 'cyl-sheet-divider', 'cyl-row-1'].map((identifier, i) => ({ identifier, title: `Tab ${i}` }))
  const sheet = open({ items: odd, slots: 3 })
  const keys = sheet.data.list.map((row) => row.key)
  assert.equal(new Set(keys).size, keys.length, JSON.stringify(keys))
  const divider = sheet.data.list.find((row) => row.kind === 'split')
  assert.equal(divider.key, 'cyl-sheet-divider')
  assert.equal(keys.filter((key) => key === 'cyl-sheet-divider').length, 1, 'a tab named like the divider gets another key')
  const plain = open({ items: odd, slots: 3, reorderable: false })
  assert.equal(new Set(plain.data.list.map((row) => row.key)).size, plain.data.list.length)
})

test('the divider draws the strings text, so a change of language while the sheet is up changes it too', () => {
  const divider = nodeOf((n) => n.attrs && /cyl-sheet-divider/.test(n.attrs.class || ''))
  assert.equal(divider.children[0].text, '{{strings.Divider}}')
  const sheet = open({ strings: { ...open().data.strings, Divider: 'Nicht in der Leiste' } })
  assert.equal(sheet.data.list.find((row) => row.kind === 'split').title, undefined, 'the list holds no text of its own for the divider')
  assert.equal(sheet.data.strings.Divider, 'Nicht in der Leiste')
})

test('a row icon is tinted as the card tints its rows: the row-icon gray of the mode, a drop shadow of the image shifted into a clipped box', () => {
  for (const isDark of [false, true]) {
    const sheet = open({ isDark })
    const gray = cardTheme({ isDark }).rowIcon
    for (const row of sheet.data.list.filter((r) => r.kind !== 'split')) {
      assert.equal(row.tintStyle, `filter: drop-shadow(${gray} 200px 0);`, `${isDark ? 'dark' : 'light'} ${row.id}`)
      assert.notEqual(gray, '#000000')
    }
  }
  assert.notEqual(cardTheme({ isDark: true }).rowIcon, cardTheme({ isDark: false }).rowIcon)
  const image = nodeOf((n) => n.tag === 'image')
  assert.equal(image.attrs.src, '{{item.image}}', 'the same source is drawn')
  assert.equal(image.attrs.style, '{{item.tintStyle}}')
  assert.equal(image.attrs.mode, 'aspectFit')
  const box = nodeOf((n) => n.attrs && n.attrs.class === 'cyl-sheet-icon')
  assert.equal(box.attrs['wx:if'], '{{item.image}}', 'a missing image draws no box')
  assert.equal(box.children[0].tag, 'image')
  assert.match(wxss, /\.cyl-sheet-icon \{[^}]*overflow: hidden;/)
  assert.match(wxss, /\.cyl-sheet-image \{[^}]*transform: translateX\(-200px\);/)
  const noImage = open({ items: items.map((item, i) => (i === 4 ? { ...item, image: undefined } : item)) })
  assert.equal(noImage.data.list.find((row) => row.id === 'E').image, '', 'no image, no source')
  assert.equal(open({ items: items.map((item) => ({ ...item, image: 'https://example.com/a.png' })) }).data.list[1].image, 'https://example.com/a.png', 'a remote image keeps its source')
})

test('the end of the list keeps the bottom safe area free, at both heights', () => {
  const list = nodeOf((n) => n.tag === 'scroll-view')
  assert.equal(list.children[list.children.length - 1].attrs.class, 'cyl-sheet-safe', 'the spacer is the last child of the list')
  assert.match(wxss, /\.cyl-sheet-safe \{[^}]*height: env\(safe-area-inset-bottom\);/)
  // The list, not the sheet, scrolls: whichever height class the sheet has, the spacer is inside the list.
  assert.match(source, /class="cyl-sheet \{\{isDark[^"]*\{\{detent === 'large' \? 'cyl-sheet-large' : 'cyl-sheet-medium'\}\}"/)
  assert.doesNotMatch(wxss.match(/\.cyl-sheet-medium \{[^}]*\}/)[0] + wxss.match(/\.cyl-sheet-large \{[^}]*\}/)[0], /padding|safe/)
})

test('the text size scales the texts and the heights of the rows and the divider; at 1 the sizes are the standard ones', () => {
  const standard = open()
  assert.deepEqual([standard.data.rowHeight, standard.data.dividerHeight], [56, 44])
  assert.match(standard.data.scaleStyle, /--cyl-sheet-text: 17px; --cyl-sheet-small: 13px;/)
  const big = open({ fontScale: 1.5 })
  assert.deepEqual([big.data.rowHeight, big.data.dividerHeight], [57, 52])
  assert.match(big.data.scaleStyle, /--cyl-sheet-text: 25\.5px; --cyl-sheet-small: 19\.5px;/)
  const huge = open({ fontScale: 3 })
  assert.deepEqual([huge.data.rowHeight, huge.data.dividerHeight], [90, 76])
  for (const missing of [0, -2, NaN, undefined]) {
    assert.equal(open({ fontScale: missing }).data.rowHeight, 56, `a scale of ${missing} is 1`)
  }
  const code = wxss.replace(/\/\*[\s\S]*?\*\//g, '')
  for (const selector of ['.cyl-sheet-title', '.cyl-sheet-button', '.cyl-sheet-explainer', '.cyl-sheet-divider', '.cyl-sheet-name', '.cyl-sheet-pinned']) {
    assert.match(code, new RegExp(`${selector.replace('.', '\\.')} \\{[^}]*font-size: var\\(--cyl-sheet-(text|small), \\d+px\\);`), `${selector} follows the text size`)
  }
  assert.match(source, /<view class="cyl-sheet [^"]*" style="\{\{scaleStyle\}\}"/, 'the sheet carries the variables')
  assert.match(source, /style="height: \{\{dividerHeight\}\}px;/)
  assert.match(source, /style="height: \{\{rowHeight\}\}px;/)
})

test('a drag at the text size 1.5 places the row by the scaled heights: a drop that differs from the standard heights is the scaled one', () => {
  const place = (sheet, offset) => {
    sheet.cylGripStart({ currentTarget: { dataset: { index: 5 } }, changedTouches: [{ identifier: 1, clientY: 0 }] })
    sheet.cylGripMove({ touches: [{ identifier: 1, clientY: offset }] })
    return sheet.data.dragTo
  }
  const heights = (sheet) => sheet.data.list.map((row) => (row.kind === 'split' ? sheet.data.dividerHeight : sheet.data.rowHeight))
  const expected = (sheet, offset) => {
    const list = sheet.data.list
    const top = heights(sheet).slice(0, 5).reduce((sum, h) => sum + h, 0) + offset
    return target(heights(sheet), list.findIndex((row) => row.kind === 'split'), 1, 5, top)
  }
  const standard = open()
  const scaled = open({ fontScale: 1.5 })
  const offset = [...Array(400).keys()].map((i) => -i).find((o) => expected(scaled, o) !== expected(standard, o))
  assert.notEqual(offset, undefined, 'there is a drag where the two sets of heights disagree')
  assert.equal(place(scaled, offset), expected(scaled, offset), 'the scaled heights')
  assert.notEqual(place(open(), offset), expected(scaled, offset), 'not the standard ones')
})

test('the grabber is a tap box larger than its bar (88 x 24 around 36 x 5), and Done and Restore are not inside it', () => {
  const grabber = nodeOf((n) => n.attrs && /cyl-sheet-grabber/.test(n.attrs.class || '') && n.attrs['data-role'] === 'grabber')
  assert.equal(grabber.attrs.bindtap, 'cylGrabberTap')
  assert.equal(grabber.children.length, 1)
  assert.equal(grabber.children[0].attrs.class, 'cyl-sheet-grabber-bar')
  assert.match(wxss, /\.cyl-sheet-grabber \{[^}]*width: 88px; height: 24px;/)
  assert.match(wxss, /\.cyl-sheet-grabber-bar \{ width: 36px; height: 5px;/)
  const head = nodeOf((n) => n.attrs && n.attrs.class === 'cyl-sheet-head')
  assert.equal(head.attrs.bindtap, undefined, 'a tap on Done or Restore must not reach a handler that changes the height')
})

test('the lock mark grows with the text size, as the row text does: every size of it is its standard size times the scale variable', () => {
  assert.match(open().data.scaleStyle, /--cyl-sheet-scale: 1;/)
  assert.match(open({ fontScale: 1.5 }).data.scaleStyle, /--cyl-sheet-scale: 1\.5;/)
  assert.match(open({ fontScale: 0 }).data.scaleStyle, /--cyl-sheet-scale: 1;/, 'a missing scale is 1')
  const rule = (name) => wxss.split('\n').find((line) => line.startsWith(`.${name} {`))
  const sizes = (line) => [...line.matchAll(/(width|height|border-radius|border): ([^;]+);/g)].map((match) => match[2])
  for (const name of ['cyl-sheet-lock', 'cyl-sheet-lock-shackle', 'cyl-sheet-lock-body']) {
    const found = sizes(rule(name))
    assert.ok(found.length >= 2, `${name} has sizes`)
    for (const size of found.filter((value) => /\d+px/.test(value) && !/solid var/.test(value) || /\d+px solid/.test(value))) {
      assert.match(size, /calc\(\d+px \* var\(--cyl-sheet-scale, 1\)\)/, `${name}: ${size}`)
    }
  }
  assert.match(source, /class="cyl-sheet-lock" aria-hidden="true"/, 'the lock stays hidden from the reader')
})
