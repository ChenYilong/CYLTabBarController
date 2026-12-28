/**
 * [EN] Static tests (no HarmonyOS build): the animated item's static image is not tinted under 'alwaysOriginal', even with an explicit
 *      icon color, and `CYLTabBarConfiguration` records, per state, a "system:" image name (a template in "automatic") without writing a mode. Each takes the code out of its `.ets`
 *      file, strips the types and runs it. Run: `node --test cyltabbar/test/*.test.mjs` (Node 22.13+).
 * [CN] 静态测试（无需鸿蒙构建）：动画条目的静态图片在 'alwaysOriginal' 下不着色，即使有显式图标颜色；`CYLTabBarConfiguration` 按状态记录
 *      "system:" 图片名（"automatic" 下为模板），不写入渲染方式。各测试从 `.ets` 文件取出代码，去掉类型后运行。运行：`node --test cyltabbar/test/*.test.mjs`（Node 22.13+）。
 */
import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import path from 'node:path'
import { stripTypeScriptTypes } from 'node:module'
import { fileURLToPath } from 'node:url'

const __dirname = path.dirname(fileURLToPath(import.meta.url))

const read = (file) => fs.readFileSync(path.join(__dirname, '../..', file), 'utf8').replace(/\r\n/g, '\n')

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
    // [EN] A static image is shown here; the placeholder case is in cylanimateditem/test. [CN] 这里显示的是静态图片；占位图场景见 cylanimateditem/test。
    cylShowsBuiltInPlaceholder: () => false,
  }).cylStaticTintColor()
  assert.equal(tint('alwaysOriginal', ''), '')
  assert.equal(tint('automatic', 'alwaysOriginal'), '')
  assert.equal(tint('automatic', ''), '#111111')
  assert.equal(tint('alwaysTemplate', 'alwaysOriginal'), '#111111')
})

test('the configuration records "system:" names per state and writes no rendering mode', () => {
  const source = read('cyltabbar/src/main/ets/CYLTabBarConfiguration.ets')
  const loop = block(source, 'items\\.forEach\\(\\(item: CYLConfiguredTabBarItem\\)', '    ', '}\\);')
  const run = new Function('items', 'iconRenderingMode', 'iconColor', 'selectedIconColor', stripTypeScriptTypes(loop))
  const items = [{ identifier: 'a' }, { identifier: 'b', iconRenderingMode: 'original' }, { identifier: 'c' }]
  run(items, undefined, undefined, undefined)
  // [EN] No mode is written for "system:" images: the bar decides per state. [CN] 不为 "system:" 图片写入模式：由 TabBar 按状态判断。
  assert.deepEqual(items.map((item) => item.iconRenderingMode), [undefined, 'original', undefined])
  assert.match(source, /cylImageIsSystem: typeof image === 'string' && image\.startsWith\('system:'\),/)
  assert.match(source, /cylSelectedImageIsSystem: typeof selectedImage === 'string' && selectedImage\.startsWith\('system:'\),/)
})
