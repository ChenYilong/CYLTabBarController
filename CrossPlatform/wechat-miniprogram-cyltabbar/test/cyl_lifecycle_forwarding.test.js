/**
 * [EN] cyl-tab-bar and cyl-animated-item forward the system theme, a page resize and a memory warning to their lifecycle
 *      controller (CYLDeallocBlockExecutor): `traitCollectionDidChange`, `viewWillTransition` with a size and
 *      `didReceiveMemoryWarning`; the listeners are removed once the component is detached. Run: `npm test`.
 * [CN] cyl-tab-bar 与 cyl-animated-item 把系统主题、页面尺寸变化与内存警告转发给各自的生命周期控制器（CYLDeallocBlockExecutor）：
 *      `traitCollectionDidChange`、带尺寸的 `viewWillTransition` 与 `didReceiveMemoryWarning`；组件 detached 后移除监听。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const path = require('node:path')

function cylDefinition(component) {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(__dirname, `../src/${component}/index.js`)
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

/** A fake `wx` that keeps every listener, as the system does: a component must add and remove only its own. */
function cylFakeWx(theme) {
  const listeners = { theme: [], memory: [] }
  const remove = (list, fn) => { const index = list.indexOf(fn); if (index >= 0) list.splice(index, 1) }
  return {
    listeners,
    getSystemInfoSync: () => ({ theme }),
    getAppBaseInfo: () => ({ theme }),
    onThemeChange: (fn) => listeners.theme.push(fn),
    offThemeChange: (fn) => remove(listeners.theme, fn),
    onMemoryWarning: (fn) => listeners.memory.push(fn),
    offMemoryWarning: (fn) => remove(listeners.memory, fn),
  }
}

function cylMountTabBar() {
  const definition = cylDefinition('cyl-tab-bar')
  const bar = { cylModel: { context: 'forwarding', items: [{ identifier: 'home' }], loginRequiredIdentifiers: [] }, data: { cylSlots: [{ key: 'home' }] } }
  Object.assign(bar, definition.methods)
  bar.setData = (patch, callback) => { Object.assign(bar.data, patch); if (callback) callback() }
  bar.cylRender = () => {}
  bar.triggerEvent = () => {}
  definition.lifetimes.attached.call(bar)
  return { definition, component: bar }
}

function cylMountAnimatedItem() {
  const definition = cylDefinition('cyl-animated-item')
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  const item = {
    data,
    setData(patch, callback) { Object.assign(this.data, patch); if (callback) callback() },
    selectComponent: () => null,
    triggerEvent: () => {},
  }
  Object.assign(item, definition.methods)
  definition.lifetimes.attached.call(item)
  return { definition, component: item }
}

function cylRecord(component) {
  const events = []
  for (const name of ['traitCollectionDidChange', 'viewWillTransition', 'didReceiveMemoryWarning']) {
    component.cylLifecycle.registry.addLifecycleCallback(name, (owner, identifier, info) => events.push([name, info]))
  }
  return events
}

for (const [name, mount] of [['cyl-tab-bar', cylMountTabBar], ['cyl-animated-item', cylMountAnimatedItem]]) {
  test(`${name}: a theme change reaches traitCollectionDidChange once, with the scheme it replaced`, () => {
    global.wx = cylFakeWx('light')
    try {
      const { definition, component } = mount()
      const events = cylRecord(component)
      const change = (theme) => global.wx.listeners.theme.slice().forEach((fn) => fn({ theme }))
      change('light')
      assert.equal(events.length, 0, 'the theme did not change')
      change('dark')
      change('dark')
      assert.deepEqual(events.map(([event, info]) => [event, info.previousColorScheme]), [['traitCollectionDidChange', 'light']])
      definition.lifetimes.detached.call(component)
      assert.equal(global.wx.listeners.theme.length, 0)
    } finally {
      delete global.wx
    }
  })

  test(`${name}: a page resize reaches viewWillTransition with the new size`, () => {
    global.wx = cylFakeWx('light')
    try {
      const { definition, component } = mount()
      const events = cylRecord(component)
      assert.equal(typeof definition.pageLifetimes?.resize, 'function')
      // [EN] The shape the framework passes. [CN] 框架传入的结构。
      definition.pageLifetimes.resize.call(component, { size: { windowWidth: 800, windowHeight: 390 } })
      assert.deepEqual(events.map(([event, info]) => [event, info.size]), [['viewWillTransition', { width: 800, height: 390 }]])
      definition.lifetimes.detached.call(component)
    } finally {
      delete global.wx
    }
  })

  test(`${name}: a memory warning reaches didReceiveMemoryWarning until detached`, () => {
    global.wx = cylFakeWx('light')
    try {
      const { definition, component } = mount()
      const events = cylRecord(component)
      const warn = () => global.wx.listeners.memory.slice().forEach((fn) => fn({ level: 10 }))
      assert.equal(global.wx.listeners.memory.length, 1)
      warn()
      assert.deepEqual(events.map(([event]) => event), ['didReceiveMemoryWarning'])
      definition.lifetimes.detached.call(component)
      assert.equal(global.wx.listeners.memory.length, 0, 'the memory warning listener is removed')
    } finally {
      delete global.wx
    }
  })

  test(`${name}: mounts without the theme and memory warning APIs`, () => {
    global.wx = { getSystemInfoSync: () => ({ theme: 'light' }) }
    try {
      const { definition, component } = mount()
      assert.equal(component.cylMemoryWarningListener, undefined, 'no listener without the API')
      assert.doesNotThrow(() => definition.lifetimes.detached.call(component))
    } finally {
      delete global.wx
    }
  })
}
