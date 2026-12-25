/**
 * [EN] The plus button is at the bar's centre only when both sides of its slot have the same width. A flex item may not shrink below its
 *      content, so a long title that cannot break (`Notifications` at 320 px) widened its slot and moved the plus button by 5 px (32 px
 *      with three long titles). The slots get `min-width: 0` and every title is one line with an ellipsis. These are the rules that
 *      guarantee equal widths; the measured result (plus centre against bar centre, within 1 px) is in example/test-ui and was measured in
 *      the DevTools simulator (docs/PlusButton-Symmetry.md "Centering").
 * [CN] 只有当 PlusButton 槽位两侧宽度相同时，它才位于 TabBar 中心。flex 项不会缩小到其内容以下，所以无法折行的长标题（320 px 下的
 *      `Notifications`）会撑宽自己的槽位，使 PlusButton 偏移 5 px（三个长标题时 32 px）。槽位设置 `min-width: 0`，所有标题单行省略。
 *      这些是保证等宽的规则；实测结果（PlusButton 中心与 TabBar 中心相差不超过 1 px）见 example/test-ui，并已在开发者工具模拟器中测量。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { declarations } = require('./helpers/wxss')

const SRC = path.join(__dirname, '..', 'src')
const bar = path.join(SRC, 'cyl-tab-bar', 'index.wxss')
const item = path.join(SRC, 'cyl-tab-bar-item', 'index.wxss')

const oneLine = (rule) => {
  assert.equal(rule['white-space'], 'nowrap')
  assert.equal(rule.overflow, 'hidden')
  assert.equal(rule['text-overflow'], 'ellipsis')
  assert.match(rule['max-width'] || '', /^100%$/)
}

test('every slot shares the bar equally: flex 1 with no minimum content width', () => {
  const slot = declarations(bar, '.cyl-tab')
  assert.match(slot.flex, /^1( 1 0(%|px)?)?$/, 'flex: 1')
  assert.equal(slot['min-width'], '0', 'a slot may shrink below its content, so a long title cannot widen it')
  assert.equal(slot['max-width'] || '', '', 'and nothing caps it')
})

test('the tab item inside a slot never exceeds the slot', () => {
  const host = declarations(bar, '.cyl-tab-item')
  assert.equal(host['min-width'], '0')
  assert.equal(host['max-width'], '100%')
})

test('every title is one line with an ellipsis: a tab, the plus button and More', () => {
  oneLine(declarations(item, '.cyl-item-title'))
  oneLine(declarations(bar, '.cyl-title'))
})

test('a title has room below its line for the tails of g, p and y, and gives it back: a tab, the plus button and More', () => {
  for (const rule of [declarations(item, '.cyl-item-title'), declarations(bar, '.cyl-title')]) {
    assert.equal(rule['line-height'], '12px')
    assert.equal(rule['padding-bottom'], '2px', 'the room, inside the box that clips')
    assert.equal(rule['margin-bottom'], '-2px', 'the same taken off outside, so the box holds 12 px of the column')
    assert.equal(rule['box-sizing'], undefined, 'the padding adds to the line, it is not taken from it')
  }
})

test('the plus slot and More add no width of their own (the slots stay equal)', () => {
  for (const selector of ['.cyl-plus-slot', '.cyl-more-slot']) {
    const rule = declarations(bar, selector)
    for (const name of ['flex', 'flex-grow', 'flex-basis', 'width', 'min-width', 'max-width', 'margin', 'margin-left', 'margin-right', 'padding', 'padding-left', 'padding-right']) {
      assert.equal(rule[name], undefined, `${selector} sets ${name}`)
    }
  }
})
