/**
 * [EN] What the Mini Program changes also for a bar with symmetry false or without a PlusButton is named under "What changes for
 *      existing apps", with the values of the code.
 * [CN] 小程序对关闭对称或没有 PlusButton 的 TabBar 同样带来的改变，写在「What changes for existing apps」中，数值与代码一致。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

const doc = fs.readFileSync(path.join(__dirname, '..', '..', '..', 'docs', 'PlusButton-Symmetry.md'), 'utf8')
const source = fs.readFileSync(path.join(__dirname, '..', 'src', 'cyl-tab-bar', 'index.js'), 'utf8')
const section = /\n## What changes for existing apps\r?\n([\s\S]*?)\n## /.exec(doc)[1]
const bullet = section.split(/\r?\n- /).find((item) => item.startsWith('**Mini Program, every bar')) || ''
const recovery = fs.readFileSync(path.join(__dirname, '..', 'src', 'cyl-utils', 'cyl_tap_recovery.js'), 'utf8')
const value = (name, text = source) => new RegExp(`const ${name} = (\\d+)`).exec(text)[1]

test('the changes that do not depend on the symmetry are listed', () => {
  const text = bullet.replace(/\s+/g, ' ')
  assert.match(text, /symmetry false and without a PlusButton/)
  assert.match(text, /title is one line that ends in an ellipsis/)
  assert.ok(text.includes(`less than ${value('CYL_MOVE_PX')} px`), 'the slide a long press allows')
  assert.ok(text.includes(`at least ${value('HOLD_MS', recovery)} ms`), 'the hold that acts as a tap')
})
