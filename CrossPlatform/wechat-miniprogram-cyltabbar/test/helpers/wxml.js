/**
 * [EN] A small reader of the package's WXML for the template tests (the repo has no WXML renderer): the element tree, and the names a
 *      template reads, so a test can check the wiring against the component's real data: every `{{name}}` resolves to a data key, a
 *      property or a loop variable, and every `item.field` of a loop is a field the component really puts in that list.
 * [CN] 测试模板用的小型 WXML 读取器（仓库没有 WXML 渲染器）：元素树，以及模板读取的名字，因此测试可以对照组件的真实数据检查接线：
 *      每个 `{{name}}` 都解析到数据键、属性或循环变量，循环中的每个 `item.field` 都是组件真正放进该列表的字段。
 */
const fs = require('node:fs')
const path = require('node:path')

/** [EN] The attribute that starts at `j`, put into `attrs`; returns where it ends. [CN] 从 `j` 开始的属性，放入 `attrs`；返回其结束位置。 */
function readAttribute(source, j, attrs) {
  let k = j
  while (/[^\s=/>]/.test(source[k])) k += 1
  const name = source.slice(j, k)
  if (source[k] !== '=') {
    attrs[name] = true
    return k
  }
  const quote = source[k + 1]
  const end = source.indexOf(quote, k + 2)
  attrs[name] = source.slice(k + 2, end)
  return end + 1
}

/** [EN] The element whose `<` is at `i`: the node, where its opening tag ends and whether it closes itself. [CN] `<` 位于 `i` 的元素：节点、开始标签的结束位置，以及是否自闭合。 */
function readElement(source, i) {
  let j = i + 1
  while (/[\w:-]/.test(source[j])) j += 1
  const node = { tag: source.slice(i + 1, j), attrs: {}, children: [] }
  for (;;) {
    while (/\s/.test(source[j])) j += 1
    if (source[j] === '/' && source[j + 1] === '>') return { node, end: j + 2, selfClosing: true }
    if (source[j] === '>') return { node, end: j + 1, selfClosing: false }
    j = readAttribute(source, j, node.attrs)
  }
}

/** [EN] The text that starts at `i`, added to `parent` unless blank; returns where it ends. [CN] 从 `i` 开始的文本，非空白时加入 `parent`；返回其结束位置。 */
function readText(source, i, parent) {
  const next = source.indexOf('<', i)
  const end = next < 0 ? source.length : next
  const value = source.slice(i, end).trim()
  if (value) parent.children.push({ tag: '#text', text: value, attrs: {}, children: [] })
  return end
}

function parse(text) {
  const source = text.replace(/<!--[\s\S]*?-->/g, '')
  const root = { tag: '#root', attrs: {}, children: [] }
  const stack = [root]
  let i = 0
  while (i < source.length) {
    if (source[i] !== '<') {
      i = readText(source, i, stack.at(-1))
    } else if (source[i + 1] === '/') {
      stack.pop()
      i = source.indexOf('>', i) + 1
    } else {
      const { node, end, selfClosing } = readElement(source, i)
      stack.at(-1).children.push(node)
      if (!selfClosing) stack.push(node)
      i = end
    }
  }
  return root
}

/**
 * [EN] A template's text with its `<include>` expanded in place, as WeChat does. A file included twice (the bar's slots, one copy for each scroll
 *      mode) is expanded once, so a test sees every element of it once.
 * [CN] 按微信的方式把模板中的 `<include>` 原地展开后的文本。被引入两次的文件（TabBar 的槽位，两种滚动模式各一份）只展开一次，使测试中每个元素只出现一次。
 */
function readSource(file) {
  const seen = new Set()
  return fs.readFileSync(file, 'utf8').replace(/<include src="([^"]+)" \/>/g, (all, name) => {
    if (seen.has(name)) return ''
    seen.add(name)
    return readSource(path.join(path.dirname(file), name))
  })
}

const readTemplate = (file) => parse(readSource(file))

const TOP_SCOPE = Object.freeze({ vars: Object.freeze([]), list: null })

function walk(node, visit, scope = TOP_SCOPE) {
  const own = { vars: scope.vars.slice(), list: scope.list }
  if (node.attrs?.['wx:for']) {
    const loop = { item: node.attrs['wx:for-item'] || 'item', index: node.attrs['wx:for-index'] || 'index' }
    own.vars.push(loop.item, loop.index)
    own.list = { source: /\{\{\s*([\w$.]+)\s*\}\}/.exec(node.attrs['wx:for'])?.[1], item: loop.item, outer: scope.list }
  }
  visit(node, own)
  node.children.forEach((child) => walk(child, visit, own))
}

const KEYWORDS = new Set(['true', 'false', 'null', 'undefined'])

/** [EN] Every `{{expression}}` of the element's attributes and text. [CN] 元素属性与文本中的每个 `{{expression}}`。 */
function expressions(node) {
  const values = Object.values(node.attrs || {}).filter((value) => typeof value === 'string')
  if (node.text) values.push(node.text)
  const out = []
  values.forEach((value) => {
    // [EN] A plain search, linear also for many `{{` that never close. [CN] 直接查找，即使有许多从不闭合的 `{{` 也是线性时间。
    let start = value.indexOf('{{')
    while (start >= 0) {
      const end = value.indexOf('}}', start + 2)
      if (end < 0) break
      out.push(value.slice(start + 2, end))
      start = value.indexOf('{{', end + 2)
    }
  })
  return out
}

/** [EN] The paths an expression reads (`item.title`, `cylMoreOpen`), string literals removed. [CN] 表达式读取的路径，已去掉字符串字面量。 */
function paths(expression) {
  const bare = expression.replace(/'[^']*'|"[^"]*"/g, ' ')
  return [...bare.matchAll(/(?<![\w$.])([A-Za-z_$][\w$]*(?:\.[A-Za-z_$][\w$]*)*)/g)].map((m) => m[1]).filter((p) => !KEYWORDS.has(p))
}

/**
 * [EN] The unresolved reads of a template: `{ path, tag }` for every path whose root is neither a data key nor a loop variable, and for every
 *      `item.field` of a loop over a list in `fields` whose field is not listed there.
 * [CN] 模板中无法解析的读取：根既不是数据键也不是循环变量的路径，以及对 `fields` 中所列列表的循环里不在其中的 `item.field`。
 */
function unresolved(tree, dataKeys, fields) {
  const missing = []
  walk(tree, (node, scope) => {
    expressions(node).forEach((expression) => {
      paths(expression).forEach((path) => {
        const [root, field] = path.split('.')
        if (scope.vars.includes(root)) {
          const list = scope.list
          if (list && root === list.item && field && fields[list.source] && !fields[list.source].has(field)) missing.push({ path, tag: node.tag })
        } else if (!dataKeys.has(root)) {
          missing.push({ path, tag: node.tag })
        }
      })
    })
  })
  return missing
}

/** [EN] The first element satisfying `test`, depth first. [CN] 第一个满足 `test` 的元素（深度优先）。 */
function find(tree, test) {
  let found = null
  walk(tree, (node, scope) => { if (!found && test(node, scope)) found = node })
  return found
}

module.exports = { parse, readSource, readTemplate, walk, expressions, paths, unresolved, find }
