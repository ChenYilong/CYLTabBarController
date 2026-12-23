/**
 * [EN] The real bar wired to the real card, as the bar's own template wires them: the `<cyl-tab-card>` element is read from
 *      `src/cyl-tab-bar/index.wxml`, its property bindings are evaluated against the bar's data after every `setData`, and the card's events
 *      reach the handlers the template names (`bind:choose`, `bind:close`, `bind:closed`). Every event the bar emits records whether the card was
 *      still mounted at that moment. Timers come from the test (node:test mock timers).
 * [CN] 真实的 TabBar 与真实的卡片按 TabBar 自己的模板接线：从 `src/cyl-tab-bar/index.wxml` 读取 `<cyl-tab-card>` 元素，每次 `setData` 之后按
 *      TabBar 的数据计算其属性绑定，卡片的事件送到模板中所指名的处理函数（`bind:choose`、`bind:close`、`bind:closed`）。TabBar 发出的每个事件都记录
 *      此时卡片是否仍然挂载。计时器由测试提供（node:test 的模拟计时器）。
 */
const path = require('node:path')

const wxml = require('./wxml')
const { DIR } = require('./cyl_bar_harness')
const { cardLoad, cardMount } = require('./cyl_card_harness')

/** [EN] The value of a template attribute against the data: `{{expression}}` is evaluated, anything else is the text. [CN] 模板属性相对于数据的取值：`{{expression}}` 会被计算，其他为原文。 */
function evaluate(value, data) {
  const match = /^\{\{([\s\S]*)\}\}$/.exec(String(value).trim())
  return match ? new Function('data', `with (data) { return (${match[1]}) }`)(data) : value
}

const camel = (name) => name.replace(/-([a-z])/g, (_, letter) => letter.toUpperCase())

function wireCard(bar) {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const element = wxml.find(tree, (node) => node.tag === 'cyl-tab-card')
  const bindings = {}
  const properties = {}
  Object.entries(element.attrs).forEach(([name, value]) => {
    const bound = /^bind:?(.+)$/.exec(name)
    if (bound) bindings[bound[1]] = value
    else if (!['id', 'class', 'style'].includes(name)) properties[camel(name)] = value
  })
  const card = cardMount(cardLoad(), {})
  const push = () => {
    const changed = {}
    Object.entries(properties).forEach(([name, value]) => {
      const next = evaluate(value, bar.data)
      if (card.data[name] !== next) changed[name] = next
    })
    if (Object.keys(changed).length) card.setData(changed)
  }
  const cardEmit = card.triggerEvent
  card.triggerEvent = (name, detail) => {
    cardEmit.call(card, name, detail)
    const handler = bindings[name]
    if (handler) bar[handler].call(bar, { detail })
  }
  const barWrite = bar.setData
  bar.setData = function wired(patch, callback) {
    barWrite.call(this, patch, callback)
    push()
  }
  bar.triggerEvent = (name, detail) => {
    bar.events.push({ name, detail, mounted: card.data.mounted, closing: card.data.closing })
  }
  push()
  return { card, bindings, properties }
}

module.exports = { wireCard, evaluate }
