/**
 * [EN] A resting cyl-rive icon stops its render loop (B32, docs/Animated-Item.md): it draws the frames of its last change
 *      and asks for no further frame; a play, a pause, a stop or a new tint draws again. A fake canvas runs the frames
 *      by hand and a fake Rive runtime counts the draws (no mini program runtime, no WebAssembly).
 * [CN] 静止的 cyl-rive 图标会停止渲染循环（B32，docs/Animated-Item.md）：画完最后一次变化的帧后不再请求新的帧；播放、暂停、停止或新的
 *      tint 会重新绘制。伪造的画布手动执行帧，伪造的 Rive 运行时统计绘制次数（不需要小程序运行时与 WebAssembly）。
 */
const test = require('node:test')
const assert = require('node:assert')

function loadComponent() {
  let definition = null
  global.Component = (options) => { definition = options }
  global.wx = global.wx || { getSystemInfoSync: () => ({ platform: 'ios' }), getDeviceInfo: () => ({ platform: 'ios' }) }
  delete require.cache[require.resolve('../miniprogram_dist/cyl-rive/index.js')]
  require('../miniprogram_dist/cyl-rive/index.js')
  delete global.Component
  return definition
}

/** [EN] An icon over a fake state: `frames(n)` runs up to n requested frames and answers how many ran. [CN] 基于伪造状态的图标：`frames(n)` 最多执行 n 个已请求的帧，并返回实际执行的数量。 */
function makeIcon(definition, { playing = false, isStateMachine = true, moving = () => true } = {}) {
  const queue = []
  const counts = { draws: 0, advanced: [] }
  const canvas = {
    width: 84,
    height: 84,
    requestAnimationFrame: (callback) => { queue.push(callback); return queue.length },
    cancelAnimationFrame: () => {},
    getContext: () => null,
  }
  const rive = { Fit: { contain: 'contain' }, Alignment: { center: 'center' }, resolveAnimationFrame: () => {} }
  const renderer = { clear() {}, save() {}, restore() {}, align() {} }
  const artboard = { bounds: {}, advance: (seconds) => counts.advanced.push(seconds), draw: () => { counts.draws += 1 } }
  const instance = { advance: () => moving(), apply: () => {}, inputCount: () => 0 }
  const icon = { data: { tint: '', fit: 'contain', speed: 1, loop: false }, events: [], triggerEvent(name) { this.events.push(name) } }
  Object.assign(icon, definition.methods)
  icon.cylState = { rive, canvas, renderer, artboard, instance, isStateMachine, options: {}, playing, last: 0 }
  let time = 0
  const frames = (limit) => {
    let ran = 0
    while (ran < limit && queue.length > 0) {
      time += 16
      queue.shift()(time)
      ran += 1
    }
    return ran
  }
  icon.setTint = (tint) => { icon.data.tint = tint; definition.observers.tint.call(icon, tint) }
  return { icon, state: icon.cylState, counts, frames, pending: () => queue.length }
}

test('a resting icon draws the frames of its last change, then asks for no further frame', () => {
  const { icon, counts, frames, pending } = makeIcon(loadComponent())
  icon.cyl_wake()
  assert.equal(frames(100), 2, 'two frames, not one per screen refresh')
  assert.equal(counts.draws, 2)
  assert.equal(pending(), 0, 'no frame is requested while it rests')
  assert.deepEqual(counts.advanced, [0, 0], 'a resting icon does not advance')
})

test('a playing icon keeps its render loop', () => {
  const { icon, counts, frames, pending } = makeIcon(loadComponent())
  icon.cyl_wake()
  frames(100)
  icon.cyl_play()
  assert.equal(frames(30), 30, 'a frame per refresh while it plays')
  assert.equal(counts.draws, 32)
  assert.equal(pending(), 1)
  assert.ok(counts.advanced[3] > 0, 'the time between frames is advanced, not the time it rested')
  assert.ok(counts.advanced.slice(2).every((seconds) => seconds <= 0.1))
})

test('a pause, a stop and a new tint draw a resting icon again, and the loop stops again', () => {
  const { icon, counts, frames, pending } = makeIcon(loadComponent(), { playing: true })
  icon.cyl_wake()
  frames(10)
  icon.cyl_pause()
  const paused = frames(100)
  assert.ok(paused >= 1 && paused <= 2, `the paused frame is drawn (${paused} frames)`)
  assert.equal(pending(), 0)
  const before = counts.draws
  icon.cyl_stop()
  assert.equal(frames(100), 2)
  icon.setTint('#007AFF')
  assert.equal(frames(100), 2, 'the new color is drawn')
  icon.setTint('#007AFF')
  assert.equal(frames(100), 0, 'the same tint set again (an observer runs on every set) draws nothing')
  assert.equal(counts.draws, before + 4)
  assert.equal(pending(), 0)
})

test('two changes in one turn request one frame, not two loops', () => {
  const { icon, frames, pending } = makeIcon(loadComponent())
  icon.cyl_wake()
  icon.cyl_wake()
  icon.cyl_stop()
  assert.equal(pending(), 1)
  assert.equal(frames(100), 2)
})

test('a playing state machine that has settled stops its loop too, and moves again after a change', () => {
  // [EN] A played icon whose input went back, or an icon resumed after a scroll: `playing` stays true. [CN] 输入已恢复的播放过的图标，或滚动后恢复的图标：`playing` 仍为 true。
  let isMoving = true
  const { icon, counts, frames, pending } = makeIcon(loadComponent(), { playing: true, moving: () => isMoving })
  icon.cyl_wake()
  assert.equal(frames(20), 20, 'it moves: a frame per refresh')
  isMoving = false
  assert.equal(frames(100), 3, 'settled: three more frames, then none')
  assert.equal(pending(), 0)
  const before = counts.draws
  icon.cyl_wake()
  isMoving = true
  assert.equal(frames(10), 10, 'a change (an input, a trigger) starts the loop again while it moves')
  assert.equal(counts.draws, before + 10)
  isMoving = false
  frames(100)
  assert.equal(pending(), 0)
})

test('a playing linear animation is never taken as settled', () => {
  const { icon, frames, pending } = makeIcon(loadComponent(), { playing: true, isStateMachine: false, moving: () => false })
  icon.cyl_wake()
  assert.equal(frames(50), 50)
  assert.equal(pending(), 1)
})

test('an input set by a timer draws a settled icon again', (t) => {
  // [EN] A held input goes off when its duration ends, long after the state machine settled and the loop stopped.
  // [CN] 保持的输入在时长结束时关闭，此时状态机早已稳定、循环已经停止。
  t.mock.timers.enable({ apis: ['setTimeout'] })
  let isMoving = false
  const { icon, state, frames, pending } = makeIcon(loadComponent(), { playing: true, moving: () => isMoving })
  const input = { value: false }
  state.options = { duration: 1 }
  icon.cyl_playInput(state, { boolInput: { asBool: () => input } }, 0, 1)
  assert.equal(input.value, true)
  frames(100)
  assert.equal(pending(), 0, 'settled with the input on: the loop has stopped')
  t.mock.timers.tick(1000)
  assert.equal(input.value, false, 'the duration ended')
  assert.equal(pending(), 1, 'the icon is drawn in the off state')
  assert.equal(frames(100), 3)
  assert.deepEqual(icon.events, ['complete'])
})
