/**
 * [EN] The value of a template attribute against the data, for the wiring helpers: `{{expression}}` is evaluated by a small reader of exactly the expressions the bar's
 *      template uses for the card and the sheet (a name of the data, a number, `true`, `false`, `null`, `!`, `&&`, `||` and parentheses), anything else in the braces
 *      throws, so a new kind of expression is noticed; text without braces is the value itself. No code is built from a string.
 * [CN] 接线辅助工具中模板属性相对于数据的取值：`{{expression}}` 由一个小型解析器计算，只支持 TabBar 模板为卡片与面板所用的那些表达式（数据中的名称、数字、`true`、`false`、`null`、
 *      `!`、`&&`、`||` 与括号），大括号中的其他内容会抛出异常，因此新种类的表达式会被发现；没有大括号的文本就是其值本身。不会从字符串构建代码。
 */
const TOKEN = /\s*(\|\||&&|[!()]|-?\d+(?:\.\d+)?|[A-Za-z_$][\w$]*)/y

function tokens(source) {
  const out = []
  TOKEN.lastIndex = 0
  while (TOKEN.lastIndex < source.length) {
    const match = TOKEN.exec(source)
    if (!match) {
      if (source.slice(TOKEN.lastIndex).trim() === '') break
      throw new Error(`template expression not supported: ${source}`)
    }
    out.push(match[1])
  }
  return out
}

function evaluate(value, data) {
  const match = /^\{\{([\s\S]*)\}\}$/.exec(String(value).trim())
  if (!match) return value
  const list = tokens(match[1])
  const constants = { true: true, false: false, null: null, undefined }
  let at = 0
  const primary = () => {
    const token = list[at++]
    if (token === '(') {
      const inner = or()
      if (list[at++] !== ')') throw new Error(`template expression not supported: ${match[1]}`)
      return inner
    }
    if (token === undefined || /^(\|\||&&|[!)])$/.test(token)) throw new Error(`template expression not supported: ${match[1]}`)
    if (/^-?\d/.test(token)) return Number(token)
    return Object.hasOwn(constants, token) ? constants[token] : data[token]
  }
  const unary = () => {
    if (list[at] !== '!') return primary()
    at += 1
    return !unary()
  }
  const and = () => {
    let left = unary()
    while (list[at] === '&&') {
      at += 1
      const right = unary()
      left = left && right
    }
    return left
  }
  function or() {
    let left = and()
    while (list[at] === '||') {
      at += 1
      const right = and()
      left = left || right
    }
    return left
  }
  const result = or()
  if (at !== list.length) throw new Error(`template expression not supported: ${match[1]}`)
  return result
}

module.exports = { evaluate }
