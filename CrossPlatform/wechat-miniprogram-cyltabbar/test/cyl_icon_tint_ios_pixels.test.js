'use strict'

/**
 * [EN] Mini Program tint pixels against the iOS pixel table (item 58, step 2). node draws no pixels, so the comparison needs a
 *      renderer (WeChat DevTools automator on Windows). The iOS table is written by the Mac; until it exists this test is skipped,
 *      and no iOS value is written here. The table's schema is not defined yet: this test does not read it beyond its existence.
 * [CN] 小程序着色像素与 iOS 像素表的对照（第 58 项，步骤 2）。node 不绘制像素，对照需要渲染器（Windows 上的微信开发者工具 automator）。
 *      iOS 表由 Mac 生成；表存在之前本测试跳过，且这里不写入任何 iOS 数值。表的格式尚未定义：本测试只检查文件是否存在。
 */
const test = require('node:test')
const fs = require('node:fs')
const path = require('node:path')

// [EN] Expected location of the Mac's table (not yet sent). [CN] Mac 表的预期位置（尚未送达）。
const TABLE = path.join(__dirname, '..', '..', '..', 'docs', 'todo', '20261226', 'Icon-Tint-iOS-Pixels.json')
const ICONS = ['F1', 'F2', 'F3', 'F4', 'F5', 'F6', 'F7']

test('iOS pixel table for the seven test icons is present', { skip: fs.existsSync(TABLE) ? false : 'waiting for the Mac iOS pixel table: ' + TABLE }, () => {
  // [EN] Present: the comparison against the renderer goes here once the table schema is known. [CN] 表存在：待表格式确定后在此比对渲染结果。
  const raw = fs.readFileSync(TABLE, 'utf8')
  JSON.parse(raw)
  for (const icon of ICONS) {
    if (!raw.includes(icon)) throw new Error(`the iOS table has no entry for ${icon}`)
  }
})
