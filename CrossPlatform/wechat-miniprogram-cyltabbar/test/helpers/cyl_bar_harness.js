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
  // [EN] The `wx` storage of the runtime: an empty one for each load, with a log of every call (`wx.cylTestStorage`). [CN] 运行时的 `wx` 存储：每次加载一份空的，并记录每次调用（`wx.cylTestStorage`）。
  const stored = new Map()
  const calls = []
  global.wx.getStorageSync = (key) => { calls.push(['get', key]); return stored.has(key) ? stored.get(key) : '' }
  global.wx.setStorageSync = (key, value) => { calls.push(['set', key, value]); stored.set(key, value) }
  global.wx.removeStorageSync = (key) => { calls.push(['remove', key]); stored.delete(key) }
  global.wx.cylTestStorage = { stored, calls }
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
    cylTestDefer: Boolean(options?.defer),
    cylQueryQueue: [],
    flushQueries() { this.cylQueryQueue.splice(0).forEach((run) => run()) },
    cylTestRects: { more: { left: 312, top: 776, right: 390, bottom: 824, width: 78, height: 48 }, plus: { left: 155, top: 756, right: 235, bottom: 816, width: 80, height: 60 }, direction: 'ltr' },
    createSelectorQuery() {
      const picks = []
      // [EN] Like a device, an answer holds only what the app asked for: `boundingClientRect()` gives the rectangle (position and size); `fields()` gives
      //      `dataset`, `rect` (left, top, right, bottom), `size` (width, height) and `computedStyle` (the listed properties) only when switched on; a selector that was
      //      not asked for anything answers `null`. A typo in an argument therefore changes what the bar sees.
      // [CN] 与真机一样，应答只包含应用所请求的内容：`boundingClientRect()` 给出矩形（位置与尺寸）；`fields()` 仅在开启时给出 `dataset`、`rect`（left、top、right、bottom）、
      //      `size`（width、height）与 `computedStyle`（所列属性）；未请求任何内容的选择器返回 `null`。参数中的笔误因此会改变 TabBar 所见。
      const shape = (rect, ask) => {
        if (!ask || !rect) return null
        const out = {}
        const position = ask === true || ask.rect
        const size = ask === true || ask.size
        if (position) Object.assign(out, { left: rect.left, top: rect.top, right: rect.right === undefined ? rect.left + rect.width : rect.right, bottom: rect.bottom === undefined ? rect.top + rect.height : rect.bottom })
        if (size) Object.assign(out, { width: rect.width, height: rect.height })
        if (ask !== true && ask.dataset) out.dataset = rect.dataset
        return out
      }
      const answer = ({ selector, ask }) => {
        if (selector === '.cyl-tab-bar') {
          if (ask && ask !== true && Array.isArray(ask.computedStyle) && ask.computedStyle.includes('direction')) return { direction: this.cylTestRects.direction }
          return ask ? {} : null
        }
        if (selector === '.cyl-plus-button') return shape(this.cylTestRects.plus, ask)
        if (selector === '.cyl-tab') {
          // [EN] Every slot as `fields({dataset, rect, size})` answers: even slots of the bar's width. [CN] 每个槽位按 `fields({dataset, rect, size})` 的形式返回：按 TabBar 宽度均分。
          const slots = this.data.cylSlots
          const width = 390 / slots.length
          return ask ? slots.map((slot, i) => shape({ dataset: { key: slot.key }, left: i * width, top: 776, width, height: 48 }, ask)) : null
        }
        if (selector === '.cyl-more-slot') return shape(this.cylTestRects.more, ask)
        return null
      }
      const last = () => picks.at(-1)
      const query = {
        select(selector) { picks.push({ selector, ask: null }); return query },
        selectAll(selector) { picks.push({ selector, ask: null }); return query },
        boundingClientRect() { last().ask = true; return query },
        fields(options) { last().ask = options || {}; return query },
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
  if (options?.stubs !== false) {
    bar.cylPlayTapAnimation = () => {}
    bar.cylPlayTabButtonTapFeedback = () => {}
    bar.cylRecordTap = () => {}
  }
  bar.cylLongPressed = false
  definition.lifetimes.attached.call(bar)
  // [EN] The bar measures its slots when it mounts (the lens travel of the first tap). A device answers that before any tap can come, so the answer is
  //      delivered here; the deferred answers that a test waits for are only those of its own requests. [CN] TabBar 挂载时测量槽位（第一次点击的透镜移动）。
  //      真机在任何点击之前就已应答，因此这里送达该应答；测试等待的延迟应答只属于它自己的请求。
  if (bar.cylTestDefer) bar.flushQueries()
  return bar
}

const tabs = (n, extra) => range(0, n).map((i) => ({
  CYLTabBarItemIdentifier: `t${i}`, CYLTabBarItemTitle: `Tab ${i}`, CYLTabBarItemImage: `t${i}.png`, CYLTabBarItemPageIdentifier: `p${i}`, ...extra?.(i),
}))
const configuration = (n, plus, more) => ({
  CYLTabBarControllerTabBarItemsAttributes: tabs(n),
  ...(plus === null ? {} : { CYLTabBarControllerPlusButton: { CYLTabBarItemIdentifier: 'plus', CYLTabBarItemTitle: 'Post', CYLTabBarItemImage: 'p.png', CYLTabBarItemPageIdentifier: 'pp', ...plus } }),
  ...more,
})
const bar = (n, plus, properties, more, options) => cylMount(cylLoad(), configuration(n, plus, more), properties, options)
const slotName = (slot) => {
  if (slot.isMore) return 'more'
  return slot.isPlusButton ? '+' : slot.key
}
const shape = (b) => b.data.cylSlots.map(slotName)
const tap = (b, key) => b.cylOnTap({ type: 'tap', currentTarget: { dataset: { key } } })
// [EN] The card of the folded tabs opens by a long press on More (what the long press timer calls); a tap on More opens the sheet. This opens the card the way the
//      timer does, and with a card open or a choice settling it is the plain tap (which closes the card, or is quiet). [CN] 折叠 Tab 的卡片由长按 More 打开（长按计时器调用的就是它）；点击 More 打开面板。
//      这里按计时器的方式打开卡片；卡片已打开或选择尚未完成时就是普通点击（关闭卡片，或不响应）。
const cardTap = (b) => {
  if (b.data.cylMoreOpen || b.data.cylPressOpen || b.cylCardChoice) tap(b, moreKey(b))
  else b.cylToggleMore()
}
const moreKey = (b) => b.data.cylSlots.find((slot) => slot.isMore).key
const moreSlot = (b) => b.data.cylSlots.find((slot) => slot.isMore)
// [EN] A choice and the card's report that it is gone (a bar without a real card). The wired tests wait for the card's own fade instead. [CN] 一次选择，以及卡片报告已消失（没有真实卡片的 TabBar）。接线测试则等待卡片自己的淡出。
const choose = (b, key) => { b.cylOnCardChoose({ detail: { key } }); b.cylOnCardClosed() }

module.exports = { DIR, range, cylLoad, cylMount, tabs, configuration, bar, shape, tap, cardTap, moreKey, moreSlot, choose }
