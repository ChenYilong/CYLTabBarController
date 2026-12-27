/**
 * [EN] The example's Lottie icons in the bar are 22 x 22, as the Swift example (docs/iOS-Liquid-Glass-Look.md, the icon size
 *      row: no CYLTabBarLottieSize, so the normal image's 22 x 22 applies). The demo configuration sets the same size for every
 *      Lottie tab, so the icons match the iOS reference; the component's default is unchanged. Run: `npm test`.
 * [CN] 示例栏内的 Lottie 图标为 22 x 22，与 Swift 示例一致（docs/iOS-Liquid-Glass-Look.md 的图标尺寸行：未设置
 *      CYLTabBarLottieSize，取普通图片的 22 x 22）。示例配置为每个 Lottie Tab 设置同样的尺寸，与 iOS 参考一致；组件的默认值不变。
 *      运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

function demoConfiguration() {
  global.wx = {
    getAppBaseInfo: () => ({ language: 'en' }),
    getSystemInfoSync: () => ({ language: 'en' }),
    getFileSystemManager: () => ({ accessSync: () => {} }),
  }
  const file = require.resolve('../example/miniprogram/utils/cyl_demo_configuration')
  delete require.cache[file]
  return require(file)
}

test('the Lottie icons of the example bar are 22 x 22, as the Swift example', () => {
  const { cylDemoConfiguration } = demoConfiguration()
  const config = cylDemoConfiguration({}, undefined)
  const items = config.CYLTabBarControllerTabBarItemsAttributes || []
  const lottie = items.filter((item) => item.CYLTabBarLottieURL)
  assert.ok(lottie.length >= 4, `Lottie tabs: ${lottie.length}`)
  lottie.forEach((item) => {
    assert.equal(item.CYLTabBarLottieSize, '{22, 22}', `size of ${item.CYLTabBarItemIdentifier}`)
  })
})
