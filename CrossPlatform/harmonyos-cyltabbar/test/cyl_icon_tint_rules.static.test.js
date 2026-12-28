/**
 * [EN] Static tests (no HarmonyOS build): the animated item's static image is not tinted under 'alwaysOriginal', even with an explicit
 *      icon color, and `CYLTabBarConfiguration` makes a "system:" image a template in "automatic". Each takes the code out of its `.ets`
 *      file, strips the types and runs it. Run: `node --test test/*.static.test.js` (Node 22.13+).
 * [CN] 静态测试（无需鸿蒙构建）：动画条目的静态图片在 'alwaysOriginal' 下不着色，即使有显式图标颜色；`CYLTabBarConfiguration` 在
 *      "automatic" 下把 "system:" 图片设为模板。各测试从 `.ets` 文件取出代码，去掉类型后运行。运行：`node --test test/*.static.test.js`（Node 22.13+）。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const { stripTypeScriptTypes } = require('node:module')

const read = (file) => fs.readFileSync(path.join(__dirname, '..', file), 'utf8').replace(/\r\n/g, '\n')

// [EN] The text from the line matching `start` to the first closing line `end` at `indent`. [CN] 从匹配 `start` 的行到缩进为 `indent` 的第一个结束行 `end`。
function block(source, start, indent, end = '}') {
  const match = source.match(new RegExp(`^${indent}${start}[\\s\\S]*?\\n${indent}${end}\n`, 'm'))
  assert.ok(match, start)
  return match[0]
}

test('the animated item does not tint under "alwaysOriginal", own or stack mode', () => {
  const colors = read('cylanimateditem/src/main/ets/CYLAnimatedItemColors.ts')
  const view = read('cylanimateditem/src/main/ets/CYLAnimatedItemView.ets')
  const code = [...colors.matchAll(/^export const CYL_RENDERING_MODE_\w+: string = '\w+';\n/gm)].map((m) => m[0]).join('')
    + block(colors, 'export function cylAnimatedItemRenderingMode\\(', '')
    + block(colors, 'export function cylAnimatedItemEffectiveRenderingMode\\(', '')
    + `class Item {\n${block(view, 'cylStaticTintColor\\(', '  ')}}\n`
  const Item = new Function(`${stripTypeScriptTypes(code.replace(/^export /gm, ''))}return Item`)()
  const tint = (own, stack) => Object.assign(new Item(), {
    animationRenderingMode: own, stackAnimationRenderingMode: stack, tintsStaticImageAutomatically: true,
    cylExplicitIconColor: () => '#111111',
  }).cylStaticTintColor()
  assert.equal(tint('alwaysOriginal', ''), '')
  assert.equal(tint('automatic', 'alwaysOriginal'), '')
  assert.equal(tint('automatic', ''), '#111111')
  assert.equal(tint('alwaysTemplate', 'alwaysOriginal'), '#111111')
})

test('the configuration makes a "system:" image a template in "automatic" only', () => {
  const source = read('cyltabbar/src/main/ets/CYLTabBarConfiguration.ets')
  const loop = block(source, 'items\\.forEach\\(\\(item: CYLConfiguredTabBarItem\\)', '    ', '}\\);')
  const run = new Function('items', 'symbolIdentifiers', 'iconRenderingMode', 'iconColor', 'selectedIconColor', stripTypeScriptTypes(loop))
  const items = [{ identifier: 'a' }, { identifier: 'b', iconRenderingMode: 'original' }, { identifier: 'c' }]
  run(items, ['a', 'b'], undefined, undefined, undefined)
  assert.deepEqual(items.map((item) => item.iconRenderingMode), ['template', 'original', undefined])
  assert.match(source, /image\.startsWith\('system:'\)\) \{\n\s*symbolIdentifiers\.push\(identifier\);/)
})
