/**
 * [EN] A small reader of the package's WXSS for the rule tests: the declarations of every rule whose selector list contains `selector`.
 * [CN] 规则测试用的小型 WXSS 读取器：选择器列表包含 `selector` 的每条规则的声明。
 */
const fs = require('node:fs')

function rules(file) {
  const css = fs.readFileSync(file, 'utf8').replace(/\/\*[\s\S]*?\*\//g, '').replace(/@import[^;]*;/g, '')
  const out = []
  const pattern = /([^{}@][^{}]*)\{([^{}]*)\}/g
  let match
  while ((match = pattern.exec(css))) {
    const selectors = match[1].split(',').map((part) => part.trim().replace(/\s+/g, ' '))
    const declarations = {}
    match[2].split(';').forEach((line) => {
      const at = line.indexOf(':')
      if (at > 0) declarations[line.slice(0, at).trim()] = line.slice(at + 1).trim()
    })
    out.push({ selectors, declarations })
  }
  return out
}

/** [EN] The merged declarations of the rules for exactly this selector. [CN] 恰好使用该选择器的规则的合并声明。 */
function declarations(file, selector) {
  return rules(file).filter((rule) => rule.selectors.includes(selector)).reduce((all, rule) => ({ ...all, ...rule.declarations }), {})
}

module.exports = { rules, declarations }
