/**
 * [EN] Mounts the tab bar component in node, shared by the icon tint and tab flicker tests. Not a test file itself.
 * [CN] 在 node 中挂载 TabBar 组件，供图标着色与 Tab 闪动测试共用。本身不是测试文件。
 */
const path = require('node:path')

function cylRuntime() {
  global.wx = { getSystemInfoSync: () => ({ theme: 'light' }), getAppBaseInfo: () => ({ theme: 'light' }) }
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, '../src/cyl-tab-bar/index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const observed = Object.keys(definition.observers)[0].split(',').map((key) => key.trim())
  /** [EN] Mounts a bar; `frames` holds the selected positions of every render. [CN] 挂载 TabBar；`frames` 记录每次渲染的选中位置。 */
  function mount(properties) {
    const data = { ...definition.data }
    Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
    Object.assign(data, { loggedIn: true, itemStyle: 'liquidGlass' }, properties)
    const bar = {
      data, frames: [], cylBadges: {}, cylCovers: {}, cylBadgeAttributes: {}, selectComponent: () => null, triggerEvent() {},
      setData(patch, callback) {
        const before = this.data.cylSlots
        Object.assign(this.data, patch)
        if (observed.some((key) => key in patch)) this.cylRender()
        if (this.data.cylSlots !== before) this.frames.push(this.data.cylSlots.map((slot) => Boolean(slot.selected)).indexOf(true))
        if (callback) callback()
      },
      ...definition.methods,
    }
    bar.cylSyncLottie = () => {}
    bar.cylPlayTapAnimation = () => {}
    bar.cylPlayTabButtonTapFeedback = () => {}
    bar.cylRecordTap = () => {}
    bar.cylLongPressed = false
    definition.lifetimes.attached.call(bar)
    return bar
  }
  return { definition, mount }
}

module.exports = { cylRuntime }
