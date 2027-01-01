/**
 * [EN] The `card.row` numbers of docs/PlusButton-Symmetry-Cases.json against the card's stylesheet: where the icon, the title, the dot and the check mark
 *      sit in a row, measured from the border (tolerance 0.1; the case file rounds the mark centre to 32.3, the stylesheet has 32.25). Run: `npm test`.
 * [CN] docs/PlusButton-Symmetry-Cases.json 中的 `card.row` 数值与卡片样式表对照：图标、标题、圆点与勾选标记在行中的位置（自边框起算；容差 0.1，
 *      用例文件将标记中心舍入为 32.3，样式表为 32.25）。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { declarations } = require('./helpers/wxss')

const ROW = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', '..', 'docs', 'PlusButton-Symmetry-Cases.json'), 'utf8')).card.row
const CSS = path.join(__dirname, '..', 'src', 'cyl-tab-card', 'index.wxss')
const px = (value) => Number.parseFloat(value)
const near = (actual, expected, name) => assert.ok(Math.abs(actual - expected) <= 0.1, `${name}: stylesheet ${actual}, doc ${expected}`)

test('the stylesheet puts the icon, title, dot and check mark where card.row says', () => {
  const row = declarations(CSS, '.cyl-card-row')
  const plain = declarations(CSS, '.cyl-card-row-plain')
  const icon = declarations(CSS, '.cyl-card-icon')
  const title = declarations(CSS, '.cyl-card-title')
  const dot = declarations(CSS, '.cyl-card-dot')
  const lead = px(row['padding-inline-start'])
  near(lead, ROW.iconLead, 'iconLead')
  near(px(icon.width), ROW.iconSize, 'iconSize')
  near(px(icon.height), ROW.iconSize, 'iconSize (height)')
  near(px(title['margin-inline-start']), ROW.iconGap, 'iconGap')
  near(lead + px(icon.width) + px(title['margin-inline-start']), ROW.titleStart, 'titleStart')
  near(px(plain['padding-inline-start']), ROW.titleStartNoIcon, 'titleStartNoIcon')
  near(px(row['padding-inline-end']), ROW.titleEnd, 'titleEnd')
  const end = px(row['padding-inline-end'])
  near(end + px(dot['margin-inline-end']) + px(dot.width) + px(dot['margin-inline-start']), ROW.titleEndMarked, 'titleEndMarked')
  near(end + px(dot['margin-inline-end']) + px(dot.width) / 2, ROW.markCenter, 'markCenter')
  near(px(dot.width), ROW.dotSize, 'dotSize')
  near(px(row['padding-block']), ROW.titleMinMargin, 'titleMinMargin')
})
