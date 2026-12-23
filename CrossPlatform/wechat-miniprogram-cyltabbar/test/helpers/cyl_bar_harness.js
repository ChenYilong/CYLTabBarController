/**
 * [EN] The fake runtime of the bar tests: the real component definition (src/cyl-tab-bar/index.js) mounted on a plain object, with data,
 *      `setData`, events and the methods, no layout. `stubs: false` keeps the tap animation, the tap feedback and the double-tap record real.
 * [CN] TabBar 测试的模拟运行时：把真实的组件定义（src/cyl-tab-bar/index.js）挂在普通对象上，有 data、`setData`、事件与方法，没有布局。
 *      `stubs: false` 时点击动画、点击反馈与双击记录保持真实实现。
 */
const path = require('node:path')

const DIR = path.join(__dirname, '..', '..', 'src', 'cyl-tab-bar')
const range = (from, to) => Array.from({ length: Math.max(0, to - from) }, (_, i) => from + i)

function cylLoad() {
  global.wx = {
    getSystemInfoSync: () => ({ theme: 'light' }),
    getAppBaseInfo: () => ({ theme: 'light' }),
    getWindowInfo: () => ({ windowWidth: 390, windowHeight: 844, safeArea: { left: 0, right: 390, top: 47, bottom: 810 } }),
  }
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(DIR, 'index.js')
  delete require.cache[file]
  delete require.cache[path.join(DIR, 'cyl_configuration.js')]
  require(file)
  delete global.Component
  return definition
}

function cylMount(definition, configuration, properties, options) {
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  Object.assign(data, { configuration, loggedIn: true }, properties)
  const events = []
  const bar = {
    data, events, cylBadges: {}, cylCovers: {}, cylBadgeAttributes: {},
    setData(patch, callback) {
      Object.entries(patch).forEach(([key, value]) => {
        const slot = /^cylSlots\[(\d+)\]$/.exec(key)
        if (slot) this.data.cylSlots = this.data.cylSlots.map((old, i) => (i === Number(slot[1]) ? value : old))
        else this.data[key] = value
      })
      Object.entries(definition.observers).forEach(([names, observer]) => {
        const watched = names.split(',').map((name) => name.trim())
        if (watched.some((name) => name in patch)) observer.apply(this, watched.map((name) => this.data[name]))
      })
      if (callback) callback()
    },
    selectComponent: () => null,
    // [EN] The rectangles a selector query answers with: the "More" slot of a 390 x 844 window, and the bar's direction. A selector the bar's template
    //      does not know answers `null`, as in a real runtime. With `cylTestDefer` the answers wait for `flushQueries()`, as on a device.
    // [CN] 选择器查询返回的矩形：390 x 844 窗口中「More」槽位的矩形，以及 TabBar 的方向。模板中不存在的选择器返回 `null`，与真实运行时一致。
    //      设置 `cylTestDefer` 后，应答要等到 `flushQueries()`，与真机一样是异步的。
    cylTestDefer: Boolean(options && options.defer),
    cylQueryQueue: [],
    flushQueries() { this.cylQueryQueue.splice(0).forEach((run) => run()) },
    cylTestRects: { more: { left: 312, top: 776, right: 390, bottom: 824, width: 78, height: 48 }, plus: { left: 155, top: 756, right: 235, bottom: 816, width: 80, height: 60 }, direction: 'ltr' },
    createSelectorQuery() {
      const picks = []
      const answer = (selector) => {
        if (selector === '.cyl-tab-bar') return { direction: this.cylTestRects.direction }
        if (selector === '.cyl-plus-button') return this.cylTestRects.plus
        if (selector === '.cyl-tab') {
          // [EN] Every slot as `fields({dataset, rect, size})` answers: even slots of the bar's width. [CN] 每个槽位按 `fields({dataset, rect, size})` 的形式返回：按 TabBar 宽度均分。
          const slots = this.data.cylSlots
          const width = 390 / slots.length
          return slots.map((slot, i) => ({ dataset: { key: slot.key }, left: i * width, top: 776, width, height: 48 }))
        }
        if (selector === '.cyl-more-slot') return this.cylTestRects.more
        return null
      }
      const query = {
        select(selector) { picks.push(selector); return query },
        selectAll(selector) { picks.push(selector); return query },
        boundingClientRect() { return query },
        fields() { return query },
        exec: (callback) => {
          const run = () => callback(picks.map(answer))
          if (this.cylTestDefer) this.cylQueryQueue.push(run)
          else run()
        },
      }
      return query
    },
    triggerEvent(name, detail) { events.push({ name, detail }) },
    ...definition.methods,
  }
  bar.cylSyncLottie = () => {}
  bar.cylPlayLottie = () => {}
  if (!options || options.stubs !== false) {
    bar.cylPlayTapAnimation = () => {}
    bar.cylPlayTabButtonTapFeedback = () => {}
    bar.cylRecordTap = () => {}
  }
  bar.cylLongPressed = false
  definition.lifetimes.attached.call(bar)
  return bar
}

const tabs = (n, extra) => range(0, n).map((i) => ({
  CYLTabBarItemIdentifier: `t${i}`, CYLTabBarItemTitle: `Tab ${i}`, CYLTabBarItemImage: `t${i}.png`, CYLTabBarItemPageIdentifier: `p${i}`, ...(extra && extra(i)),
}))
const configuration = (n, plus, more) => ({
  CYLTabBarControllerTabBarItemsAttributes: tabs(n),
  ...(plus === null ? {} : { CYLTabBarControllerPlusButton: { CYLTabBarItemIdentifier: 'plus', CYLTabBarItemTitle: 'Post', CYLTabBarItemImage: 'p.png', CYLTabBarItemPageIdentifier: 'pp', ...plus } }),
  ...more,
})
const bar = (n, plus, properties, more, options) => cylMount(cylLoad(), configuration(n, plus, more), properties, options)
const shape = (b) => b.data.cylSlots.map((slot) => (slot.isMore ? 'more' : slot.isPlusButton ? '+' : slot.key))
const tap = (b, key) => b.cylOnTap({ type: 'tap', currentTarget: { dataset: { key } } })
const moreKey = (b) => b.data.cylSlots.find((slot) => slot.isMore).key
const moreSlot = (b) => b.data.cylSlots.find((slot) => slot.isMore)
// [EN] A choice and the card's report that it is gone (a bar without a real card). The wired tests wait for the card's own fade instead. [CN] 一次选择，以及卡片报告已消失（没有真实卡片的 TabBar）。接线测试则等待卡片自己的淡出。
const choose = (b, key) => { b.cylOnCardChoose({ detail: { key } }); b.cylOnCardClosed() }

module.exports = { DIR, range, cylLoad, cylMount, tabs, configuration, bar, shape, tap, moreKey, moreSlot, choose }
