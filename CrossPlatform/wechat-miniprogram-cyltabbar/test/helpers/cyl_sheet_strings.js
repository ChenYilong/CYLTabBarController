/**
 * [EN] The example's `utils/cyl_sheet_strings.js` (the texts of the More sheet under the bar's string keys) run with a stand-in `t`, for the tests of the pages and the bar that
 *      spread it into their `strings`. [CN] 示例的 `utils/cyl_sheet_strings.js`（以 TabBar 的字符串键给出的 More 面板文字），以替身 `t` 运行，供把它展开到 `strings` 中的页面与 TabBar 的测试使用。
 */
const fs = require('node:fs')
const path = require('node:path')

const FILE = path.join(__dirname, '..', '..', 'example', 'miniprogram', 'utils', 'cyl_sheet_strings.js')

function sheetStringsModule(t = (key) => key) {
  const module = { exports: {} }
  new Function('require', 'module', 'exports', fs.readFileSync(FILE, 'utf8'))((name) => ({ './cyl_demo_localization': { t } })[name], module, module.exports)
  return module.exports
}

module.exports = { sheetStringsModule }
