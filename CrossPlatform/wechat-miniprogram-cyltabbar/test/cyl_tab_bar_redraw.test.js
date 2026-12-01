/**
 * [EN] What the bar draws after a tap, and how often it writes. Unlike older fakes, `setData` here runs the component's real
 *      observer, which does not render for the bar's own mirrored write, as in the mini program. Run: `npm test`.
 * [CN] 点击后 TabBar 绘制什么、写入多少次。与较早的假组件不同，这里的 `setData` 运行组件真实的 observer：它不会为 TabBar 自己的镜像
 *      写入重新渲染，与小程序一致。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

const CONFIGURATION = () => ({ CYLTabBarControllerTabBarItemsAttributes: [
  { CYLTabBarItemIdentifier: 'a', CYLTabBarItemTitle: 'A', CYLTabBarItemImage: 'a.png' },
  { CYLTabBarItemIdentifier: 'b', CYLTabBarItemTitle: 'B', CYLTabBarItemImage: 'b.png' },
  { CYLTabBarItemIdentifier: 'c', CYLTabBarItemTitle: 'C', CYLTabBarItemImage: 'c.png' }] })

function cylBar() {
  global.wx = { getSystemInfoSync: () => ({ theme: 'light' }), getAppBaseInfo: () => ({ theme: 'light' }) }
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, '../src/cyl-tab-bar/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  Object.assign(data, { configuration: CONFIGURATION(), loggedIn: true })
  const [observed, observer] = Object.entries(definition.observers)[0]
  const writes = []
  const played = []
  const bar = {
    data, writes, played, cylBadges: {}, cylCovers: {}, cylBadgeAttributes: {},
    setData(patch, callback) {
      writes.push(Object.keys(patch))
      Object.entries(patch).forEach(([key, value]) => {
        const slot = /^cylSlots\[(\d+)\]$/.exec(key)
        if (slot) this.data.cylSlots = this.data.cylSlots.map((old, i) => (i === Number(slot[1]) ? value : old))
        else this.data[key] = value
      })
      if (observed.split(',').some((key) => key.trim() in patch)) observer.call(this)
      if (callback) callback()
    },
    selectComponent: (id) => ({ cylPlayAnimation: () => played.push(id), cylStopAnimation() {} }),
    triggerEvent() {},
    ...definition.methods,
  }
  bar.cylPlayTapAnimation = () => {}
  bar.cylPlayTabButtonTapFeedback = () => {}
  bar.cylRecordTap = () => {}
  bar.cylLongPressed = false
  definition.lifetimes.attached.call(bar)
  return bar
}

const drawn = (bar) => bar.data.cylSlots.map((slot) => Boolean(slot.selected))
const tap = (bar, position) => bar.cylOnTap({ type: 'tap', currentTarget: { dataset: { key: bar.data.cylSlots[position].key } } })

test('a tap draws the tapped tab as selected and plays it, with no new configuration or badge from the app', () => {
  const bar = cylBar()
  bar.writes.length = 0
  tap(bar, 1)
  assert.deepEqual(drawn(bar), [false, true, false])
  assert.deepEqual(bar.played, [`#cyl-item-${bar.data.cylSlots[1].key}`])
  assert.equal(bar.writes.length, 1, 'selection, lens and the two changed tabs in one write')
  assert.deepEqual(bar.writes[0].filter((key) => key.startsWith('cylSlots')), ['cylSlots[0]', 'cylSlots[1]'])
})

test('the same configuration, badge and cover given again write nothing, so the bar does not flicker', () => {
  const bar = cylBar()
  bar.cylShowBadgeValue('b', '3')
  bar.cylSetCoverImage('a', 'cover.png')
  bar.writes.length = 0
  bar.setData({ configuration: CONFIGURATION() })
  bar.cylShowBadgeValue('b', '3')
  bar.cylSetCoverImage('a', 'cover.png')
  assert.deepEqual(bar.writes, [['configuration']], 'only the app\'s own write of its new object')
})

test('a badge change writes that tab alone', () => {
  const bar = cylBar()
  bar.writes.length = 0
  bar.cylShowBadgeValue('c', '5')
  assert.deepEqual(bar.writes, [['cylSlots[2]']])
  assert.match(JSON.stringify(bar.data.cylSlots[2]), /"5"/)
})

test('a cover has a dark image that follows the bar: the skin\'s style first, else the system', () => {
  const bar = cylBar()
  const cover = () => bar.data.cylSlots[0].cover.image
  bar.setData({ configuration: Object.assign(CONFIGURATION(), {
    CYLTabBarControllerThemes: { Default: {}, Dark: {} },
    CYLTabBarControllerThemeIdentifier: 'Default',
    CYLTabBarControllerDarkThemeIdentifier: 'Dark' }) })
  const themes = (identifier) => bar.cylSetThemeIdentifier(identifier)
  bar.cylSetCoverImage('a', 'light.png', '', 'dark.png')
  assert.equal(cover(), 'light.png')
  themes('Dark')
  assert.equal(cover(), 'dark.png', 'the dark skin in a light system')
  themes('Default')
  assert.equal(cover(), 'light.png')
  bar.cylSetCoverImage('a', 'only.png')
  themes('Dark')
  assert.equal(cover(), 'only.png', 'no dark image: the light one in both')
  bar.cylSetCoverImage('a', '', '', 'dark.png')
  assert.equal(bar.data.cylSlots[0].cover, null, 'a dark image without a light one is no cover')
})
