/**
 * [EN] The plus button's title lines up with the tabs' titles. The title sits in a box (for the badge of a title-only button);
 *      as inline text there it takes the box's larger line height and sits 8 px lower than the tab titles (seen in DevTools).
 * [CN] PlusButton 标题与各 Tab 标题对齐。标题位于一个容器中（用于只有标题的按钮的角标）；若按行内文本排版，会采用容器更大的行高，比 Tab 标题低 8 px
 *      （开发者工具中实测）。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const wxss = fs.readFileSync(path.join(__dirname, '../src/cyl-tab-bar/index.wxss'), 'utf8')

test('the title in the plus button\'s title box is a block with no spacing of its own', () => {
  const rule = /\.cyl-plus-title-box > \.cyl-title \{([^}]*)\}/.exec(wxss)
  assert.ok(rule, 'the rule exists')
  assert.match(rule[1], /display:\s*block;/)
  assert.match(rule[1], /margin-top:\s*0;/)
})
