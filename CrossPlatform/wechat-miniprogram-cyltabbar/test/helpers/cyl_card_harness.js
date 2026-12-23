/**
 * [EN] The fake runtime of the tab card tests: the real `cyl-tab-card` definition on a plain object (properties as data, observers,
 *      `setData`, events). Timers come from the test (node:test mock timers).
 * [CN] 标签卡片测试的模拟运行时：把真实的 `cyl-tab-card` 定义挂在普通对象上（属性即数据、observers、`setData`、事件）。计时器由测试提供（node:test 的模拟计时器）。
 */
const path = require('node:path')

const DIR = path.join(__dirname, '..', '..', 'src', 'cyl-tab-card')

function cardLoad() {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(DIR, 'index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

function cardMount(definition, properties) {
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  Object.assign(data, properties)
  const events = []
  const card = {
    data, events,
    setData(patch, callback) {
      const before = { ...this.data }
      Object.assign(this.data, patch)
      Object.entries(definition.observers || {}).forEach(([names, observer]) => {
        const watched = names.split(',').map((name) => name.trim())
        if (watched.some((name) => name in patch && before[name] !== patch[name])) observer.apply(this, watched.map((name) => this.data[name]))
      })
      if (callback) callback()
    },
    triggerEvent(name, detail) { events.push({ name, detail }) },
    ...definition.methods,
  }
  if (definition.lifetimes && definition.lifetimes.attached) definition.lifetimes.attached.call(card)
  return card
}

module.exports = { DIR, cardLoad, cardMount }
