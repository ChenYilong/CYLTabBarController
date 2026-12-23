/**
 * [EN] The row title of the card (docs/Tab-Card.md, Layout and Rows): 22 px with a line height of 28 (Title 2), following the system text size with
 *      no upper limit (the WeChat font size setting, `fontSizeSetting` of `wx.getAppBaseInfo()`, 16 px being the standard), and a row grows as
 *      `max(63.3, title line height + 16)` with 8 px above and below the title, so the 63.3 pitch of the standard size does not change. The card is placed by its bottom edge: a row that
 *      grows pushes the top up. Run: `npm test`.
 * [CN] 卡片的行标题（docs/Tab-Card.md Layout 与 Rows）：约 21.7 px，跟随系统文字大小（微信字体大小设置，即 `wx.getAppBaseInfo()` 的 `fontSizeSetting`，标准为
 *      16 px），行高按 `max(63.3, 标题行高 + 16)` 增长，标题上下各 8 px，因此标准字号下的 63.3 行距不变。卡片按下边缘定位：行增高时顶部上移。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const { cardLoad, cardMount, DIR } = require('./helpers/cyl_card_harness')
const { cylLoad, cylMount, configuration, tap, moreKey } = require('./helpers/cyl_bar_harness')
const { declarations } = require('./helpers/wxss')

const CSS = path.join(DIR, 'index.wxss')
const props = (metrics) => ({
  open: true,
  anchor: { x: 155, y: 756, width: 80, height: 48 },
  metrics: { windowWidth: 390, windowHeight: 844, safeLeft: 0, safeRight: 0, safeTop: 47, ...metrics },
  items: [{ key: 'a', title: 'A', enabled: true }],
})

test('the title is 22 px in a line of 28, in a row with 8 px above and below and a 63.3 px minimum', () => {
  const title = declarations(CSS, '.cyl-card-title')
  assert.equal(title['font-size'], 'var(--cyl-card-title-size, 22px)')
  assert.equal(title['line-height'], 'var(--cyl-card-title-line, 28px)')
  const row = declarations(CSS, '.cyl-card-row')
  assert.equal(row['min-height'], '63.3px')
  assert.equal(row['padding-block'], '8px', 'the +16 of max(63.3, line + 16)')
  assert.equal(row['box-sizing'], 'border-box', 'the padding is inside the 63.3 minimum, so the standard pitch stays')
})

test('the card hands its title size and line height to the rows: 22 and 28 px at the standard size, scaled with the font size setting', () => {
  const definition = cardLoad()
  const style = (metrics) => cardMount(definition, props(metrics)).data.themeStyle
  assert.match(style(), /--cyl-card-title-size: 22px; --cyl-card-title-line: 28px;/)
  assert.match(style({ fontScale: 1 }), /--cyl-card-title-size: 22px; --cyl-card-title-line: 28px;/)
  assert.match(style({ fontScale: 1.5 }), /--cyl-card-title-size: 33px; --cyl-card-title-line: 42px;/)
  assert.match(style({ fontScale: 0.875 }), /--cyl-card-title-size: 19\.25px; --cyl-card-title-line: 24\.5px;/)
  assert.match(style({ fontScale: 4 }), /--cyl-card-title-size: 88px; --cyl-card-title-line: 112px;/, 'no upper limit')
  assert.match(style({ fontScale: 0 }), /--cyl-card-title-size: 22px;/, 'a bad scale is the standard')
  assert.match(style({ fontScale: -2 }), /--cyl-card-title-size: 22px;/)
})

test('the bar reads the font size setting: 16 px is the standard, anything else scales, a bad value is the standard, the scale has no limit', () => {
  const scale = (setting) => {
    const b = cylMount(cylLoad(), configuration(5, {}))
    global.wx.getAppBaseInfo = () => ({ theme: 'light', fontSizeSetting: setting })
    tap(b, moreKey(b))
    return b.data.cylCardMetrics.fontScale
  }
  assert.equal(scale(16), 1)
  assert.equal(scale(20), 1.25)
  assert.equal(scale(14), 0.875)
  assert.equal(scale(undefined), 1)
  assert.equal(scale('large'), 1)
  assert.equal(scale('20'), 1, 'a string is no setting')
  assert.equal(scale(0), 1)
  assert.equal(scale(-3), 1)
  assert.equal(scale(5), 0.3125, 'not bounded below')
  assert.equal(scale(200), 12.5, 'nor above')
  assert.equal(scale(40), 2.5)
  const none = cylMount(cylLoad(), configuration(5, {}))
  delete global.wx.getAppBaseInfo
  tap(none, moreKey(none))
  assert.equal(none.data.cylCardMetrics.fontScale, 1, 'a base library without the API')
})
