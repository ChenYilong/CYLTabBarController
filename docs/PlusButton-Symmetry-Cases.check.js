#!/usr/bin/env node
// [EN] Checks PlusButton-Symmetry-Cases.json against rules 0 to 3 and against the "Platform matrix", "Table" and
//      "Platform status" sections of PlusButton-Symmetry.md, and the card's constants and box positions against Tab-Card.md. No platform build.
//      Usage: node docs/PlusButton-Symmetry-Cases.check.js
'use strict';
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const cases = JSON.parse(fs.readFileSync(path.join(__dirname, 'PlusButton-Symmetry-Cases.json'), 'utf8'));
// A CRLF checkout (Windows) gives the same text. / CRLF 检出（Windows）得到相同的文本。
const readDoc = (text) => text.replaceAll('\r\n', '\n');
const doc = readDoc(fs.readFileSync(path.join(__dirname, 'PlusButton-Symmetry.md'), 'utf8'));
const CAPACITIES = [4, 5, null, 1];
const range = (from, to) => Array.from({ length: Math.max(0, to - from) }, (_, i) => from + i);
const exempt = (n, capacity) => n < 2 || (capacity !== null && capacity < 2);

function layout(n, capacity) {
  if (exempt(n, capacity)) return { visible: range(0, n), more: [], plusIndex: Math.floor(n / 2) };
  const limit = capacity === null ? n : Math.min(n, capacity);
  if (n % 2 === 0 && limit === n) return { visible: range(0, n), more: [], plusIndex: n / 2 };
  const v = limit - (limit % 2);
  return { visible: range(0, v - 1), more: range(v - 1, n), plusIndex: v / 2 };
}

// The doc's table: | N | `C` = 4 or 5 | No limit | `C` < 2 |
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

