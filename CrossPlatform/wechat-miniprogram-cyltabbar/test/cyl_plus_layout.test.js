/**
 * [EN] PlusButton symmetry (docs/PlusButton-Symmetry.md, rules 0 to 3) for the Mini Program: the two layout functions
 *      (src/cyl-tab-bar/cyl_plus_layout.js) against the shared case table docs/PlusButton-Symmetry-Cases.json (version 2), the
 *      default and parse of the key `CYLPlusButtonKeepsItemsSymmetric`, and the reader of the configuration. With false the answers
 *      are the previous release's (test/fixtures/plus_index_previous_release.json, made from the base commit e927d86ed).
 *      Node only: no wx. Run: `npm test`.
 * [CN] Mini Program 的 PlusButton 对称（docs/PlusButton-Symmetry.md，规则 0 至 3）：两个布局函数（src/cyl-tab-bar/cyl_plus_layout.js）
 *      对照共用用例表 docs/PlusButton-Symmetry-Cases.json（版本 2）、键 `CYLPlusButtonKeepsItemsSymmetric` 的默认值与解析，以及
 *      配置读取器。值为 false 时答案与上一个版本相同（test/fixtures/plus_index_previous_release.json，由基准提交 e927d86ed 生成）。
 *      仅 Node：不使用 wx。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { layout, resolvePlusLayout, CYL_MINIPROGRAM_STYLE_ROW } = require('../src/cyl-tab-bar/cyl_plus_layout')
const { cylReadConfiguration } = require('../src/cyl-tab-bar/cyl_configuration')

// [EN] docs/ is found by walking up from this file, so the test does not depend on how deep the package sits. [CN] 从本文件向上查找 docs/，因此不依赖包所在的深度。
function cylCasesPath() {
  for (let dir = __dirname; path.dirname(dir) !== dir; dir = path.dirname(dir)) {
    const candidate = path.join(dir, 'docs', 'PlusButton-Symmetry-Cases.json')
    if (fs.existsSync(candidate)) return candidate
  }
  throw new Error('docs/PlusButton-Symmetry-Cases.json not found above test/')
}

const CASES = JSON.parse(fs.readFileSync(cylCasesPath(), 'utf8'))
const PREVIOUS = JSON.parse(fs.readFileSync(path.join(__dirname, 'fixtures', 'plus_index_previous_release.json'), 'utf8'))
const range = (from, to) => Array.from({ length: Math.max(0, to - from) }, (_, i) => from + i)
const requestedValue = (name, n) => ({ absent: null, first: 0, middle: Math.floor(n / 2), last: n, beyond: n + 1, negative: -1 })[name]
// [EN] The case table's capacity of a style row: C below 2 is the row with capacity 1. [CN] 样式行在用例表中的容量：小于 2 的 C 对应容量 1 的行。
const expectedRow = (capacity, n) => CASES.expected.find((row) => row.capacity === (capacity !== null && capacity < 2 ? 1 : capacity) && row.n === n)
const OWN = CASES.styles.find((row) => row.id === 'miniprogram')

test('the case table is version 2 and has the Mini Program row', () => {
  assert.equal(CASES.version, 2)
  assert.deepEqual(OWN, { id: 'miniprogram', platform: 'miniprogram', styles: ['default', 'system', 'flatDesign', 'liquidGlass'], plusPage: null, capacity: null })
})

test('our own capacity equals the case table: the Mini Program draws every tab (capacity null)', () => {
  assert.equal(CYL_MINIPROGRAM_STYLE_ROW.capacity, OWN.capacity)
  assert.equal(CYL_MINIPROGRAM_STYLE_ROW.id, OWN.id)
})

test('layout(n, capacity) is every row of the case table, for each capacity', () => {
  for (const row of CASES.expected) {
    const { capacity, n } = row
    const want = { ...row }
    delete want.capacity
    delete want.n
    delete want.exemptFromSymmetry
    assert.deepEqual(layout(n, capacity), want, `capacity ${capacity}, n ${n}`)
  }
  for (const n of CASES.inputs.n) {
    assert.deepEqual(layout(n, 0), layout(n, 1), `every C below 2 is one case, n ${n}`)
    assert.deepEqual(layout(n, undefined), layout(n, null), `no capacity is no limit, n ${n}`)
  }
})

test('both sides hold the same number of items for every n >= 2 and C >= 2; More is two tabs or more', () => {
  for (const capacity of [2, 3, 4, 5, 6, 9, null]) {
    for (const n of range(2, 9)) {
      const { visible, more, plusIndex } = layout(n, capacity)
      const items = visible.length + (more.length ? 1 : 0)
      assert.equal(plusIndex, items - plusIndex, `left and right of the plus button, capacity ${capacity}, n ${n}`)
      assert.ok(more.length === 0 || more.length >= 2, `More holds two or more, capacity ${capacity}, n ${n}`)
      assert.deepEqual([...visible, ...more], range(0, n))
    }
  }
})

test('resolvePlusLayout: true and notImplemented give the expected row, whatever the index and the plus page', () => {
  for (const style of CASES.styles.filter((row) => !row.sameAs)) {
    for (const plusPage of style.plusPage === null ? [false, true] : [style.plusPage]) {
      for (const n of CASES.inputs.n) {
        for (const name of CASES.inputs.requestedIndex) {
          for (const symmetric of [true, 'notImplemented']) {
            const want = { ...expectedRow(style.capacity, n) }
            delete want.capacity
            delete want.n
            delete want.exemptFromSymmetry
            assert.deepEqual(resolvePlusLayout(n, style, plusPage, requestedValue(name, n), symmetric), want, `${style.id} page ${plusPage} n ${n} ${name} ${symmetric}`)
          }
        }
      }
    }
  }
  // [EN] Not given at all is the same as notImplemented. [CN] 完全没有给出，与 notImplemented 相同。
  assert.deepEqual(resolvePlusLayout(5, CYL_MINIPROGRAM_STYLE_ROW, true, 1), layout(5, null))
  assert.deepEqual(resolvePlusLayout(5, CYL_MINIPROGRAM_STYLE_ROW, true, 1, undefined), layout(5, null))
})

test('resolvePlusLayout with false is the previous release: every tab, the custom index when valid, else the middle', () => {
  for (const plusPage of [false, true]) {
    for (const n of CASES.inputs.n) {
      for (const name of CASES.inputs.requestedIndex) {
        const got = resolvePlusLayout(n, CYL_MINIPROGRAM_STYLE_ROW, plusPage, requestedValue(name, n), false)
        assert.deepEqual(got, { visible: range(0, n), more: [], plusIndex: PREVIOUS.index[n][name] }, `page ${plusPage} n ${n} ${name}`)
      }
    }
  }
})

test('the reader: plusButton.index is the layout result under true and the previous release under false', () => {
  const tabs = (n) => range(0, n).map((i) => ({ CYLTabBarItemIdentifier: `t${i}`, CYLTabBarItemTitle: `T${i}`, CYLTabBarItemImage: `t${i}.png` }))
  for (const n of CASES.inputs.n) {
    for (const name of CASES.inputs.requestedIndex) {
      for (const page of [false, true]) {
        const plus = { CYLTabBarItemIdentifier: 'plus', CYLTabBarItemTitle: 'Post' }
        if (page) plus.CYLTabBarItemPageIdentifier = 'p'
        if (requestedValue(name, n) !== null) plus.CYLPlusButtonIndexInTabBar = requestedValue(name, n)
        const read = (extra) => cylReadConfiguration({ CYLTabBarControllerTabBarItemsAttributes: tabs(n), CYLTabBarControllerPlusButton: { ...plus, ...extra } }, {}).plusButton
        assert.equal(read({}).index, layout(n, null).plusIndex, `default: n ${n} ${name}`)
        assert.equal(read({ CYLPlusButtonKeepsItemsSymmetric: true }).index, layout(n, null).plusIndex, `true: n ${n} ${name}`)
        assert.equal(read({ CYLPlusButtonKeepsItemsSymmetric: false }).index, PREVIOUS.index[n][name], `false: n ${n} ${name}`)
      }
    }
  }
})

test('the key: absent, invalid or unreadable is true; a false value (boolean, string, number) is false', () => {
  const keeps = (value, set = true) => {
    const plus = { CYLTabBarItemTitle: 'Post' }
    if (set) plus.CYLPlusButtonKeepsItemsSymmetric = value
    return cylReadConfiguration({ CYLTabBarControllerPlusButton: plus }, {}).plusButton.keepsItemsSymmetric
  }
  assert.equal(keeps(undefined, false), true, 'absent')
  for (const junk of [undefined, null, 'maybe', '', ' ', 'nope', 2, -1, 0.5, NaN, {}, [], () => false, 'fals']) {
    assert.equal(keeps(junk), true, `invalid value ${String(typeof junk === 'function' ? 'function' : JSON.stringify(junk))}`)
  }
  for (const yes of [true, 'true', 'TRUE', ' yes ', 1, '1']) assert.equal(keeps(yes), true, `true value ${yes}`)
  for (const no of [false, 'false', 'False', ' no ', 0, '0']) assert.equal(keeps(no), false, `false value ${no}`)
  // [EN] No plus button: nothing to read. [CN] 没有 PlusButton：无可读取。
  assert.equal(cylReadConfiguration({}, {}).plusButton, null)
})

test('no plus button: the reader has no layout to apply', () => {
  const model = cylReadConfiguration({ CYLTabBarControllerTabBarItemsAttributes: range(0, 7).map((i) => ({ CYLTabBarItemIdentifier: `t${i}` })) }, {})
  assert.equal(model.plusButton, null)
  assert.equal(model.items.length, 7)
})
