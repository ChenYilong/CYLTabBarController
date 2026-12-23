/**
 * [EN] Loads a source file of the package (or of the example) as a real module, the way `require` does, with the globals it needs set on `globalThis` (`Component`, `Page`,
 *      `getApp`, `wx`) and with stand-ins for the modules it requires: each stand-in is planted in the require cache under the file it replaces, the file's own cache entry is
 *      removed before and after, and every global and cache entry is put back afterwards. No code is built from a string. `stubs` maps the name the file uses (`'../utils/x'`,
 *      relative to the file) to the exports to give; `globals` maps a global name to its value for the time of the load. Returns the exports of the file.
 * [CN] 把包（或示例）的源文件当作真正的模块加载，与 `require` 相同，并把它需要的全局变量（`Component`、`Page`、`getApp`、`wx`）设置在 `globalThis` 上，
 *      同时为它所 require 的模块提供替身：每个替身按被替换的文件放入 require 缓存，文件自己的缓存项在加载前后都被移除，所有全局变量与缓存项之后都会恢复。
 *      不会从字符串构建代码。`stubs` 把文件使用的名称（相对于该文件，如 `'../utils/x'`）映射到要给出的 exports；`globals` 把全局名映射到加载期间的值。返回该文件的 exports。
 */
const path = require('node:path')
const Module = require('node:module')

function loadModule(file, stubs = {}, globals = {}) {
  const dir = path.dirname(file)
  const planted = Object.entries(stubs).map(([name, exports]) => {
    const resolved = require.resolve(path.resolve(dir, name))
    const before = require.cache[resolved]
    const stand = new Module(resolved)
    stand.filename = resolved
    stand.loaded = true
    stand.exports = exports
    require.cache[resolved] = stand
    return [resolved, before]
  })
  const saved = Object.keys(globals).map((name) => [name, Object.hasOwn(globalThis, name), globalThis[name]])
  Object.assign(globalThis, globals)
  const own = require.resolve(file)
  const ownBefore = require.cache[own]
  delete require.cache[own]
  try {
    return require(own)
  } finally {
    if (ownBefore) require.cache[own] = ownBefore
    else delete require.cache[own]
    saved.forEach(([name, had, value]) => {
      if (had) globalThis[name] = value
      else delete globalThis[name]
    })
    planted.forEach(([resolved, before]) => {
      if (before) require.cache[resolved] = before
      else delete require.cache[resolved]
    })
  }
}

module.exports = { loadModule }
