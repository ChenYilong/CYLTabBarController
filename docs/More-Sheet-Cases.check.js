#!/usr/bin/env node
// [EN] Checks More-Sheet-Cases.json against the reference model of the order rules (docs/More-Sheet.md, "Order model") and
//      against the layout table of PlusButton-Symmetry-Cases.json. No platform build. Run: node docs/More-Sheet-Cases.check.js
'use strict';
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const read = (name) => JSON.parse(fs.readFileSync(path.join(__dirname, name), 'utf8'));
const cases = read('More-Sheet-Cases.json');
const symmetry = read('PlusButton-Symmetry-Cases.json');

const clamp = (v, lo, hi) => Math.min(Math.max(v, lo), hi);
const range = (a, b) => Array.from({ length: Math.max(0, b - a) }, (_, i) => a + i);

// The layout rule of PlusButton-Symmetry-Cases.json (rules 0 to 3).
function layout(n, capacity) {
  if (n < 2 || (capacity !== null && capacity < 2)) return { visible: range(0, n), more: [] };
  const limit = capacity === null ? n : Math.min(n, capacity);
  if (n % 2 === 0 && limit === n) return { visible: range(0, n), more: [] };
  const v = limit - (limit % 2);
  return { visible: range(0, v - 1), more: range(v - 1, n) };
}
const slotsFor = (n, capacity) => { const l = layout(n, capacity); return { slots: l.visible.length, hasMore: l.more.length > 0, folded: l.more.length }; };
const effectiveLocked = (locked, slots, n) => clamp(locked, 0, Math.min(Math.max(slots, 0), n));
const parse = (raw) => { try { return JSON.parse(raw); } catch (e) { return null; } };

function decode(saved, current, locked) {
  const result = current.slice(0, clamp(locked, 0, current.length));
  const seen = new Set(result);
  const known = new Set(current);
  if (Array.isArray(saved)) {
    for (const id of saved) if (typeof id === 'string' && known.has(id) && !seen.has(id)) { result.push(id); seen.add(id); }
  }
  for (const id of current) if (!seen.has(id)) { result.push(id); seen.add(id); }
  return result;
}

function rows(order, slots, locked) {
  const n = order.length; const s = clamp(slots, 0, n); const l = clamp(locked, 0, s);
  const out = [];
  for (let i = 0; i < n; i++) {
    if (i === s && s < n) out.push('split');
    let kind = i < s ? 'bar' : 'folded';
    if (i < l) kind = 'locked';
    out.push(`${kind}:${order[i]}`);
  }
  return out;
}

function move(order, from, to, slots, locked) {
  const n = order.length; const s = clamp(slots, 0, n); const l = clamp(locked, 0, s); const split = s < n;
  const length = n + (split ? 1 : 0);
  if (![from, to].every((p) => Number.isInteger(p) && p >= 0 && p < length)) return null;
  if (split && (from === s || to === s)) return null;
  const at = (p) => (split && p > s ? p - 1 : p);
  const f = at(from); const t = Math.max(at(to), l);
  if (f < l) return null;
  const next = order.slice();
  next.splice(t, 0, next.splice(f, 1)[0]);
  return next;
}

function moveStep(order, index, delta, locked) {
  const l = clamp(locked, 0, order.length); const t = index + delta;
  if (!Number.isInteger(index) || index < l || index >= order.length || Math.abs(delta) !== 1 || t < l || t >= order.length) return null;
  const next = order.slice();
  [next[index], next[t]] = [next[t], next[index]];
  return next;
}

const eligible = (current) => current.every((id) => typeof id === 'string' && id.length > 0) && new Set(current).size === current.length;

function moveNative(order, from, to, slots, locked) {
  const s = clamp(slots, 0, order.length);
  let at = to;
  if (s < order.length && to === s && from !== s) at = from < s ? s + 1 : s - 1;
  return move(order, from, at, slots, locked);
}

function target(heights, splitIndex, locked, from, top) {
  let y = 0; let best = from;
  const mids = heights.map((h) => { const mid = y + h / 2; y += h; return mid; });
  heights.forEach((h, i) => {
    if (i === from || i === splitIndex || i < locked) return;
    if (i < from && top < mids[i]) best = Math.min(best, i);
    if (i > from && top + heights[from] > mids[i]) best = Math.max(best, i);
  });
  return best;
}

