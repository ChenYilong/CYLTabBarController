/**
 * [EN] The shared cases of the scrollable mode and of swiping (docs/Tab-Bar-Scroll-Cases.json), in the one place that knows where the file is. A
 *      missing file fails the tests.
 * [CN] 可滚动模式与滑动切换的共享用例（docs/Tab-Bar-Scroll-Cases.json），只有这一处知道文件位置。文件缺失时测试失败。
 */
const fs = require('node:fs')
const path = require('node:path')

module.exports = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', '..', '..', 'docs', 'Tab-Bar-Scroll-Cases.json'), 'utf8'))
