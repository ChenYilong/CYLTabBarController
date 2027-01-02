// [EN] CYLPlusSymmetry.ts against docs/PlusButton-Symmetry-Cases.json, and the previous release's bar with the switch off or
//      without a PlusButton. Node 22.18+: node --test <this folder>/*.test.mjs
// [CN] 用 docs/PlusButton-Symmetry-Cases.json 检查 CYLPlusSymmetry.ts，并检查开关关闭或没有 PlusButton 时与以前版本相同。Node 22.18+。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import './cyl-ts-import.mjs';

const {
  CYL_PLUS_SLOT, CYL_MORE_SLOT, cylPlusSymmetryLayout, cylBarSlots, cylShownSelection, cylMirroredInputs, cylTabIndexes,
} = await import('../src/main/ets/CYLPlusSymmetry.ts');

const cases = JSON.parse(readFileSync(new URL('../../../../docs/PlusButton-Symmetry-Cases.json', import.meta.url), 'utf8'));

// [EN] The released cylSlots(): every tab, the PlusButton at `index ?? floor(n / 2)`. [CN] 已发布版本的 cylSlots()。
const released = (n, plus, index) => {
  const slots = cylTabIndexes(n);
  if (plus) {
    slots.splice(Math.max(0, Math.min(index ?? Math.floor(n / 2), n)), 0, CYL_PLUS_SLOT);
  }
  return slots;
};
const requested = [undefined, 0, 1, 2, 9, -1];

test('every row of the case file', () => {
  assert.ok(cases.expected.length > 0);
  for (const row of cases.expected) {
    const got = cylPlusSymmetryLayout(row.n, row.capacity);
    assert.deepStrictEqual(got, { visible: row.visible, more: row.more, plusIndex: row.plusIndex }, `c${row.capacity} n${row.n}`);
  }
});

test('the bar of a symmetric layout: More before nothing, the PlusButton in the middle', () => {
  for (let n = 0; n <= 9; n++) {
    const got = cylBarSlots(cylTabIndexes(n), true, true, 0);
    const odd = n >= 3 && n % 2 === 1;
    assert.deepStrictEqual(got.folded, odd ? [n - 2, n - 1] : [], `n ${n}`);
    assert.equal(got.slots.indexOf(CYL_MORE_SLOT), odd ? got.slots.length - 1 : -1, `n ${n}`);
    if (n >= 2) {
      assert.equal(got.slots.indexOf(CYL_PLUS_SLOT) * 2, got.slots.length - 1, `n ${n}`);
    }
  }
});

test('switch off or no PlusButton: the previous release, whatever the order says', () => {
  for (let n = 0; n <= 8; n++) {
    const order = cylTabIndexes(n).reverse();
    for (const index of requested) {
      for (const [plus, symmetric] of [[true, false], [false, true], [false, false]]) {
        const got = cylBarSlots(order, plus, symmetric, index);
        assert.deepStrictEqual(got, { slots: released(n, plus, index), folded: [] }, `n ${n} index ${index} ${plus} ${symmetric}`);
      }
    }
  }
});

test('the shown order decides which tabs have a slot, with app indexes', () => {
  const got = cylBarSlots([0, 4, 1, 2, 3], true, true, undefined);
  assert.deepStrictEqual(got.slots, [0, 4, CYL_PLUS_SLOT, 1, CYL_MORE_SLOT]);
  assert.deepStrictEqual(got.folded, [2, 3]);
});

test('More looks selected while a folded tab is selected', () => {
  assert.equal(cylShownSelection(4, [3, 4]), CYL_MORE_SLOT);
  assert.equal(cylShownSelection(1, [3, 4]), 1);
  assert.equal(cylShownSelection(CYL_PLUS_SLOT, [3, 4]), CYL_PLUS_SLOT);
});

test('width inputs are mirrored around a centered PlusButton only', () => {
  assert.deepStrictEqual(cylMirroredInputs([60, -1, 20], [0, CYL_PLUS_SLOT, 1]), [60, -1, 60]);
  assert.deepStrictEqual(cylMirroredInputs([10, 50, -1, 20, 30], [0, 1, CYL_PLUS_SLOT, 2, 3]), [30, 50, -1, 50, 30]);
  assert.deepStrictEqual(cylMirroredInputs([60, -1, 20, 10], [0, CYL_PLUS_SLOT, 1, 2]), [60, -1, 20, 10]);
  assert.deepStrictEqual(cylMirroredInputs([60, 20], [0, 1]), [60, 20]);
});

test('a row finds its tab: by its index, else by its identifier, else not at all', async () => {
  const { cylFindTab } = await import('../src/main/ets/CYLPlusSymmetry.ts');
  assert.equal(cylFindTab(['a', 'b', 'c', 'd', 'd'], 4, 'd'), 4);
  assert.equal(cylFindTab(['a', 'b', '', ''], 3, ''), 3);
  assert.equal(cylFindTab(['b', 'a'], 0, 'a'), 1);
  assert.equal(cylFindTab(['a'], 3, 'a'), 0);
  assert.equal(cylFindTab(['a', 'b'], 1, 'z'), -1);
  assert.equal(cylFindTab(['x', ''], 0, ''), -1);
});
