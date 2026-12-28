'use strict'

/**
 * [EN] The six Mini Program tint-check fixtures (item 58): F1 to F6 are 48 x 48 RGBA PNGs in example/test-fixtures/tint-check/images.
 *      The device check draws them at 60 pt, which is 48 px in the 390 pt screenshot, and compares the pixels with the composite of each
 *      fixture. This test decodes the PNGs with node's zlib (no image library) and checks what that comparison relies on: the size and
 *      colour type, that each icon has visible pixels and more than one colour, and that the six fixtures are distinct. It does not compare
 *      them with iOS: the Mac's pixel table is not in this repository yet, so that comparison is still to do.
 * [CN] 小程序着色检查的六张测试图（第 58 项）：F1 至 F6 为 example/test-fixtures/tint-check/images 中的 48 x 48 RGBA PNG。
 *      设备检查以 60 pt 绘制，在 390 pt 宽的截图中为 48 px，并将像素与各图的合成结果比对。本测试用 node 的 zlib 解码 PNG（不依赖图像库），
 *      检查比对所依赖的条件：尺寸与颜色类型、每个图标含可见像素且不止一种颜色、六张图互不相同。它不与 iOS 比对：Mac 的像素表尚未进入本仓库，该比对仍待完成。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const zlib = require('node:zlib')
const crypto = require('node:crypto')

const FIXTURES = path.join(__dirname, '..', 'example', 'test-fixtures', 'tint-check', 'images')
const NAMES = ['F1', 'F2', 'F3', 'F4', 'F5', 'F6']
const SIZE = 48
const BYTES_PER_PIXEL = 4
const SIGNATURE = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])

// [EN] Reverse the PNG scanline filters (types 0 to 4) for 8-bit RGBA, non-interlaced. [CN] 还原 PNG 扫描行滤波（类型 0 至 4），适用于 8 位 RGBA、非交错。
function unfilter(raw, width, height) {
  const stride = width * BYTES_PER_PIXEL
  const out = Buffer.alloc(stride * height)
  let position = 0
  for (let y = 0; y < height; y++) {
    const type = raw[position++]
    for (let x = 0; x < stride; x++) {
      const value = raw[position++]
      const left = x >= BYTES_PER_PIXEL ? out[y * stride + x - BYTES_PER_PIXEL] : 0
      const up = y > 0 ? out[(y - 1) * stride + x] : 0
      const upLeft = y > 0 && x >= BYTES_PER_PIXEL ? out[(y - 1) * stride + x - BYTES_PER_PIXEL] : 0
      let predicted
      if (type === 0) predicted = 0
      else if (type === 1) predicted = left
      else if (type === 2) predicted = up
      else if (type === 3) predicted = (left + up) >> 1
      else if (type === 4) {
        const estimate = left + up - upLeft
        const distanceLeft = Math.abs(estimate - left)
        const distanceUp = Math.abs(estimate - up)
        const distanceUpLeft = Math.abs(estimate - upLeft)
        predicted = distanceLeft <= distanceUp && distanceLeft <= distanceUpLeft ? left : distanceUp <= distanceUpLeft ? up : upLeft
      } else throw new Error(`unknown PNG filter type ${type}`)
      out[y * stride + x] = (value + predicted) & 0xff
    }
  }
  return out
}

// [EN] Decode one PNG: its header and its RGBA pixels. [CN] 解码一张 PNG：其文件头与 RGBA 像素。
function decodePng(buffer) {
  assert.ok(buffer.subarray(0, 8).equals(SIGNATURE), 'the file has a PNG signature')
  let offset = 8
  let header = null
  const chunks = []
  while (offset < buffer.length) {
    const length = buffer.readUInt32BE(offset)
    const type = buffer.toString('latin1', offset + 4, offset + 8)
    const data = buffer.subarray(offset + 8, offset + 8 + length)
    if (type === 'IHDR') {
      header = { width: data.readUInt32BE(0), height: data.readUInt32BE(4), bitDepth: data[8], colorType: data[9], interlace: data[12] }
    } else if (type === 'IDAT') {
      chunks.push(data)
    } else if (type === 'IEND') {
      break
    }
    offset += 12 + length
  }
  assert.ok(header, 'the PNG has an IHDR chunk')
  const raw = zlib.inflateSync(Buffer.concat(chunks))
  assert.equal(raw.length, header.height * (1 + header.width * BYTES_PER_PIXEL), 'the image data has one filter byte per row')
  return { header, pixels: unfilter(raw, header.width, header.height) }
}

for (const name of NAMES) {
  test(`${name} is a ${SIZE} x ${SIZE} 8-bit RGBA PNG`, () => {
    const { header } = decodePng(fs.readFileSync(path.join(FIXTURES, `${name}.png`)))
    assert.equal(header.width, SIZE)
    assert.equal(header.height, SIZE)
    assert.equal(header.bitDepth, 8)
    assert.equal(header.colorType, 6, 'colour type 6 (RGBA)')
    assert.equal(header.interlace, 0, 'not interlaced')
  })

  test(`${name} has visible content and more than one colour`, () => {
    const { pixels } = decodePng(fs.readFileSync(path.join(FIXTURES, `${name}.png`)))
    const colours = new Set()
    let visible = 0
    for (let i = 0; i < pixels.length; i += BYTES_PER_PIXEL) {
      colours.add(pixels.toString('hex', i, i + BYTES_PER_PIXEL))
      if (pixels[i + 3] > 0) visible++
    }
    assert.ok(visible > 0, 'at least one pixel with alpha above zero')
    assert.ok(colours.size > 1, 'more than one RGBA value')
  })
}

test('the six fixtures are distinct images', () => {
  const digests = NAMES.map((name) => {
    const { pixels } = decodePng(fs.readFileSync(path.join(FIXTURES, `${name}.png`)))
    return crypto.createHash('sha256').update(pixels).digest('hex')
  })
  assert.equal(new Set(digests).size, NAMES.length, 'no two fixtures have the same pixels')
})
