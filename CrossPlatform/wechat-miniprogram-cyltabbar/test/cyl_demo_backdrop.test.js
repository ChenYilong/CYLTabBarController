const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

// [EN] The demo backdrop is the two-colour plate of the iOS demo: light #A6FFE8 to #B8B8C9, dark #00033F to #005B6B, with no middle stop.
// [CN] 示例背板与 iOS 示例的双色背板一致：浅色 #A6FFE8 到 #B8B8C9，深色 #00033F 到 #005B6B，没有中间色标。
for (const page of ['home', 'inset', 'badge-tags']) {
  test(`the ${page} page backdrop has the two iOS demo colours and no middle stop`, () => {
    const css = fs.readFileSync(path.join(__dirname, '../example/miniprogram/pages', page, 'index.wxss'), 'utf8')
    assert.match(css, /linear-gradient\(to bottom right, #a6ffe8 0%, #b8b8c9 100%\)/)
    assert.match(css, /linear-gradient\(to bottom right, #00033f 0%, #005b6b 100%\)/)
    assert.doesNotMatch(css, /#afdcd9|#002f55/)
  })
}
