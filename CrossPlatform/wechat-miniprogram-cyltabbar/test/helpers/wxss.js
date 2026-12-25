/**
 * [EN] A small reader of the package's WXSS for the rule tests: the declarations of every rule whose selector list contains `selector`.
 * [CN] 规则测试用的小型 WXSS 读取器：选择器列表包含 `selector` 的每条规则的声明。
 */
const fs = require('node:fs')

function toRule(selector, body) {
  const selectors = selector.split(',').map((part) => part.trim().replace(/\s+/g, ' '))
  const declarations = {}
  body.split(';').forEach((line) => {
    const at = line.indexOf(':')
    if (at > 0) declarations[line.slice(0, at).trim()] = line.slice(at + 1).trim()
  })
  return { selectors, declarations }
}

function rules(file) {
  const css = fs.readFileSync(file, 'utf8').replace(/\/\*[\s\S]*?\*\//g, '').replace(/@import[^;]*;/g, '')
  const out = []
  // [EN] Text and braces in turn: a rule is a selector, `{`, a body without braces and `}`. Split, not matched: linear for any input.
  // [CN] 文本与花括号交替排列：一条规则是选择器、`{`、不含花括号的主体与 `}`。用切分而非匹配：对任何输入都是线性时间。
  const parts = css.split(/([{}])/)
  let i = 0
  while (i + 3 < parts.length) {
    const selector = parts[i].replace(/^@+/, '')
    const whole = Boolean(selector) && parts[i + 1] === '{' && parts[i + 3] === '}'
    if (whole) out.push(toRule(selector, parts[i + 2]))
    i += whole ? 4 : 2
  }
  return out
}

/** [EN] The merged declarations of the rules for exactly this selector. [CN] 恰好使用该选择器的规则的合并声明。 */
function declarations(file, selector) {
  return rules(file).filter((rule) => rule.selectors.includes(selector)).reduce((all, rule) => ({ ...all, ...rule.declarations }), {})
}

module.exports = { rules, declarations }
