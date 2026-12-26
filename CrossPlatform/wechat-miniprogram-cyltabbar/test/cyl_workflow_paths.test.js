/**
 * [EN] The workflow starts for every folder outside the Mini Program packages whose files the tests read.
 * [CN] 凡是测试读取了小程序包之外某目录的文件，工作流都会因该目录的改动而启动。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const WORKFLOW = path.join(__dirname, '..', '..', '..', '.github', 'workflows', 'wechat-miniprogram.yml')
// [EN] The documents, the shared fixtures and the sample animation the tests read, and the engine packages the fit test reads. [CN] 测试读取的文档、共享样本、示例动画，以及 fit 测试读取的引擎包。
const READ_BY_TESTS = [
  'docs/**',
  'CrossPlatform/animated-item-fixtures/**',
  'CrossPlatform/pag-miniprogram/**',
  'CrossPlatform/svga-miniprogram/**',
  'Example/Classes/Other/LottieResources/**',
]

const filters = () => {
  const lines = fs.readFileSync(WORKFLOW, 'utf8').split(/\r?\n/)
  const lists = []
  lines.forEach((line, i) => {
    if (!/^ {4}paths:\s*$/.test(line)) return
    const list = []
    for (let j = i + 1; /^ {6}- /.test(lines[j]); j += 1) list.push(lines[j].trim().slice(2).replace(/^"|"$/g, ''))
    lists.push(list)
  })
  return lists
}

test('pull_request and push both list what the tests read', () => {
  const lists = filters()
  assert.equal(lists.length, 2)
  lists.forEach((list) => READ_BY_TESTS.forEach((entry) => assert.ok(list.includes(entry), `${entry} is missing`)))
})
