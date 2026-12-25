/**
 * [EN] The real bar wired to the real More sheet, as the bar's own template wires them: the `<cyl-more-sheet>` element is read from
 *      `src/cyl-tab-bar/index.wxml`, its property bindings are evaluated against the bar's data after every `setData`, and the sheet's events
 *      reach the handlers the template names (`bind:close`, `bind:choose`, `bind:reorder`, `bind:restore`), in the order the sheet sends them.
 *      The sheet has no layout here: a drag is driven through its own grip handlers. The component ran in the WeChat DevTools simulator, unverified on a device.
 * [CN] 真实的 TabBar 与真实的 More 面板按 TabBar 自己的模板接线：从 `src/cyl-tab-bar/index.wxml` 读取 `<cyl-more-sheet>` 元素，每次 `setData`
 *      之后按 TabBar 的数据计算其属性绑定，面板的事件按面板发出的顺序送到模板中所指名的处理函数（`bind:close`、`bind:choose`、`bind:reorder`、
 *      `bind:restore`）。这里没有布局：拖动通过面板自己的拖动柄处理函数驱动。该组件已在微信开发者工具模拟器中运行，尚未在真机上验证。
 */
const path = require('node:path')

const wxml = require('./wxml')
const { evaluate } = require('./cyl_template_expression')
const { DIR } = require('./cyl_bar_harness')

const SHEET_DIR = path.join(DIR, '..', 'cyl-more-sheet')

function sheetLoad() {
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(SHEET_DIR, 'index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  return definition
}

function sheetMount(definition) {
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  const events = []
  const sheet = {
    data, events,
    setData(patch) { Object.assign(this.data, patch) },
    triggerEvent(name, detail) { events.push({ name, detail }) },
    ...definition.methods,
  }
  return sheet
}

const camel = (name) => name.replace(/-([a-z])/g, (_, letter) => letter.toUpperCase())

function wireSheet(bar) {
  const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
  const element = wxml.find(tree, (node) => node.tag === 'cyl-more-sheet')
  const bindings = {}
  const properties = {}
  Object.entries(element.attrs).forEach(([name, value]) => {
    const bound = /^bind:?(.+)$/.exec(name)
    if (bound) bindings[bound[1]] = value
    else if (!['id', 'class', 'style'].includes(name)) properties[camel(name)] = value
  })
  const sheet = sheetMount(sheetLoad())
  const push = () => {
    const changed = {}
    Object.entries(properties).forEach(([name, value]) => {
      const next = evaluate(value, bar.data)
      if (JSON.stringify(sheet.data[name]) !== JSON.stringify(next)) changed[name] = next
    })
    if (Object.keys(changed).length) {
      Object.assign(sheet.data, changed)
      sheet.cylBuild()
    }
  }
  const emit = sheet.triggerEvent
  sheet.triggerEvent = (name, detail) => {
    emit.call(sheet, name, detail)
    const handler = bindings[name]
    if (handler) bar[handler].call(bar, { detail })
  }
  const barWrite = bar.setData
  bar.setData = function wired(patch, callback) {
    barWrite.call(this, patch, callback)
    push()
  }
  push()
  return { sheet, bindings, properties }
}

module.exports = { wireSheet }
