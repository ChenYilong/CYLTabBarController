#!/usr/bin/env node
// [EN] Checks PlusButton-Symmetry-Cases.json against rules 1 to 3 and against the "Table" section of
//      PlusButton-Symmetry.md. No platform build. Usage: node docs/PlusButton-Symmetry-Cases.check.js
// [CN] 按规则 1 至 3 以及 PlusButton-Symmetry.md 的 “Table” 小节检查 PlusButton-Symmetry-Cases.json，无需构建任何平台。
'use strict';
const assert = require('assert');
const fs = require('fs');
const path = require('path');

const cases = JSON.parse(fs.readFileSync(path.join(__dirname, 'PlusButton-Symmetry-Cases.json'), 'utf8'));
const doc = fs.readFileSync(path.join(__dirname, 'PlusButton-Symmetry.md'), 'utf8');
const CAPACITIES = [4, 5, null];
const range = (from, to) => Array.from({ length: Math.max(0, to - from) }, (_, i) => from + i);

function layout(n, capacity) {
  if (n < 2) return { visible: range(0, n), more: [], plusIndex: Math.floor(n / 2) };
  const limit = capacity === null ? n : Math.min(n, capacity);
  if (n % 2 === 0 && limit === n) return { visible: range(0, n), more: [], plusIndex: n / 2 };
  const v = limit - (limit % 2);
  return { visible: range(0, v - 1), more: range(v - 1, n), plusIndex: v / 2 };
}

assert.deepStrictEqual(cases.inputs.n, range(0, 9));
assert.strictEqual(cases.expected.length, CAPACITIES.length * cases.inputs.n.length, 'row count');
for (const capacity of CAPACITIES) {
  for (const n of cases.inputs.n) {
    const rows = cases.expected.filter((row) => row.capacity === capacity && row.n === n);
    assert.strictEqual(rows.length, 1, `one row for capacity ${capacity}, n ${n}`);
    assert.deepStrictEqual(rows[0], { capacity, n, ...layout(n, capacity) });
    if (n < 2) continue;
    const { visible, more, plusIndex } = rows[0];
    assert.strictEqual(plusIndex * 2, visible.length + (more.length ? 1 : 0), `centred at ${capacity}, ${n}`);
    assert.ok(more.length === 0 || more.length >= 2, `More holds two or more at ${capacity}, ${n}`);
    assert.deepStrictEqual([...visible, ...more], range(0, n), `every tab once at ${capacity}, ${n}`);
  }
}
for (const style of cases.styles) {
  assert.ok(CAPACITIES.includes(style.capacity), `capacity of ${style.platform} ${style.style}`);
}

// The doc's table: | N | `C` = 4 or 5 | No limit |
function cell(row) {
  const names = row.visible.map((i) => `t${i}`);
  if (row.more.length) {
    const first = row.more[0];
    const last = row.more[row.more.length - 1];
    names.push(row.more.length === 2 ? `More(t${first},t${last})` : `More(t${first}..t${last})`);
  }
  names.splice(row.plusIndex, 0, '+');
  return names.join(' ');
}
const table = doc.split('\n## Table\n')[1].split('\n## ')[0];
const lines = table.split('\n').filter((line) => /^\| \d+ \|/.test(line));
assert.strictEqual(lines.length, cases.inputs.n.length, 'doc table rows');
for (const line of lines) {
  const [n, limited, unlimited] = line.split('|').slice(1, -1).map((part) => part.trim());
  const of = (capacity) => cell(cases.expected.find((row) => row.capacity === capacity && row.n === Number(n)));
  assert.strictEqual(of(4), limited, `doc C=4, n ${n}`);
  assert.strictEqual(of(5), limited, `doc C=5, n ${n}`);
  assert.strictEqual(of(null), unlimited, `doc no limit, n ${n}`);
}
console.log(`OK: ${cases.expected.length} rows match the rules and the doc table`);
