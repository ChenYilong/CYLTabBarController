/**
 * [EN] The tab order model of the More sheet (docs/More-Sheet.md, "Order model"): every group of the shared case file
 *      docs/More-Sheet-Cases.json runs through `src/cyl-utils/cyl_more_sheet_order.js` and the total of checks is the one that
 *      `node docs/More-Sheet-Cases.check.js` reports (262). The case file is shared by every platform and is not edited here.
 *      UNVERIFIED on a device: the model is pure logic; the sheet component (src/cyl-more-sheet) uses it. Run: `npm test`.
 * [CN] 「更多」面板的 Tab 顺序模型（docs/More-Sheet.md「Order model」）：共享用例文件 docs/More-Sheet-Cases.json 的每一组都经
 *      `src/cyl-utils/cyl_more_sheet_order.js` 运行，检查总数与 `node docs/More-Sheet-Cases.check.js` 报告的一致（262）。
 *      用例文件由各平台共享，这里不修改。尚未在真机上验证：模型只是纯逻辑，面板组件（src/cyl-more-sheet）使用它。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const { spawnSync } = require('node:child_process')

const model = require('../src/cyl-utils/cyl_more_sheet_order')

const DOCS = path.join(__dirname, '..', '..', '..', 'docs')
const cases = JSON.parse(fs.readFileSync(path.join(DOCS, 'More-Sheet-Cases.json'), 'utf8'))
const symmetry = JSON.parse(fs.readFileSync(path.join(DOCS, 'PlusButton-Symmetry-Cases.json'), 'utf8'))

// [EN] The checks counted the way the case checker counts them: one per expected value. [CN] 与用例检查脚本相同的计数方式：每个期望值一次。
const checked = {}
const same = (group, id, got, want) => {
  assert.deepStrictEqual(got, want, id)
  checked[group] = (checked[group] || 0) + 1
}
const range = (a, b) => Array.from({ length: Math.max(0, b - a) }, (_, i) => a + i)

test('slotsFor: the slot count and whether More exists, for every capacity and tab count', () => {
  cases.slotsFor.forEach((t) => t.slotsByN.forEach((slots, n) => {
    const got = model.slotsFor(n, t.capacity)
    same('slotsFor', `c${t.capacity} n${n}`, [got.slots, got.hasMore], [slots, t.hasMoreByN[n]])
  }))
})

test('effectiveLocked, eligible', () => {
  cases.effectiveLocked.forEach((c) => same('effectiveLocked', c.id, model.effectiveLocked(c.locked, c.slots, c.n), c.expected))
  cases.eligible.forEach((c) => same('eligible', c.id, model.eligible(c.current), c.expected))
})

// [EN] Plain assertions outside the counted helper (the total stays 262): identifiers are compared as they are, a missing one is not
//      an identifier, and a target position beyond the end is refused. [CN] 计数辅助函数之外的普通断言（总数仍为 262）：标识符按原样比较，
//      缺失的标识符不算标识符，超出末尾的目标位置被拒绝。
test('eligible is case-sensitive and refuses a missing identifier; move refuses a position beyond the end', () => {
  assert.equal(model.eligible(['home', 'Home']), true)
  assert.equal(model.eligible(['A', undefined]), false)
  assert.equal(model.move(['A', 'B', 'C', 'D', 'E', 'F'], 1, 7, 3, 0), null)
})

test('decode, decodeRaw: never throws, drops unknown and repeated entries, keeps the locked tabs first', () => {
  cases.decode.forEach((c) => same('decode', c.id, model.decode(c.saved, c.current, c.locked), c.expected))
  cases.decodeRaw.forEach((c) => same('decodeRaw', c.id, model.decodeRaw(c.raw, c.current, c.locked), c.expected))
})

test('rows, move, moveStep, moveNative', () => {
  cases.rows.forEach((c) => same('rows', c.id, model.rows(c.order, c.slots, c.locked), c.expected))
  cases.move.forEach((c) => same('move', c.id, model.move(c.order, c.from, c.to, c.slots, c.locked), c.expected))
  cases.moveStep.forEach((c) => same('moveStep', c.id, model.moveStep(c.order, c.index, c.delta, c.locked), c.expected))
  cases.moveNative.forEach((c) => same('moveNative', c.id, model.moveNative(c.order, c.from, c.to, c.slots, c.locked), c.expected))
})

test('isDefault, reset, isFolded, moreBadge', () => {
  cases.isDefault.forEach((c) => same('isDefault', c.id, model.isDefault(c.order, c.current), c.expected))
  cases.reset.forEach((c) => {
    same('reset', `${c.id} before`, !model.isDefault(c.order, c.current), c.showsResetBefore)
    same('reset', `${c.id} reset`, model.reset(c.current, c.locked), c.expected)
    same('reset', `${c.id} after`, !model.isDefault(c.expected, c.current), c.showsResetAfter)
  })
  cases.isFolded.forEach((c) => same('isFolded', c.id, model.isFolded(c.order, c.tab, c.slots), c.expected))
  cases.moreBadge.forEach((c) => same('moreBadge', c.id, model.moreBadge(c.order, c.slots, c.badges), c.expected))
})

test('target: the row a dragged row takes, and the order that follows from it', () => {
  cases.target.forEach((c) => {
    const to = model.target(c.heights, c.splitIndex, c.locked, c.from, c.top)
    same('target', c.id, to, c.expected)
    same('target', `${c.id} order`, model.move(c.order, c.from, to, c.slots, c.locked), c.expectedOrder)
  })
})

test('stories: a whole use of the sheet, step by step', () => {
  cases.stories.forEach((s) => {
    let current = s.current
    let order = null
    s.steps.forEach((step, i) => {
      const id = `${s.id}.${i + 1} ${step.op}`
      if (step.op === 'decode') order = model.decode(step.saved, current, s.locked)
      else if (step.op === 'move') order = model.move(order, step.from, step.to, s.slots, s.locked)
      else if (step.op === 'tabSet') { current = step.current; order = model.decode(order, current, s.locked) }
      else if (step.op === 'reset') order = model.reset(current, s.locked)
      const read = {
        rows: () => model.rows(order, s.slots, s.locked),
        isDefault: () => model.isDefault(order, current),
        isFolded: () => model.isFolded(order, s.selected, s.slots)
      }[step.op]
      same('stories', id, read ? read() : order, step.expected)
    })
  })
})

test('the layout table of the symmetry cases agrees with slotsFor, and the default order puts the divider on the slot count', () => {
  symmetry.expected.forEach((r) => {
    const got = model.slotsFor(r.n, r.capacity)
    same('table', `c${r.capacity} n${r.n}`, [got.slots, got.folded], [r.visible.length, r.more.length])
    if (r.more.length === 0) return
    const list = model.rows(range(0, r.n).map((i) => `t${i}`), got.slots, 1)
    same('table', `divider c${r.capacity} n${r.n}`, [list.indexOf('split'), list.filter((x) => x.startsWith('folded')).length], [got.slots, r.more.length])
  })
})

test('the total of checks is the total of the shared checker (262)', () => {
  const total = Object.values(checked).reduce((a, b) => a + b, 0)
  const run = spawnSync(process.execPath, [path.join(DOCS, 'More-Sheet-Cases.check.js')], { encoding: 'utf8' })
  assert.equal(run.status, 0, run.stderr)
  const reported = Number(/(\d+) checks passed/.exec(run.stdout)[1])
  assert.equal(reported, 262)
  assert.equal(total, reported, `groups run: ${JSON.stringify(checked)}`)
  // [EN] Every group of the case file ran, and none that ran is missing from it. [CN] 用例文件的每一组都运行了，运行过的组也都在用例文件中。
  const groups = Object.keys(cases).filter((name) => Array.isArray(cases[name]) && name !== 'howToRead').sort()
  assert.deepEqual(Object.keys(checked).filter((name) => name !== 'table').sort(), groups)
})

test('a folded tab whose identifier is a name of Object.prototype counts as badged only when it has a badge', () => {
  assert.deepEqual(model.moreBadge(['A', 'constructor', 'toString'], 1, {}), { kind: 'none' })
  assert.deepEqual(model.moreBadge(['A', 'constructor'], 1, { constructor: '3' }), { kind: 'number', value: 3 })
})

