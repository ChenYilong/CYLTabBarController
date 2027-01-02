// [EN] The travelling lens: a tap that selects a neighbour moves the lens from the previous tab to the new one in 0.77 s,
//      stretched as the iOS reference (horizontal 1.08-1.13, vertical 0.83-0.89). The offset comes from the measured slots.
// [CN] 移动的透镜：点击选中相邻 Tab 时，透镜从上一个 Tab 在 0.77 s 内滑到新 Tab，形变与 iOS 参考一致（水平 1.08–1.13，
//      垂直 0.83–0.89）。偏移量来自实测的槽位。
const test = require('node:test')
const assert = require('node:assert')
const fs = require('node:fs')
const path = require('node:path')

const read = (file) => fs.readFileSync(path.join(__dirname, '../src', file), 'utf8')
// [EN] Loaded inside each test, so that a missing module fails its own tests only. [CN] 在每个测试内加载，缺失模块只使其自身的测试失败。
const travel = () => require('../src/cyl-tab-bar/cyl_lens_travel')
const { cylLoad, cylMount, configuration, bar, tap } = require('./helpers/cyl_bar_harness')

test('the offset is the previous slot minus the new one, rounded to 0.01 px', () => {
  const lefts = [25, 88.4, 150.2, 211.9, 283.3]
  const { cylLensTravelOffset } = travel()
  assert.strictEqual(cylLensTravelOffset(lefts, 0, 1), -63.4)
  assert.strictEqual(cylLensTravelOffset(lefts, 1, 0), 63.4)
  assert.strictEqual(cylLensTravelOffset(lefts, 2, 3), -61.7)
})

test('no travel without two measured slots, or to the same slot', () => {
  const { cylLensTravelOffset } = travel()
  const lefts = [25, 88.4]
  assert.strictEqual(cylLensTravelOffset(lefts, 1, 1), 0)
  assert.strictEqual(cylLensTravelOffset(lefts, -1, 1), 0)
  assert.strictEqual(cylLensTravelOffset(lefts, 0, 2), 0)
  assert.strictEqual(cylLensTravelOffset(null, 0, 1), 0)
  assert.strictEqual(cylLensTravelOffset([25, Number.NaN], 0, 1), 0)
})

test('the timing and the stretch are the iOS reference values', () => {
  const { CYL_LENS_TRAVEL_MS, CYL_LENS_TRAVEL_STRETCH } = travel()
  assert.strictEqual(CYL_LENS_TRAVEL_MS, 770)
  assert.ok(CYL_LENS_TRAVEL_STRETCH.x >= 1.08 && CYL_LENS_TRAVEL_STRETCH.x <= 1.13)
  assert.ok(CYL_LENS_TRAVEL_STRETCH.y >= 0.83 && CYL_LENS_TRAVEL_STRETCH.y <= 0.89)
})

