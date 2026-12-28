/**
 * [EN] Static test (no HarmonyOS build): a tab image given as an http(s) URL is never tinted, also under "template", as on iOS
 *      (`CYLTabBarController+CYLTabBarItemIconViews.swift:378-379`) and in the Mini Program. It takes the tint methods out of
 *      `CYLTabBarController.ets`, strips their types and runs them. Run: `node --test test/*.static.test.js` (Node 22.13+).
 * [CN] 静态测试（无需鸿蒙构建）：以 http(s) URL 给出的 Tab 图片从不着色，"template" 下也一样，与 iOS 和小程序一致。测试从
 *      `CYLTabBarController.ets` 中取出着色方法，去掉类型后运行。运行：`node --test test/*.static.test.js`（Node 22.13+）。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const { stripTypeScriptTypes } = require('node:module')

const source = fs.readFileSync(path.join(__dirname, '../cyltabbar/src/main/ets/CYLTabBarController.ets'), 'utf8').replace(/\r\n/g, '\n')

// [EN] The text from the line matching `start` to the first closing brace at `indent`. [CN] 从匹配 `start` 的行到缩进为 `indent` 的第一个右花括号。
function block(start, indent) {
  const match = source.match(new RegExp(`^${indent}${start}[\\s\\S]*?\\n${indent}}\\n`, 'm'))
  assert.ok(match, start)
  return match[0]
}

const code = block('export function cylIconRenderingMode\\(', '').replace('export ', '')
  + block('function cylBarStaticIconTintColor\\(', '')
  + `class Bar {\n${block('cylIcon\\(index', '  ')}${block('private cylStaticTintOf\\(', '  ')}}\n`
const Bar = new Function(`${stripTypeScriptTypes(code)}return Bar`)()

function tint(item, { selected = false, dark = false } = {}) {
  const bar = new Bar()
  Object.assign(bar, {
    tabBarItemsAttributes: [item], selectedIndex: selected ? 0 : 1, iconColor: '#111111', selectedIconColor: '#222222',
    iconRenderingMode: undefined, cylIsDarkBar: () => dark, cylTabSelectedIconColor: () => '#444444', cylTabNormalIconColor: () => '#333333',
  })
  return bar.cylStaticTintOf(0)
}

const template = { iconRenderingMode: 'template' }

// [EN] The exported function keeps its released meaning; only the bar follows the iOS rule. [CN] 导出函数保持已发布的含义；仅 TabBar 按 iOS 规则。
const exported = new Function(`${stripTypeScriptTypes(block('export function cylIconRenderingMode\\(', '').replace('export ', '')
  + block('export function cylStaticIconTintColor\\(', '').replace('export ', ''))}return cylStaticIconTintColor`)()

test('the exported cylStaticIconTintColor keeps its released meaning', () => {
  assert.equal(exported('original', '#111111', '#333333', true), '')
  assert.equal(exported('template', undefined, '#333333'), '#333333')
  assert.equal(exported('template', '#111111', '#333333'), '#111111')
  assert.equal(exported('automatic', '#111111', '#333333'), '#111111')
  assert.equal(exported(undefined, undefined, '#333333'), '')
  assert.equal(exported('automatic', undefined, '#333333', true), '#333333')
})

test('the bar tints a "system:" image only, in "automatic"', () => {
  assert.equal(tint({ image: 'a.png', iconColor: '#111111' }), '')
  assert.equal(tint({ image: 'system:house' }), '#111111')
})

test('an https image is not tinted under "template"', () => {
  for (const image of ['https://example.com/a.png', 'HTTPS://example.com/a.png', 'http://example.com/a.png']) {
    for (const selected of [false, true]) {
      assert.equal(tint({ ...template, image }, { selected }), '', `${image} selected=${selected}`)
    }
  }
  assert.equal(tint({ ...template, image: 'a.png', selectedImage: 'https://example.com/a.png' }, { selected: true }), '')
  assert.equal(tint({ ...template, image: 'a.png', darkImage: 'https://example.com/a.png' }, { dark: true }), '')
})

test('other images are still tinted under "template"', () => {
  assert.equal(tint({ ...template, image: 'a.png' }), '#111111')
  assert.equal(tint({ ...template, image: { id: 1 } }, { selected: true }), '#222222')
  assert.equal(tint({ ...template, image: 'a.png', selectedImage: 'https://example.com/a.png' }), '#111111')
})
