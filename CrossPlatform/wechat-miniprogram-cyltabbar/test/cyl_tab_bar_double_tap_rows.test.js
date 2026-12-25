/**
 * [EN] A row chosen from the More sheet or the card is no tap of the bar: it counts for no `doubletap`, and it ends one begun.
 * [CN] 从 More 面板或卡片中选择的行不是 TabBar 的点击：不计入 `doubletap`，并结束已开始的双击。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { bar, tap, cardTap } = require('./helpers/cyl_bar_harness')

const real = () => bar(5, {}, undefined, undefined, { stubs: false })
const tick = () => new Promise((resolve) => setTimeout(resolve, 5))
const doubleTaps = (b) => b.events.filter((event) => event.name === 'doubletap').map((event) => event.detail.identifier)
const chooseInSheet = (b, key) => b.cylOnSheetChoose({ detail: { identifier: key } })
const chooseInCard = (b, key) => { cardTap(b); b.cylOnCardChoose({ detail: { key } }); b.cylOnCardClosed() }

test('two taps on a tab are a double tap', async () => {
  const b = real()
  tap(b, 't0')
  tap(b, 't0')
  await tick()
  assert.deepEqual(doubleTaps(b), ['t0'])
})

test('a row of the sheet and then a tap on that tab are no double tap', async () => {
  const b = real()
  chooseInSheet(b, 't1')
  tap(b, 't1')
  await tick()
  assert.deepEqual(doubleTaps(b), [])
})

test('the same row of the card chosen twice is no double tap', async () => {
  const b = real()
  chooseInCard(b, 't4')
  chooseInCard(b, 't4')
  await tick()
  assert.equal(b.events.filter((event) => event.name === 'select' && event.detail.identifier === 't4').length > 0, true)
  assert.deepEqual(doubleTaps(b), [])
})

test('a row chosen between two taps on a tab ends the double tap', async () => {
  const b = real()
  tap(b, 't0')
  chooseInSheet(b, 't3')
  tap(b, 't0')
  await tick()
  assert.deepEqual(doubleTaps(b), [])
})
