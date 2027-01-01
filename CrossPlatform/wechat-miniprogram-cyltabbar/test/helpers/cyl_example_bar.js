/**
 * [EN] The example app's custom tab bar (`example/miniprogram/custom-tab-bar/index.js`) run on a plain object, with stubs for its requires (the generated
 *      shared files are not in the repository), `Component`, `getApp` and `wx`: the methods can be called with a fake `this`.
 * [CN] 示例应用的自定义 TabBar（`example/miniprogram/custom-tab-bar/index.js`）运行在普通对象上，其 require、`Component`、`getApp` 与 `wx` 均为桩（生成的共享文件不在仓库中）：
 *      可以用假的 `this` 调用其方法。
 */
const path = require('node:path')

const { sheetStringsModule } = require('./cyl_sheet_strings')
const { loadModule } = require('./cyl_load_module')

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
  loadModule(path.join(EXAMPLE, 'custom-tab-bar', 'index.js'), stubs, { Component: (d) => { definition = d } })
  const bar = { data: { ...definition.data }, setData(patch) { Object.assign(this.data, patch) }, ...definition.methods }
  return { definition, bar }
}

module.exports = { exampleBar, EXAMPLE }
