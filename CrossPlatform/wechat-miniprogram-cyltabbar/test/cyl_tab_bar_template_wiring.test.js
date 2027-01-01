/**
 * [EN] The bar's template wiring that the node harness cannot see, because it calls the handlers directly: every touch event of a slot is bound to
 *      its handler (without bindtouchstart no long press and no card could ever start; without bindtouchend a finger lifted early still fires
 *      one), every handler the template names exists, every class the component's selector queries ask for is drawn by the template (the harness
 *      answers a selector from a table, a real runtime from the page), the bar's own stacking sits between the veil and the card, and the More
 *      dot and the dot badge of a tab are drawn from their data. Run: `npm test`.
 * [CN] node 测试工具看不到的 TabBar 模板接线（它直接调用处理函数）：槽位的每个触摸事件都绑定到其处理函数（没有 bindtouchstart，长按与卡片永远无法开始；没有 bindtouchend，
 *      提前抬起的手指仍会触发长按）、模板中指名的每个处理函数都存在、组件的选择器查询所要求的每个 class 都由模板绘制（测试工具按表应答选择器，真实运行时按页面应答）、
 *      TabBar 自己的层级位于遮罩与卡片之间，以及 More 的圆点与 Tab 的圆点角标按其数据绘制。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { DIR, cylLoad } = require('./helpers/cyl_bar_harness')
const wxml = require('./helpers/wxml')
const { declarations } = require('./helpers/wxss')

const tree = wxml.readTemplate(path.join(DIR, 'index.wxml'))
const source = fs.readFileSync(path.join(DIR, 'index.js'), 'utf8')
const slot = wxml.find(tree, (node) => node.attrs['wx:for'] === '{{cylSlots}}')

test('every touch event of a slot is bound to its handler, and every handler the template names exists', () => {
  const bound = { bindtap: 'cylOnTap', bindtouchstart: 'cylOnTouchStart', bindtouchend: 'cylOnTouchEnd', bindtouchcancel: 'cylOnTouchCancel', bindtouchmove: 'cylOnTouchMove' }
  Object.entries(bound).forEach(([event, handler]) => assert.equal(slot.attrs[event], handler, event))
  const methods = cylLoad().methods
  const handlers = new Set()
  wxml.walk(tree, (node) => Object.entries(node.attrs).forEach(([name, value]) => {
    if (/^(bind|catch)/.test(name) && typeof value === 'string') handlers.add(value)
  }))
  assert.ok(handlers.size >= 6)
  handlers.forEach((handler) => assert.equal(typeof methods[handler], 'function', handler))
})

test('every class a selector query of the component asks for is drawn by the template', () => {
  const asked = [...source.matchAll(/(?:select|selectAll)\('\.([\w-]+)'\)/g)].map((match) => match[1])
  assert.deepEqual([...new Set(asked)].sort(), ['cyl-more-slot', 'cyl-plus-button', 'cyl-tab', 'cyl-tab-bar'])
  const classes = new Set()
  // [EN] The words of a class attribute, those inside an expression's string literals included. [CN] class 属性中的词，包括表达式字符串字面量中的词。
  const words = (value) => String(value || '').replace(/\{\{([\s\S]*?)\}\}/g, (_, expression) => ` ${[...expression.matchAll(/'([^']*)'/g)].map((m) => m[1]).join(' ')} `).split(/\s+/)
  wxml.walk(tree, (node) => words(node.attrs.class).forEach((token) => token && classes.add(token)))
  asked.forEach((name) => assert.ok(classes.has(name), `.${name}`))
  assert.ok(classes.has('cyl-plus-slot'))
  const css = path.join(DIR, 'index.wxss')
  ;['.cyl-tab-bar', '.cyl-tab', '.cyl-plus-button'].forEach((selector) => assert.ok(Object.keys(declarations(css, selector)).length > 0, `${selector} is styled`))
})

test('the bar is above the veil and below the card: veil 99 < bar 100 < card 101, read from the stylesheets', () => {
  const z = (file, selector) => Number(declarations(path.join(DIR, '..', file, 'index.wxss'), selector)['z-index'])
  const [veil, bar, surface] = [z('cyl-tab-card', '.cyl-card-veil'), z('cyl-tab-bar', '.cyl-tab-bar'), z('cyl-tab-card', '.cyl-card-surface')]
  assert.deepEqual([veil, bar, surface], [99, 100, 101])
})

test('More draws its unread dot from showsDot, and a tab takes the dot badge from it', () => {
  const dot = wxml.find(tree, (node) => /cyl-more-badge-dot/.test(node.attrs.class || ''))
  assert.equal(dot.attrs['wx:if'], '{{item.showsDot}}')
  const item = wxml.find(tree, (node) => node.tag === 'cyl-tab-bar-item')
  assert.equal(item.attrs['badge-value'], "{{item.showsDot ? '•' : item.badge}}")
  const plusButton = wxml.find(tree, (node) => /(^|\s)cyl-plus-button(\s|$)/.test(node.attrs.class || ''))
  assert.ok(plusButton, 'the plus button view carries the class the query asks for')
})

test('the card of the bar is the cyl-tab-card of its own json, bound to the bar\'s data', () => {
  const json = JSON.parse(fs.readFileSync(path.join(DIR, 'index.json'), 'utf8'))
  assert.match(json.usingComponents['cyl-tab-card'], /cyl-tab-card/)
  const card = wxml.find(tree, (node) => node.tag === 'cyl-tab-card')
  assert.deepEqual(Object.keys(card.attrs).filter((name) => /^bind/.test(name)).sort(), ['bind:choose', 'bind:close', 'bind:closed'])
  assert.equal(card.attrs['bind:choose'], 'cylOnCardChoose')
  assert.equal(card.attrs['bind:close'], 'cylCloseMore')
  assert.equal(card.attrs['bind:closed'], 'cylOnCardClosed')
})
