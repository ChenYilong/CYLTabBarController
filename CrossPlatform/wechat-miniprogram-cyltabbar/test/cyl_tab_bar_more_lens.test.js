'use strict'

// [EN] The lens of the bar where "More" folds tabs, after the merge of master: a press on "More" holds no lens (the selected tab keeps its lens),
//      a lens whose selected tab is folded into "More" travels from the "More" slot, and a style switch measures the slots again (the glass
//      style moves every left edge). Run: `npm test`.
// [CN] 合并 master 之后，折叠 Tab 到「More」的 TabBar 的透镜：按住「More」不持有透镜（选中的 Tab 保留其透镜）；选中项被折叠进「More」时，
//      透镜从「More」槽位开始移动；切换样式会重新测量槽位（玻璃样式改变每个左边缘）。运行：`npm test`。
const test = require('node:test')
const assert = require('node:assert/strict')

const { bar, tap, moreKey } = require('./helpers/cyl_bar_harness')

const touchStart = (b, key) => b.cylOnTouchStart({ type: 'touchstart', currentTarget: { dataset: { key } } })

test('a press on More holds no lens: the selected tab keeps its lens, and a press on a tab still holds that tab', (t) => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const b = bar(5, {})
  touchStart(b, moreKey(b))
  assert.equal(b.data.cylHeldKey, '', 'More is not a tab: nothing is held')
  touchStart(b, 't1')
  assert.equal(b.data.cylHeldKey, 't1', 'a tab is held as before')
})

test('a lens whose selected tab is folded into More travels from the More slot', () => {
  const b = bar(5, {})
  b.cylSelectIdentifier('t4')
  assert.equal(b.data.cylSlots.find((slot) => slot.isMore).selected, true, 'the folded tab is selected, so More looks selected')
  tap(b, 't1')
  assert.equal(b.data.cylLensTravelKey, 't1', 'the lens travels to the tapped tab')
  assert.notEqual(b.data.cylLensTravelX, 0, 'from where the More slot is, not from nowhere')
})

test('a style switch with the same tabs measures the slots again, since the glass style moves every left edge', () => {
  const b = bar(5, {}, undefined, undefined, { defer: true })
  assert.equal(b.cylQueryQueue.length, 0, 'the mount measurement was answered before the test starts')
  b.cylSetItemStyle('liquidGlass')
  assert.equal(b.cylQueryQueue.length, 1, 'the slots are asked for again')
})
