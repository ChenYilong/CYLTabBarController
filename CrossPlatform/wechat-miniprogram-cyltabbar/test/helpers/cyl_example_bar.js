/**
 * [EN] The example app's custom tab bar (`example/miniprogram/custom-tab-bar/index.js`) run on a plain object, with stubs for its requires (the generated
 *      shared files are not in the repository), `Component`, `getApp` and `wx`: the methods can be called with a fake `this`.
 * [CN] 示例应用的自定义 TabBar（`example/miniprogram/custom-tab-bar/index.js`）运行在普通对象上，其 require、`Component`、`getApp` 与 `wx` 均为桩（生成的共享文件不在仓库中）：
 *      可以用假的 `this` 调用其方法。
 */
const fs = require('node:fs')
const path = require('node:path')

const { sheetStringsModule } = require('./cyl_sheet_strings')

const EXAMPLE = path.join(__dirname, '..', '..', 'example', 'miniprogram')

function exampleBar(overrides = {}) {
  const stubs = {
    '../utils/cyl_demo_configuration': { cylDemoConfiguration: () => ({}) },
    '../utils/cyl_demo_skins': { cylEffectiveSkin: () => ({}) },
    '../utils/cyl_demo_localization': { t: (key) => key, cylConfigurationTable: () => ({}), cylIsRightToLeft: () => false },
    '../utils/cyl_sheet_strings': sheetStringsModule(),
    '../shared/symbols': {},
    ...overrides,
  }
  let definition
  const had = Object.prototype.hasOwnProperty.call(global, 'Component')
  const previous = global.Component
  global.Component = (d) => { definition = d }
  try {
    const module = { exports: {} }
    new Function('require', 'module', 'exports', fs.readFileSync(path.join(EXAMPLE, 'custom-tab-bar', 'index.js'), 'utf8'))((name) => stubs[name], module, module.exports)
  } finally {
    if (had) global.Component = previous
    else delete global.Component
  }
  const bar = { data: { ...definition.data }, setData(patch) { Object.assign(this.data, patch) }, ...definition.methods }
  return { definition, bar }
}

module.exports = { exampleBar, EXAMPLE }
