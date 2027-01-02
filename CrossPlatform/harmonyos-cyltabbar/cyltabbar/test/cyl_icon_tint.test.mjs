/**
 * [EN] Static test (no HarmonyOS build): a tab image given as an http(s) URL is never tinted, also under "template", as on iOS
 *      (`CYLTabBarController+CYLTabBarItemIconViews.swift:378-379`) and in the Mini Program. It takes the tint methods out of
 *      `CYLTabBarController.ets`, strips their types and runs them. Run: `node --test cyltabbar/test/*.test.mjs` (Node 22.13+).
 * [CN] 静态测试（无需鸿蒙构建）：以 http(s) URL 给出的 Tab 图片从不着色，"template" 下也一样，与 iOS 和小程序一致。测试从
 *      `CYLTabBarController.ets` 中取出着色方法，去掉类型后运行。运行：`node --test cyltabbar/test/*.test.mjs`（Node 22.13+）。
 */
import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import path from 'node:path'
import { stripTypeScriptTypes } from 'node:module'
import { fileURLToPath } from 'node:url'

const __dirname = path.dirname(fileURLToPath(import.meta.url))

const source = fs.readFileSync(path.join(__dirname, '../src/main/ets/CYLTabBarController.ets'), 'utf8').replace(/\r\n/g, '\n')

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

function tint(item, { selected = false, dark = false, mode = undefined } = {}) {
  const bar = new Bar()
  Object.assign(bar, {
    tabBarItemsAttributes: [item], selectedIndex: selected ? 0 : 1, iconColor: '#111111', selectedIconColor: '#222222',
    iconRenderingMode: mode, cylIsDarkBar: () => dark, cylTabSelectedIconColor: () => '#444444', cylTabNormalIconColor: () => '#333333',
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

// [EN] Resolved images, as after an image resolver that replaces "system:" names. [CN] 解析器替换 "system:" 名称之后的图片。
const named = { image: { id: 1 }, selectedImage: { id: 2 }, cylImageIsSystem: false, cylSelectedImageIsSystem: false }

test('each state of a configured tab follows its own "system:" name in "automatic"', () => {
  const selectedSystem = { ...named, cylSelectedImageIsSystem: true }
  assert.equal(tint(selectedSystem), '')
  assert.equal(tint(selectedSystem, { selected: true }), '#222222')
  const normalSystem = { ...named, cylImageIsSystem: true }
  assert.equal(tint(normalSystem), '#111111')
  assert.equal(tint(normalSystem, { selected: true }), '')
  assert.equal(tint({ image: { id: 1 }, cylImageIsSystem: true }, { selected: true }), '#222222')
  assert.equal(tint({ image: 'a.png', selectedImage: 'system:house' }, { selected: true }), '#222222')
})

test('"original" never tints a "system:" image, from the tab or the controller', () => {
  const system = { ...named, cylImageIsSystem: true, cylSelectedImageIsSystem: true }
  for (const selected of [false, true]) {
    assert.equal(tint({ ...system, iconRenderingMode: 'original' }, { selected }), '')
    assert.equal(tint(system, { selected, mode: 'original' }), '')
  }
})

test('in dark mode each state is judged by the dark image it shows', () => {
  // [EN] A "system:" light image with a named dark one, and the reverse, per state. [CN] 浅色为 "system:"、深色为名称，以及相反，分状态。
  const systemLight = { ...named, cylImageIsSystem: true, cylSelectedImageIsSystem: true, darkImage: { id: 3 }, darkSelectedImage: 'b.png' }
  const systemDark = { ...named, darkImage: 'system:moon', darkSelectedImage: 'system:moon.fill' }
  for (const selected of [false, true]) {
    const color = selected ? '#222222' : '#111111'
    assert.equal(tint(systemLight, { selected }), color)
    assert.equal(tint(systemLight, { selected, dark: true }), '')
    assert.equal(tint(systemDark, { selected }), '')
    assert.equal(tint(systemDark, { selected, dark: true }), color)
  }
  // [EN] Without a dark image for a state, its light image and record stay. [CN] 某状态没有深色图片时，沿用浅色图片与记录。
  const darkNormalOnly = { ...named, cylSelectedImageIsSystem: true, darkImage: 'c.png' }
  assert.equal(tint(darkNormalOnly, { selected: true, dark: true }), '#222222')
})
