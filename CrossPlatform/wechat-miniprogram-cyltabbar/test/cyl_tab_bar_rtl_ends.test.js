/**
 * [EN] Right to left, the Liquid Glass end spaces: the first slot is on the right of the bar, so its 10 pt outer end space is on its right and
 *      the last slot's is on its left. The bar takes the class cyl-rtl from its computed direction, and the slot edges are measured again
 *      after the class is drawn. Without this the lens of the first slot sits 6 pt past the bar edge (measured 2027-01-03 on WeChat DevTools).
 *      Run: `npm test`.
 * [CN] 从右到左时的液态玻璃端部空白：第一个槽位在 TabBar 的右侧，因此其 10 pt 外端空白在右侧，最后一个槽位的在左侧。TabBar 按其计算方向
 *      获得 cyl-rtl 类，并在类绘制之后重新测量槽位边缘。没有这一点，第一个槽位的透镜会越过 TabBar 边缘 6 pt（2027-01-03 在微信开发者工具中测得）。
 *      运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const { DIR, bar } = require('./helpers/cyl_bar_harness')
const { declarations } = require('./helpers/wxss')

const wxss = path.join(DIR, 'index.wxss')
const wxml = fs.readFileSync(path.join(DIR, 'index.wxml'), 'utf8')
const source = fs.readFileSync(path.join(DIR, 'index.js'), 'utf8')

test('right to left: the outer end padding of the first slot is on its right, that of the last slot on its left', () => {
  const first = declarations(wxss, '.cyl-style-liquidGlass.cyl-rtl > .cyl-tab:first-child')
  assert.equal(first['padding-right'], '10px')
  assert.equal(first['padding-left'], '0px')
  assert.equal(first['--cyl-slot-pad-right'], '10px')
  const last = declarations(wxss, '.cyl-style-liquidGlass.cyl-rtl > .cyl-tab:last-child')
  assert.equal(last['padding-left'], '10px')
  assert.equal(last['padding-right'], '0px')
  assert.equal(last['--cyl-slot-pad-left'], '10px')
})

test('the bar takes the cyl-rtl class from its measured direction, and the slot edges are measured again after a change', () => {
  assert.match(wxml, /class="cyl-tab-bar[^"]*\{\{cylRtl \? 'cyl-rtl' : ''\}\}/)
  assert.match(source, /select\('\.cyl-tab-bar'\)\.fields\(\{ computedStyle: \['direction'\] \}\)[\s\S]*const directionResult = result\?\.\[1\];[\s\S]*const rtl = directionResult && directionResult\.direction\s*\? directionResult\.direction === 'rtl'\s*:\s*Boolean\(this\.data\.cylRtl\);/)
  assert.match(source, /this\.setData\(\{ cylRtl: rtl \}, \(\) => \{[\s\S]*this\.cylMeasureSlots\(\)/)
  assert.match(source, /const padded = this\.data\.cylRtl \? rects\.length - 1 : 0;/)
})

test('a missing direction result preserves the current right-to-left state', () => {
  const b = bar(4, null)
  b.data.cylRtl = true
  b.cylMeasuredSignature = null
  b.createSelectorQuery = () => {
    const query = {
      selectAll() { return query },
      select() { return query },
      fields() { return query },
      boundingClientRect() { return query },
      exec(callback) {
        callback([b.data.cylSlots.map((_, index) => ({ left: index * 50 })), undefined])
      },
    }
    return query
  }

  b.cylMeasureSlots()

  assert.equal(b.data.cylRtl, true)
})