// The data rows of one section of the doc: the lines whose first cell is a `row-id`.
function rowsOf(text, heading) {
  const start = text.indexOf(`\n${heading}\n`);
  assert.ok(start >= 0, `doc heading ${heading}`);
  const body = text.slice(start + heading.length + 2).split(/\n##+ /)[0];
  return body.split('\n').filter((line) => line.startsWith('| `')).map((line) => line.split('|').slice(1, -1).map((part) => part.trim()));
}

function check(cases, doc) {
  assert.deepStrictEqual(cases.inputs.n, range(0, 9));
  assert.deepStrictEqual(cases.inputs.requestedIndex, ['absent', 'first', 'middle', 'last', 'beyond', 'negative']);
  assert.deepStrictEqual(Object.keys(cases.inputs.requestedIndexValues), cases.inputs.requestedIndex);
  assert.deepStrictEqual(cases.inputs.plusPage, [false, true]);
  assert.deepStrictEqual(cases.inputs.symmetric, [true, false, 'notImplemented']);
  assert.deepStrictEqual(Object.keys(cases.inputs), ['n', 'requestedIndex', 'requestedIndexValues', 'plusPage', 'symmetric']);

  assert.strictEqual(cases.expected.length, CAPACITIES.length * cases.inputs.n.length, 'row count');
  for (const capacity of CAPACITIES) {
    for (const n of cases.inputs.n) {
      const rows = cases.expected.filter((row) => row.capacity === capacity && row.n === n);
      assert.strictEqual(rows.length, 1, `one row for capacity ${capacity}, n ${n}`);
      const flag = exempt(n, capacity) ? { exemptFromSymmetry: true } : {};
      assert.deepStrictEqual(rows[0], { capacity, n, ...layout(n, capacity), ...flag });
      assert.deepStrictEqual(layout(n, 0), layout(n, 1), `every C below 2 is one case, n ${n}`);
      if (exempt(n, capacity)) continue;
      const { visible, more, plusIndex } = rows[0];
      assert.strictEqual(plusIndex * 2, visible.length + (more.length ? 1 : 0), `centered at ${capacity}, ${n}`);
      assert.ok(more.length === 0 || more.length >= 2, `More holds two or more at ${capacity}, ${n}`);
      assert.deepStrictEqual([...visible, ...more], range(0, n), `every tab once at ${capacity}, ${n}`);
    }
  }

  // Platform matrix, status table and "styles" hold the same rows.
  const matrix = rowsOf(doc, '### Platform matrix').map(([id, styles, page, capacity]) => [id, styles, page, capacity]);
  const plusPage = (s) => {
    if (s.plusPage === null) return 'either';
    return s.plusPage ? 'yes' : 'no';
  };
  const capacity = (s) => {
    if (s.sameAs) return `as \`${s.sameAs}-*\``;
    return s.capacity === null ? 'no limit' : String(s.capacity);
  };
  const expectedMatrix = cases.styles.map((s) => [
    `\`${s.id}\``,
    s.styles.map((name) => `\`${name}\``).join(', '),
    plusPage(s),
    capacity(s),
  ]);
  assert.deepStrictEqual(matrix, expectedMatrix, 'Platform matrix and styles');
  assert.deepStrictEqual(rowsOf(doc, '## Platform status').map((row) => row[0]),
    cases.styles.flatMap((s) => s.styles.map((name) => `\`${s.id}/${name}\``)), 'Platform status rows');

  const table = doc.split('\n## Table\n')[1].split('\n## ')[0];
  const lines = table.split('\n').filter((line) => /^\| \d+ \|/.test(line));
  assert.strictEqual(lines.length, cases.inputs.n.length, 'doc table rows');
  for (const line of lines) {
    const [n, limited, unlimited, none] = line.split('|').slice(1, -1).map((part) => part.trim());
    const of = (capacity) => cell(cases.expected.find((row) => row.capacity === capacity && row.n === Number(n)));
    assert.strictEqual(of(4), limited, `doc C=4, n ${n}`);
    assert.strictEqual(of(5), limited, `doc C=5, n ${n}`);
    assert.strictEqual(of(null), unlimited, `doc no limit, n ${n}`);
    assert.strictEqual(of(1), none, `doc C<2, n ${n}`);
  }
}

// The card's geometry, and the same numbers in docs/Tab-Card.md.
const tabCard = fs.readFileSync(path.join(__dirname, 'Tab-Card.md'), 'utf8').replaceAll('\r\n', '\n');
const docNumbers = {
  maxWidth: /\| Width \| `min\(([\d.]+),/,
  windowInset: /safe width - ([\d.]+)\)`/,
  sideMargin: /\| Side margin \| ([\d.]+) pt/,
  gap: /bottom edge ([\d.]+) pt above/,
  rowPitch: /\| Row height \| at least ([\d.]+) pt/,
  padding: /\| Padding \| ([\d.]+) pt/,
  maxRadius: /\| Corner radius \| ([\d.]+) pt/,
  topMargin: /safe top - ([\d.]+)` pt/,
  circularRadius: /only uses ([\d.]+) pt/,
};
const rowLabels = {
  iconLead: 'Icon box leading', iconSize: 'Icon box size', iconGap: 'Gap from the icon box to the title',
  titleStart: 'Title box start, row with an icon', titleStartNoIcon: 'Title box start, row without an icon',
  titleEnd: 'Title end, plain row, before the trailing border', titleEndMarked: 'Title end, row with a dot or a check mark',
  markCenter: 'Dot and check mark center, before the trailing border', dotSize: 'Dot diameter',
  titleMinMargin: 'Space above and below the title at least',
};
function checkCard({ constants: c, row, cases: rows }, doc) {
  for (const [key, label] of Object.entries(rowLabels)) {
    const found = doc.match(new RegExp(String.raw`\| ${label} \| ([\d.]+) \|`));
    assert.ok(found, `Tab-Card.md states ${key}`);
    assert.strictEqual(Number(found[1]), row[key], `Tab-Card.md ${key}`);
  }
  assert.strictEqual(row.iconLead + row.iconSize + row.iconGap, row.titleStart, 'title start');
  for (const [key, pattern] of Object.entries(docNumbers)) {
    const found = doc.match(pattern);
    assert.ok(found, `Tab-Card.md states ${key}`);
    assert.strictEqual(Number(found[1]), c[key], `Tab-Card.md ${key}`);
  }
  const heights = doc.match(/\| Height \|[^|]*?: ([\d.]+) pt for 5 rows, ([\d.]+) for 2, ([\d.]+) for 1/);
  assert.ok(heights, 'Tab-Card.md states the heights');
  [5, 2, 1].forEach((n, i) => assert.ok(Math.abs(Number(heights[i + 1]) - (2 * c.padding + n * c.rowPitch)) <= 0.1, `height ${n}`));
  assert.ok(rows.length >= 18, 'card cases');
  for (const { name, window: [width], safe: [left, right, top], anchor: [x, y, w], rows: count, frame, radius, radiusCircular, opens } of rows) {
    assert.strictEqual(opens === undefined ? true : opens, y - c.gap - c.topMargin > top, `card ${name} opens`);
    const cardWidth = Math.min(c.maxWidth, width - left - right - c.windowInset);
    const cardX = Math.min(Math.max(x + w / 2 - cardWidth / 2, left + c.sideMargin), width - right - c.sideMargin - cardWidth);
    const bottom = y - c.gap;
    const height = Math.max(0, Math.min(2 * c.padding + count * c.rowPitch, bottom - top - c.topMargin));
    const expected = [cardX, bottom - height, cardWidth, height, Math.min(c.maxRadius, height / 2), Math.min(c.circularRadius, height / 2)];
    [...frame, radius, radiusCircular].forEach((value, i) => assert.ok(Math.abs(value - expected[i]) <= 0.1, `card ${name} [${i}]`));
  }
}

checkCard(cases.card, tabCard);
for (const mutate of [
  (card) => { card.constants.rowPitch = 64; },
  (card) => { card.cases[0].frame[1] += 1; },
  (card) => { card.cases.length = 0; },
  (card) => { card.row.titleStart = 62; },
]) {
  const copy = structuredClone(cases.card);
  mutate(copy);
  assert.throws(() => checkCard(copy, tabCard), assert.AssertionError);
}
console.log(`OK: ${cases.card.cases.length} card cases match the rules and docs/Tab-Card.md`);
check(cases, doc);
check(cases, readDoc(doc.replaceAll('\n', '\r\n')));
// Self-test: one wrong capacity, one wrong row and one missing input value must each fail.
for (const mutate of [
  (c) => { c.styles[1].capacity = 5; },
  (c) => { c.expected[5].plusIndex += 1; },
  (c) => { c.inputs.symmetric.pop(); },
]) {
  const copy = structuredClone(cases);
  mutate(copy);
  assert.throws(() => check(copy, doc), assert.AssertionError);
}
console.log(`OK: ${cases.expected.length} rows and ${cases.styles.length} style rows match the rules and the doc`);