test('the lens stylesheet travels by the offset and stretches at its peak, then settles on its own place', () => {
  const css = read('cyl-glass-lens/index.wxss').replace(/\/\*[\s\S]*?\*\//g, '')
  assert.match(css, /\.cyl-glass-lens-travel\s*\{[^}]*animation:\s*cyl-glass-lens-travel\s+var\(--cyl-travel-ms,\s*0\.77s\)/)
  const block = css.match(/@keyframes cyl-glass-lens-travel\s*\{([\s\S]*?)\n\}/)
  assert.ok(block, 'keyframes cyl-glass-lens-travel exists')
  assert.match(block[1], /0%\s*\{\s*transform:\s*translateX\(var\(--cyl-travel-x\)\)/)
  assert.match(block[1], /100%\s*\{\s*transform:\s*translateX\(0\)/)
  const peak = block[1].match(/40%\s*\{[^}]*scale\(([\d.]+),\s*([\d.]+)\)/)
  assert.ok(peak, 'the peak has a stretch')
  assert.ok(Number(peak[1]) >= 1.08 && Number(peak[1]) <= 1.13, 'horizontal stretch in 1.08-1.13')
  assert.ok(Number(peak[2]) >= 0.83 && Number(peak[2]) <= 0.89, 'vertical stretch in 0.83-0.89')
})

test('the lens gets its offset as a custom property and only animates when the tap animates the lens', () => {
  const wxml = read('cyl-glass-lens/index.wxml')
  assert.match(wxml, /style="--cyl-travel-x:\s*\{\{travelX\}\}px;\s*--cyl-travel-ms:\s*\{\{travelMs \|\| 770\}\}ms;"/)
  assert.match(wxml, /\{\{travelX && animated \? 'cyl-glass-lens-travel' : ''\}\}/)
  const js = read('cyl-glass-lens/index.js')
  assert.match(js, /travelX:\s*\{\s*type:\s*Number,\s*value:\s*0\s*\}/)
})

test('the selected tab item passes the offset to its lens, and the bar sets it only for a tap on this bar', () => {
  const itemJs = read('cyl-tab-bar-item/index.js')
  assert.match(itemJs, /lensTravelX:\s*\{\s*type:\s*Number,\s*value:\s*0\s*\}/)
  const itemWxml = read('cyl-tab-bar-item/index.wxml')
  assert.match(itemWxml, /travel-x="\{\{lensTravelX\}\}" travel-ms="\{\{lensTravelMs\}\}"/)
  const barWxml = read('cyl-tab-bar/index.wxml')
  assert.match(barWxml, /lens-travel-x="\{\{cylLensTravelKey === item\.key \? cylLensTravelX : 0\}\}"/)
  assert.match(barWxml, /lens-travel-ms="\{\{cylLensTravelKey === item\.key \? cylLensTravelMs : 0\}\}"/)
  const barJs = read('cyl-tab-bar/index.js')
  assert.match(barJs, /cylSelect\(key, animateLens, followed\) \{[\s\S]*?this\.cylTravelPatch\(fromKey, key\)/)
  assert.match(barJs, /cylTravelPatch\(fromKey, toKey, source\) \{[\s\S]*?cylLensTravelOffset\(/)
  assert.match(barJs, /cylFollowSelection\(context, key\) \{[\s\S]*?this\.cylSelect\(key, false, followed\)/)
  assert.match(barJs, /cylLastSelection = \{[^}]*from: ''/)
  assert.match(barJs, /cylMeasureSlots\(/)
})

test('a travel lasts 0.77 s for one slot and 1.5 s for three, as the iOS reference (linear between, one slot more adds 0.365 s)', () => {
  const { cylLensTravelDuration } = travel()
  assert.strictEqual(cylLensTravelDuration(1), 770)
  assert.strictEqual(cylLensTravelDuration(2), 1135)
  assert.strictEqual(cylLensTravelDuration(3), 1500)
})

test('the item declares its travel duration as a Number, next to the offset', () => {
  assert.match(read('cyl-tab-bar-item/index.js'), /lensTravelMs:\s*\{\s*type:\s*Number,\s*value:\s*0\s*\}/)
})

test('a failed slot measurement leaves the signature available for a successful retry', () => {
  const b = bar(4, null)
  b.cylMeasuredSignature = null
  b.cylSlotLeftKeys = null
  b.cylSlotLefts = null
  const createSelectorQuery = b.createSelectorQuery
  b.createSelectorQuery = () => {
    const query = {
      selectAll() { return query },
      select() { return query },
      fields() { return query },
      boundingClientRect() { return query },
      exec(callback) { callback([null]) },
    }
    return query
  }

  b.cylMeasureSlots()
  assert.equal(b.cylMeasuredSignature, null)

  b.createSelectorQuery = createSelectorQuery
  b.cylMeasureSlots()
  assert.ok(b.cylMeasuredSignature)
  assert.deepEqual(b.cylSlotLeftKeys, b.data.cylSlots.map((slot) => slot.key))
  assert.equal(b.cylSlotLefts.length, b.data.cylSlots.length)
})

test('a followed tap stops travelling when its shared selection expires', () => {
  const originalNow = Date.now
  let now = 1000
  Date.now = () => now
  try {
    const definition = cylLoad()
    const tapped = cylMount(definition, configuration(4, null))
    const followed = cylMount(definition, configuration(4, null))
    tap(tapped, 't1')
    assert.equal(followed.cylSelectedKey, 't1')

    followed.cylSelectIdentifier('t0')
    let travelCount = 0
    const cylTravelPatch = followed.cylTravelPatch
    followed.cylTravelPatch = function (...args) {
      travelCount += 1
      return cylTravelPatch.apply(this, args)
    }
    now += 3001
    followed.cylFollowSelection(tapped.cylModel.context || '', 't1')

    assert.equal(followed.cylSelectedKey, 't1')
    assert.equal(travelCount, 0)
  } finally {
    Date.now = originalNow
  }
})

test('a valid older slot measurement is retained when the newest measurement fails', () => {
  const b = bar(4, null)
  const callbacks = []
  b.createSelectorQuery = () => {
    const query = {
      selectAll() { return query },
      select() { return query },
      fields() { return query },
      boundingClientRect() { return query },
      exec(callback) { callbacks.push(callback) },
    }
    return query
  }
  b.cylMeasuredSignature = null
  b.cylMeasureSlots()
  b.cylMeasureSlots()
  const lefts = b.data.cylSlots.map((slot, index) => ({ left: 10 + index * 10 }))

  callbacks[0]([lefts])
  callbacks[1]([null])
  assert.ok(b.cylMeasuredSignature)
  assert.deepEqual(b.cylSlotLeftKeys, b.data.cylSlots.map((slot) => slot.key))
  assert.deepEqual(b.cylSlotLefts, [10, 20, 30, 40])
})

test('an older slot measurement cannot overwrite the measurement after resize', () => {
  const b = bar(4, null)
  const callbacks = []
  b.createSelectorQuery = () => {
    const query = {
      selectAll() { return query },
      select() { return query },
      fields() { return query },
      boundingClientRect() { return query },
      exec(callback) { callbacks.push(callback) },
    }
    return query
  }

  b.cylRemeasureSlots()
  b.cylRemeasureSlots()
  const lefts = (first) => b.data.cylSlots.map((slot, index) => ({ left: first + index * 10 }))

  callbacks[1]([lefts(200)])
  assert.deepEqual(b.cylSlotLefts, [200, 210, 220, 230])
  callbacks[0]([lefts(10)])
  assert.deepEqual(b.cylSlotLefts, [200, 210, 220, 230])
})

test('a failed resize measurement clears the pre-resize slot lefts', () => {
  const b = bar(4, null)
  const callbacks = []
  b.cylSlotLeftKeys = b.data.cylSlots.map((slot) => slot.key)
  b.cylSlotLefts = [10, 20, 30, 40]
  b.createSelectorQuery = () => {
    const query = {
      selectAll() { return query },
      select() { return query },
      fields() { return query },
      boundingClientRect() { return query },
      exec(callback) { callbacks.push(callback) },
    }
    return query
  }

  b.cylRemeasureSlots()
  assert.equal(b.cylSlotLefts, null)
  assert.equal(b.cylSlotLeftKeys, null)

  callbacks[0]([null])
  assert.equal(b.cylSlotLefts, null)
  assert.equal(b.cylSlotLeftKeys, null)
})
