/**
 * [EN] "More" opens the tab card (docs/Tab-Card.md, "The library More"): a tap measures the More slot and the window and hands them to the
 *      card, opening selects nothing and emits nothing, More looks selected while the card is open and the current tab keeps its look, a
 *      chosen folded tab leaves More selected and the card gone, the rows carry the doc's states (a dot for a badge, a check mark for the
 *      current tab, no icon column without an image), the card is wired in the template, and a tap on another tab only closes it.
 *      With the real card component behind the bar, the geometry case "moreAtRightEdge" of the shared table comes out. Run: `npm test`.
 * [CN] 「More」打开标签卡片（docs/Tab-Card.md「The library More」）：点击时测量 More 槽位与窗口并交给卡片；打开不选中任何项、不发出事件；
 *      卡片打开时 More 呈选中外观且当前 Tab 保持其外观；选中折叠 Tab 后 More 为选中、卡片消失；各行带文档规定的状态（角标对应圆点、当前 Tab
 *      对应勾选标记、没有图片则没有图标列）；卡片在模板中接线；点击其他 Tab 只关闭卡片。接入真实的卡片组件后，得到共享表中的
 *      "moreAtRightEdge" 几何用例。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { DIR, cylLoad, cylMount, configuration, bar, tap, moreKey, moreSlot, choose, tabs } = require('./helpers/cyl_bar_harness')
const { cardLoad, cardMount } = require('./helpers/cyl_card_harness')
const wxml = require('./helpers/wxml')

const CASES = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', '..', 'docs', 'PlusButton-Symmetry-Cases.json'), 'utf8')).card.cases
const names = (b) => b.events.map((event) => event.name)
const slot = (b, key) => b.data.cylSlots.find((candidate) => candidate.key === key)

test('a tap on More measures the More slot and the window, and hands them to the card', () => {
  const b = bar(5, {})
  tap(b, moreKey(b))
  assert.equal(b.data.cylMoreOpen, true)
  assert.deepEqual(b.data.cylCardAnchor, { x: 312, y: 776, width: 78, height: 48 })
  assert.deepEqual(b.data.cylCardMetrics, { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47, fontScale: 1 })
  assert.equal(b.data.cylCardRtl, false)
  assert.equal('cylMoreStyle' in b.data, false, 'nothing anchors on the bar height any more')
})

test('right to left: the bar\'s own direction reaches the card', () => {
  const b = bar(5, {})
  b.cylTestRects.direction = 'rtl'
  b.cylTestRects.more = { left: 0, top: 776, right: 78, bottom: 824, width: 78, height: 48 }
  tap(b, moreKey(b))
  assert.equal(b.data.cylCardRtl, true)
  assert.deepEqual(b.data.cylCardAnchor, { x: 0, y: 776, width: 78, height: 48 })
})

test('the safe area comes from the window info, a notch on both sides included', () => {
  const definition = cylLoad()
  global.wx.getWindowInfo = () => ({ windowWidth: 844, windowHeight: 390, safeArea: { left: 47, right: 797, top: 0, bottom: 390 } })
  const b = cylMount(definition, configuration(5, {}))
  tap(b, moreKey(b))
  assert.deepEqual(b.data.cylCardMetrics, { windowWidth: 844, windowHeight: 390, safeLeft: 47, safeRight: 47, safeTop: 0, fontScale: 1 })
  delete global.wx.getWindowInfo
  const old = cylMount(definition, configuration(5, {}))
  global.wx.getSystemInfoSync = () => ({ theme: 'light', windowWidth: 375, windowHeight: 667 })
  tap(old, moreKey(old))
  assert.deepEqual(old.data.cylCardMetrics, { windowWidth: 375, windowHeight: 667, safeLeft: 0, safeRight: 0, safeTop: 0, fontScale: 1 }, 'without getWindowInfo and a safe area')
})

test('with the real card behind the bar, the case "moreAtRightEdge" of the shared table comes out', () => {
  const b = bar(5, {})
  tap(b, moreKey(b))
  const card = cardMount(cardLoad(), {
    open: b.data.cylMoreOpen, anchor: b.data.cylCardAnchor, metrics: b.data.cylCardMetrics, items: b.data.cylMoreRows, rtl: b.data.cylCardRtl, isDark: b.data.cylCardIsDark, styleType: b.data.cylStyleType,
  })
  const expected = CASES.find((c) => c.name === 'moreAtRightEdge').frame
  const frame = card.data.frame
  ;[frame.x, frame.y, frame.width, frame.height].forEach((value, index) => assert.ok(Math.abs(value - expected[index]) <= 1, `frame ${index}: ${value} against ${expected[index]}`))
  assert.equal(card.data.rows.length, 2, 'two folded tabs, two rows')
})

test('the rows: unselected image, trailing dot for a badge, check mark for the current tab, no icon column without an image', () => {
  const b = cylMount(cylLoad(), { ...configuration(9, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(9, (i) => (i === 8 ? { CYLTabBarItemImage: '' } : { CYLTabBarItemSelectedImage: `t${i}-selected.png` })) })
  b.cylShowBadgeValue('t7', '12')
  const rows = moreSlot(b).rows
  assert.deepEqual(rows.map((row) => row.key), ['t7', 't8'])
  assert.deepEqual(rows.map((row) => row.image), ['t7.png', ''], 'no image: no icon column')
  assert.deepEqual(rows.map((row) => row.showsUnreadDot), [true, false])
  assert.deepEqual(rows.map((row) => row.checked), [false, false])
  assert.deepEqual(rows.map((row) => [row.kind, row.enabled]), [['normal', true], ['normal', true]])
  b.cylSelectIdentifier('t7')
  const selected = moreSlot(b).rows[0]
  assert.equal(selected.checked, true, 'the current folded tab has the check mark')
  assert.equal(selected.image, 't7.png', 'the unselected image, never the selected one')
  assert.equal(selected.title, 'Tab 7')
  assert.equal(selected.showsUnreadDot, true, 'the card draws the check in place of the dot')
  assert.deepEqual(Object.keys(selected).filter((key) => /Style|Color/.test(key)), [], 'no colour of the tab reaches the card')
})

test('More looks selected while the card is open and the current tab keeps its selected look', () => {
  const b = bar(5, {})
  assert.deepEqual([moreSlot(b).selected, moreSlot(b).looksSelected, moreSlot(b).open], [false, false, false])
  tap(b, moreKey(b))
  assert.deepEqual([moreSlot(b).selected, moreSlot(b).looksSelected, moreSlot(b).open], [false, true, true], 'selected look, but no selection')
  assert.equal(slot(b, 't0').selected, true)
  assert.equal(slot(b, 't0').looksSelected, true, 'the current tab keeps its look')
  assert.equal(b.data.selectedIdentifier, 't0')
  b.cylCloseMore()
  assert.deepEqual([moreSlot(b).selected, moreSlot(b).looksSelected, moreSlot(b).open], [false, true, true], 'the card still fades: More keeps its look')
  b.cylOnCardClosed()
  assert.deepEqual([moreSlot(b).selected, moreSlot(b).looksSelected, moreSlot(b).open], [false, false, false], 'until the card is gone')
})

test('a chosen folded tab: the card is gone, More is selected, every other tab is not', () => {
  const b = bar(5, {})
  tap(b, moreKey(b))
  choose(b, 't4')
  assert.equal(b.data.cylMoreOpen, false)
  assert.deepEqual([moreSlot(b).selected, moreSlot(b).looksSelected, moreSlot(b).open], [true, true, false])
  assert.deepEqual(b.data.cylSlots.filter((s) => s.looksSelected).map((s) => s.key), [moreKey(b)], 'only More')
  tap(b, moreKey(b))
  assert.deepEqual(b.data.cylSlots.filter((s) => s.looksSelected).map((s) => s.key), [moreKey(b)], 'open with a folded tab selected: still only More')
})

test('opening selects nothing and emits nothing; a tap on another tab or the plus button only closes the card', () => {
  const b = bar(5, {})
  tap(b, moreKey(b))
  assert.deepEqual(names(b), [])
  tap(b, 't1')
  assert.equal(b.data.cylMoreOpen, false)
  assert.deepEqual(names(b), [], 'the tap dismissed the card and was no selection')
  assert.equal(b.data.selectedIdentifier, 't0')
  tap(b, moreKey(b))
  tap(b, 'plus')
  assert.deepEqual([b.data.cylMoreOpen, names(b)], [false, []])
  tap(b, 't1')
  assert.deepEqual(names(b), ['select'], 'with the card closed a tab is selected as always')
})

test('More shows its dot while a folded tab has a badge, also with the card open', () => {
  const b = bar(5, {})
  b.cylShowBadgeValue('t4', '1')
  tap(b, moreKey(b))
  assert.equal(moreSlot(b).showsDot, true)
  assert.equal(moreSlot(b).rows[1].showsUnreadDot, true)
})

test('the title of More takes the selected colour while it looks selected, the first tab\'s', () => {
  const config = configuration(5, {})
  config.CYLTabBarControllerTabBarItemsAttributes[0].CYLTabBarItemTitleColor = '#112233'
  config.CYLTabBarControllerTabBarItemsAttributes[0].CYLTabBarItemSelectedTitleColor = '#445566'
  const b = cylMount(cylLoad(), config)
  assert.equal(moreSlot(b).titleStyle, 'color: #112233;')
  tap(b, moreKey(b))
  assert.equal(moreSlot(b).titleStyle, 'color: #445566;')
  assert.equal(moreSlot(b).dotStyle, 'background-color: #445566;')
})

test('the skins: a tab\'s own title colour (Ocean, Dark) never reaches the card; its colours are the style\'s', () => {
  for (const skin of [
    { bar: '#01579B', title: '#81D4FA', selected: '#FFFFFF' },
    { bar: '#141414', title: '#8E8E93', selected: '#FFFFFF' },
  ]) {
    const config = configuration(5, {})
    config.CYLTabBarControllerTabBarItemsAttributes.forEach((item) => {
      item.CYLTabBarItemTitleColor = skin.title
      item.CYLTabBarItemSelectedTitleColor = skin.selected
    })
    const b = cylMount(cylLoad(), config)
    tap(b, moreKey(b))
    choose(b, 't4')
    tap(b, moreKey(b))
    const card = cardMount(cardLoad(), {
      open: true, anchor: b.data.cylCardAnchor, metrics: b.data.cylCardMetrics, items: b.data.cylMoreRows, isDark: b.data.cylCardIsDark, styleType: b.data.cylStyleType,
    })
    const drawn = card.data.themeStyle + card.data.veilStyle + JSON.stringify(card.data.rows)
    assert.doesNotMatch(drawn, new RegExp(`${skin.title}|${skin.bar}`, 'i'), `the card of the ${skin.bar} skin has its own colours`)
    assert.doesNotMatch(card.data.themeStyle.match(/--cyl-card-text: #\w+/)[0], new RegExp(skin.selected, 'i'), 'the text is not the skin\'s selected title colour (white on the card\'s white)')
    assert.match(card.data.themeStyle, /--cyl-card-text: #(000000|ffffff)/, 'the style\'s primary text colour on its own fill')
  }
})

test('the template: the card is wired to the bar, with the old popup and mask gone', () => {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const card = wxml.find(tree, (node) => node.tag === 'cyl-tab-card')
  assert.ok(card, 'the bar has a cyl-tab-card')
  assert.equal(card.attrs.open, '{{(cylMoreOpen || cylPressOpen) && !tabBarHidden}}')
  assert.equal(card.attrs.items, '{{cylCardRows}}')
  assert.equal(card.attrs.anchor, '{{cylCardAnchor}}')
  assert.equal(card.attrs.metrics, '{{cylCardMetrics}}')
  assert.equal(card.attrs.rtl, '{{cylCardRtl}}')
  assert.equal(card.attrs['is-dark'], '{{cylCardIsDark}}')
  assert.equal('style-type' in card.attrs, false, 'the card is the same in every style')
  assert.equal(card.attrs['bind:choose'], 'cylOnCardChoose')
  assert.equal(card.attrs['bind:close'], 'cylCloseMore')
  assert.equal(wxml.find(tree, (node) => /cyl-more-(mask|panel|row)/.test(node.attrs.class || '')), null)
  const json = JSON.parse(fs.readFileSync(path.join(DIR, 'index.json'), 'utf8'))
  assert.equal(json.usingComponents['cyl-tab-card'], '../cyl-tab-card/index')
  const more = wxml.find(tree, (node) => node.attrs['wx:for'] === '{{cylSlots}}')
  assert.match(more.attrs.class, /item\.looksSelected/)
  assert.equal(more.attrs['aria-expanded'], '{{item.expanded}}')
  const glass = wxml.find(tree, (node) => /cyl-more-lens/.test(node.attrs.class || ''))
  assert.match(glass.attrs['wx:if'], /item\.looksSelected/)
})