const isDefault = (order, current) => order.length === current.length && order.every((id, i) => id === current[i]);
const isFolded = (order, id, slots) => order.indexOf(id) >= clamp(slots, 0, order.length) && order.includes(id);

function moreBadge(order, slots, badges) {
  let sum = 0; let dot = false; let any = false;
  for (const id of order.slice(clamp(slots, 0, order.length))) {
    const b = badges[id];
    if (b === undefined || b === null) continue;
    if (/^\d+$/.test(b)) { const count = Number.parseInt(b, 10); if (count > 0) { sum += count; any = true; } } else { dot = true; any = true; }
  }
  if (!any) return { kind: 'none' };
  return dot ? { kind: 'dot' } : { kind: 'number', value: sum };
}

function check(cases) {
  let count = 0;
  const same = (id, got, want) => { assert.deepStrictEqual(got, want, id); count++; };
  cases.slotsFor.forEach((t) => t.slotsByN.forEach((slots, n) => {
    const got = slotsFor(n, t.capacity);
    same(`slotsFor c${t.capacity} n${n}`, [got.slots, got.hasMore], [slots, t.hasMoreByN[n]]);
  }));
  cases.effectiveLocked.forEach((c) => same(c.id, effectiveLocked(c.locked, c.slots, c.n), c.expected));
  cases.eligible.forEach((c) => same(c.id, eligible(c.current), c.expected));
  cases.decode.forEach((c) => same(c.id, decode(c.saved, c.current, c.locked), c.expected));
  cases.decodeRaw.forEach((c) => same(c.id, decode(c.raw === null ? null : parse(c.raw), c.current, c.locked), c.expected));
  cases.rows.forEach((c) => same(c.id, rows(c.order, c.slots, c.locked), c.expected));
  cases.move.forEach((c) => same(c.id, move(c.order, c.from, c.to, c.slots, c.locked), c.expected));
  cases.moveStep.forEach((c) => same(c.id, moveStep(c.order, c.index, c.delta, c.locked), c.expected));
  cases.isDefault.forEach((c) => same(c.id, isDefault(c.order, c.current), c.expected));
  cases.reset.forEach((c) => {
    same(`${c.id} before`, !isDefault(c.order, c.current), c.showsResetBefore);
    same(`${c.id} reset`, decode(null, c.current, c.locked), c.expected);
    same(`${c.id} after`, !isDefault(c.expected, c.current), c.showsResetAfter);
  });
  cases.isFolded.forEach((c) => same(c.id, isFolded(c.order, c.tab, c.slots), c.expected));
  cases.moreBadge.forEach((c) => same(c.id, moreBadge(c.order, c.slots, c.badges), c.expected));
  cases.moveNative.forEach((c) => same(c.id, moveNative(c.order, c.from, c.to, c.slots, c.locked), c.expected));
  cases.target.forEach((c) => {
    const to = target(c.heights, c.splitIndex, c.locked, c.from, c.top);
    same(c.id, to, c.expected);
    same(`${c.id} order`, move(c.order, c.from, to, c.slots, c.locked), c.expectedOrder);
  });
  cases.stories.forEach((s) => {
    let current = s.current; let order = null;
    s.steps.forEach((step, i) => {
      const id = `${s.id}.${i + 1} ${step.op}`;
      if (step.op === 'decode') order = decode(step.saved, current, s.locked);
      else if (step.op === 'move') order = move(order, step.from, step.to, s.slots, s.locked);
      else if (step.op === 'tabSet') { current = step.current; order = decode(order, current, s.locked); }
      else if (step.op === 'reset') order = current.slice();
      const got = { rows: () => rows(order, s.slots, s.locked), isDefault: () => isDefault(order, current), isFolded: () => isFolded(order, s.selected, s.slots) }[step.op];
      same(id, got ? got() : order, step.expected);
    });
  });
  // The layout table: every row of the other file agrees, and the default order puts the divider on the slot count.
  symmetry.expected.forEach((r) => {
    const got = slotsFor(r.n, r.capacity);
    same(`table c${r.capacity} n${r.n}`, [got.slots, got.folded], [r.visible.length, r.more.length]);
    if (r.more.length === 0) return;
    const list = rows(range(0, r.n).map((i) => `t${i}`), got.slots, 1);
    same(`divider c${r.capacity} n${r.n}`, [list.indexOf('split'), list.filter((x) => x.startsWith('folded')).length], [got.slots, r.more.length]);
  });
  return count;
}

console.log(`More-Sheet-Cases: ${check(cases)} checks passed`);
