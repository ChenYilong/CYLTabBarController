/**
 * [EN] Loads the example's demo configuration for the node tests. Four modules it requires (../shared/configuration, animations,
 *      localization, strings_more) are copied into example/miniprogram/shared by `npm run setup` and git-ignored, so a fresh checkout,
 *      such as CI's unit-tests job, does not have them. While the demo modules load, those four requests resolve to small stubs that
 *      hold only what the configuration reads; the configuration itself is the real module.
 * [CN] 为节点测试加载示例的演示配置。它要求的四个模块（../shared/configuration、animations、localization、strings_more）由
 *      `npm run setup` 复制到 example/miniprogram/shared，并被 git 忽略，所以全新检出（例如 CI 的 unit-tests 任务）没有它们。
 *      演示模块加载期间，这四个请求解析为只含配置所读内容的小桩；配置本身仍是真实模块。
 */
const Module = require('node:module')
const path = require('node:path')

const SHARED_STUBS = {
  configuration: { CYLTabBarControllerThemes: { light: {}, dark: {} } },
  animations: { installed: 'lottie', files: [] },
  localization: {},
  strings_more: {},
}

function loadDemoConfiguration() {
  global.wx = {
    getAppBaseInfo: () => ({ language: 'en' }),
    getSystemInfoSync: () => ({ language: 'en' }),
    getFileSystemManager: () => ({ accessSync: () => {} }),
  }
  const file = path.resolve(__dirname, '../example/miniprogram/utils/cyl_demo_configuration.js')
  const originalLoad = Module._load
  Module._load = function load(request, parent, isMain) {
    const match = /^\.\.\/shared\/(configuration|animations|localization|strings_more)$/.exec(request)
    if (match && /cyl_demo_[a-z]+\.js$/.test((parent && parent.filename) || '')) return SHARED_STUBS[match[1]]
    return originalLoad.call(this, request, parent, isMain)
  }
  try {
    delete require.cache[file]
    return require(file)
  } finally {
    Module._load = originalLoad
  }
}

module.exports = { loadDemoConfiguration }
