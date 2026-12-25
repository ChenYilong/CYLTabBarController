#!/usr/bin/env node
// [EN] Checks Tab-Bar-Scroll-Cases.json against the reference model of the rules in docs/Tab-Bar-Scroll.md. No platform
//      build. Run: node docs/Tab-Bar-Scroll-Cases.check.js
// [CN] 用 docs/Tab-Bar-Scroll.md 中规则的参考模型检查 Tab-Bar-Scroll-Cases.json。无需构建任何平台。
'use strict';
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const cases = JSON.parse(fs.readFileSync(path.join(__dirname, 'Tab-Bar-Scroll-Cases.json'), 'utf8'));
const clamp = (v, lo, hi) => Math.min(Math.max(v, lo), hi);
const near = (a, b, what) => assert.ok(Math.abs(a - b) < 0.01, `${what}: ${a} is not ${b}`);

// Rules W1 to W4. `slots` in the order shown: a tab is its content width, the PlusButton is { plus: its own width }.
function widths(row) {
  const count = row.slots.length;
  const least = row.slots.map((slot) => (typeof slot === 'number' ? slot + row.space : Math.max(slot.plus, row.width / count / 2)));
  const sum = least.reduce((a, b) => a + b, 0);
  if (sum > row.width) return { scrolls: true, widths: least, content: sum };
  const result = least.slice();
  const open = new Set(least.keys());
  for (;;) {
    const kept = least.reduce((a, b, i) => (open.has(i) ? a : a + b), 0);
    const share = (row.width - kept) / open.size;
    const wide = [...open].filter((i) => least[i] > share);
    if (!wide.length) { open.forEach((i) => { result[i] = share; }); break; }
    wide.forEach((i) => open.delete(i));
  }
  return { scrolls: false, widths: result, content: row.width };
}

// Rule S1. The distance from the leading edge, the same in both directions.
function offset(row, slot) {
  const w = widths(row);
  const lead = w.widths.slice(0, slot).reduce((a, b) => a + b, 0);
  return clamp(lead + w.widths[slot] / 2 - row.width / 2, 0, w.content - row.width);
}

// Rule S2. The left edge of a slot in the visible row, after scrolling by `scrolled` from the leading edge.
function left(row, slot, scrolled) {
  const w = widths(row);
  const lead = w.widths.slice(0, slot).reduce((a, b) => a + b, 0) - scrolled;
  return row.rightToLeft ? row.width - lead - w.widths[slot] : lead;
}

// Rules P1 to P5. `order` as shown, folded tabs after the last visible one; "+" is the PlusButton.
function next(swipe) {
  const has = (list, id) => (list || []).includes(id);
  const stop = (id) => !has(swipe.disabled, id) && (id !== '+' || swipe.plusHasPage === true);
  const step = swipe.towards === 'next' ? 1 : -1;
  for (let i = swipe.order.indexOf(swipe.from) + step; i >= 0 && i < swipe.order.length; i += step) {
    const id = swipe.order[i];
    if (!stop(id)) continue;
    if (has(swipe.login, id)) return { tab: null, login: id };
    if (id === '+' || !has(swipe.refused, id)) return { tab: id, login: null };
  }
  return { tab: null, login: null };
}

const rows = new Map(cases.rows.map((row) => [row.name, row]));
assert.strictEqual(rows.size, cases.rows.length, 'row names repeat');
for (const row of cases.rows) {
  const got = widths(row);
  assert.strictEqual(got.scrolls, row.expected.scrolls, row.name);
  assert.strictEqual(got.widths.length, row.expected.widths.length, row.name);
  got.widths.forEach((w, i) => near(w, row.expected.widths[i], `${row.name} slot ${i}`));
  near(got.content, row.expected.content, `${row.name} content`);
}
for (const item of cases.offsets) {
  const row = { ...rows.get(item.row), rightToLeft: item.rightToLeft === true };
  const got = offset(row, item.selected);
  near(got, item.expected.scrolled, `${item.row} selected ${item.selected}`);
  near(left(row, item.selected, got), item.expected.left, `${item.row} left of ${item.selected}`);
}
for (const swipe of cases.swipes) assert.deepStrictEqual(next(swipe), { tab: swipe.expected, login: swipe.expectedLogin || null }, JSON.stringify(swipe));
if (require.main === module) console.log(`${cases.rows.length} rows, ${cases.offsets.length} offsets, ${cases.swipes.length} swipes: all right`);
module.exports = { widths, offset, left, next };
