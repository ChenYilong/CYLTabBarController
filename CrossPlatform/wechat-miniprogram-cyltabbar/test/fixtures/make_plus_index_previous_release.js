// [EN] Makes test/fixtures/plus_index_previous_release.json: the previous release's plus button index and slot keys, read from the
//      code of the base commit (the release before PlusButton symmetry), not written by hand.
//        git archive 272a6abf1 CrossPlatform/wechat-miniprogram-cyltabbar/src | tar -x -C <dir>
//        node test/fixtures/make_plus_index_previous_release.js <dir>   (the output is the fixture without its two text fields)
// [CN] 生成 test/fixtures/plus_index_previous_release.json：上一个版本（PlusButton 对称之前）的 PlusButton 索引与槽位 key，
//      由基准提交的代码读出，而不是手写。用法见上（输出为去掉两个说明字段的 fixture）。
'use strict'
const path = require('node:path')
const root = path.join(process.argv[2], 'CrossPlatform/wechat-miniprogram-cyltabbar/src/cyl-tab-bar')
const { cylReadConfiguration } = require(path.join(root, 'cyl_configuration.js'))

const tabs = (n) => Array.from({ length: n }, (_, i) => ({ CYLTabBarItemIdentifier: `t${i}`, CYLTabBarItemTitle: `T${i}`, CYLTabBarItemImage: `t${i}.png` }))
const requested = (name, n) => ({ absent: undefined, first: 0, middle: Math.floor(n / 2), last: n, beyond: n + 1, negative: -1 }[name])

// 1. The plus index of the reader, n 0..8 x requestedIndex x plusPage.
const index = {}
for (let n = 0; n <= 8; n += 1) {
  index[n] = {}
  for (const name of ['absent', 'first', 'middle', 'last', 'beyond', 'negative']) {
    const attributes = { CYLTabBarItemIdentifier: 'plus', CYLTabBarItemTitle: 'Post', CYLTabBarItemPageIdentifier: 'p' }
    if (requested(name, n) !== undefined) attributes.CYLPlusButtonIndexInTabBar = requested(name, n)
    const withPage = cylReadConfiguration({ CYLTabBarControllerTabBarItemsAttributes: tabs(n), CYLTabBarControllerPlusButton: attributes }, {}).plusButton.index
    delete attributes.CYLTabBarItemPageIdentifier
    const withoutPage = cylReadConfiguration({ CYLTabBarControllerTabBarItemsAttributes: tabs(n), CYLTabBarControllerPlusButton: attributes }, {}).plusButton.index
    if (withPage !== withoutPage) throw new Error(`page changes the index at ${n} ${name}`)
    index[n][name] = withPage
  }
}

// 2. The bar: slot keys with the plus button, for a custom index and hidden tabs.
function bar(configuration, hidden) {
  global.wx = { getSystemInfoSync: () => ({ theme: 'light' }), getAppBaseInfo: () => ({ theme: 'light' }) }
  let definition
  global.Component = (d) => { definition = d }
  const file = path.join(root, 'index.js')
  delete require.cache[file]
  require(file)
  delete global.Component
  const data = { ...definition.data }
  Object.entries(definition.properties).forEach(([key, value]) => { data[key] = value.value })
  Object.assign(data, { configuration, hiddenIdentifiers: hidden || [] })
  const observed = Object.keys(definition.observers)[0].split(',').map((key) => key.trim())
  const instance = {
    data, cylBadges: {}, cylCovers: {}, cylBadgeAttributes: {},
    setData(patch, callback) {
      Object.entries(patch).forEach(([key, value]) => { this.data[key] = value })
      if (observed.some((key) => key in patch)) this.cylRender()
      if (callback) callback()
    },
    selectComponent: () => null,
    triggerEvent() {},
    ...definition.methods,
  }
  instance.cylSyncLottie = () => {}
  definition.lifetimes.attached.call(instance)
  return instance.data.cylSlots.map((slot) => slot.key)
}
const cases = []
for (const [n, requestedIndex, hidden] of [[5, 3, []], [5, 3, ['t1']], [5, 1, ['t0', 't4']], [4, 2, []], [4, 0, ['t3']], [3, 3, []], [6, undefined, []], [6, undefined, ['t2']], [7, 1, []]]) {
  const attributes = { CYLTabBarItemIdentifier: 'plus', CYLTabBarItemTitle: 'Post', CYLTabBarItemImage: 'p.png' }
  if (requestedIndex !== undefined) attributes.CYLPlusButtonIndexInTabBar = requestedIndex
  cases.push({ n, requestedIndex: requestedIndex === undefined ? null : requestedIndex, hidden, keys: bar({ CYLTabBarControllerTabBarItemsAttributes: tabs(n), CYLTabBarControllerPlusButton: attributes }, hidden) })
}
console.log(JSON.stringify({ index, bar: cases }))
