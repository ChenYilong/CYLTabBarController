/**
 * [EN] A fake `setTimeout` clock that lists the timers still pending, which the mock timers of `node:test` cannot do: `install()` replaces the globals,
 *      `tick(ms)` runs what is due, `pending()` lists what waits, `restore()` puts the real functions back.
 * [CN] 可列出尚未触发计时器的伪 `setTimeout` 时钟（`node:test` 的 mock 计时器做不到）：`install()` 替换全局函数，`tick(ms)` 运行到期的计时器，
 *      `pending()` 列出仍在等待的计时器，`restore()` 恢复真实函数。
 */
function fakeClock() {
  const real = { setTimeout: global.setTimeout, clearTimeout: global.clearTimeout }
  const timers = new Map()
  let now = 0
  let next = 1
  return {
    install() {
      global.setTimeout = (fn, delay = 0) => { const id = next; next += 1; timers.set(id, { at: now + Number(delay || 0), fn }); return id }
      global.clearTimeout = (id) => { timers.delete(id) }
    },
    restore() { global.setTimeout = real.setTimeout; global.clearTimeout = real.clearTimeout },
    tick(ms) {
      const end = now + ms
      for (;;) {
        const due = [...timers.entries()].filter(([, timer]) => timer.at <= end).sort((a, b) => a[1].at - b[1].at || a[0] - b[0])[0]
        if (!due) break
        timers.delete(due[0])
        now = Math.max(now, due[1].at)
        due[1].fn()
      }
      now = end
    },
    pending() { return [...timers.values()].map((timer) => timer.at - now) },
  }
}

module.exports = { fakeClock }
