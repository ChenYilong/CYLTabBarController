/**
 * [EN] The `wx` storage behind the tab order session (src/cyl-utils/cyl_order_storage.js): text in, text out under the key; a missing key, a value that is not
 *      text and a runtime without the storage functions read as nothing; a call that throws (a full quota, a blocked store) is swallowed; an empty key
 *      touches nothing. The `wx` is read at each call. Run in the WeChat DevTools simulator, unverified on a device. Run: `npm test`.
 * [CN] 顺序会话背后的 `wx` 存储（src/cyl-utils/cyl_order_storage.js）：按键存入文本、取出文本；缺失的键、不是文本的值、没有存储函数的运行时都读作「无」；抛出异常的调用
 *      （存储已满、存储被禁用）被吞掉；空键不碰任何东西。每次调用时才读取 `wx`。已在微信开发者工具模拟器中运行，尚未在真机上验证。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { createWxOrderStorage } = require('../src/cyl-utils/cyl_order_storage')

function fake() {
  const stored = new Map()
  const calls = []
  global.wx = {
    getStorageSync: (key) => { calls.push(['get', key]); return stored.has(key) ? stored.get(key) : '' },
    setStorageSync: (key, value) => { calls.push(['set', key, value]); stored.set(key, value) },
    removeStorageSync: (key) => { calls.push(['remove', key]); stored.delete(key) },
  }
  return { stored, calls }
}

test('text goes in and comes out under the key; remove clears it; a missing key is nothing', () => {
  const { stored, calls } = fake()
  const storage = createWxOrderStorage()
  assert.equal(storage.get('k'), undefined, 'wx answers an empty text for a missing key')
  storage.set('k', '["a","b"]')
  assert.equal(storage.get('k'), '["a","b"]')
  assert.equal(stored.get('k'), '["a","b"]')
  storage.remove('k')
  assert.equal(storage.get('k'), undefined)
  assert.deepEqual(calls.map((call) => call[0]), ['get', 'set', 'get', 'remove', 'get'])
})

test('a value that is not text reads as nothing', () => {
  fake()
  global.wx.getStorageSync = () => ({ a: 1 })
  assert.equal(createWxOrderStorage().get('k'), undefined)
  global.wx.getStorageSync = () => 5
  assert.equal(createWxOrderStorage().get('k'), undefined)
})

test('an empty key touches nothing', () => {
  const { calls } = fake()
  const storage = createWxOrderStorage()
  assert.equal(storage.get(''), undefined)
  storage.set('', 'x')
  storage.remove('')
  assert.deepEqual(calls, [])
})

test('a call that throws is swallowed: a full quota keeps the order in the bar only', () => {
  fake()
  const boom = () => { throw new Error('quota') }
  global.wx.getStorageSync = boom
  global.wx.setStorageSync = boom
  global.wx.removeStorageSync = boom
  const storage = createWxOrderStorage()
  assert.equal(storage.get('k'), undefined)
  assert.doesNotThrow(() => storage.set('k', 'x'))
  assert.doesNotThrow(() => storage.remove('k'))
})

test('a runtime without the storage functions, or without wx at all, stores nothing and does not throw', () => {
  global.wx = {}
  const storage = createWxOrderStorage()
  assert.equal(storage.get('k'), undefined)
  assert.doesNotThrow(() => { storage.set('k', 'x'); storage.remove('k') })
  delete global.wx
  assert.equal(storage.get('k'), undefined)
  assert.doesNotThrow(() => { storage.set('k', 'x'); storage.remove('k') })
})

test('the wx of the runtime is read at each call, not when the storage is made', () => {
  const storage = createWxOrderStorage()
  const { stored } = fake()
  storage.set('k', 'later')
  assert.equal(stored.get('k'), 'later')
})
