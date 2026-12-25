// [EN] CYLTabCard.ts against the "card" cases of docs/PlusButton-Symmetry-Cases.json. Node 22.18+: node --test <this folder>/*.test.mjs
// [CN] 用 docs/PlusButton-Symmetry-Cases.json 的 "card" 用例检查 CYLTabCard.ts。Node 22.18+。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import './cyl-ts-import.mjs';

const card = await import('../src/main/ets/CYLTabCard.ts');
const shared = JSON.parse(readFileSync(new URL('../../../../docs/PlusButton-Symmetry-Cases.json', import.meta.url), 'utf8')).card;

test('the constants of the case file', () => {
  const c = shared.constants;
  assert.deepStrictEqual([card.CYL_CARD_MAX_WIDTH, card.CYL_CARD_WINDOW_INSET, card.CYL_CARD_SIDE_MARGIN, card.CYL_CARD_GAP,
    card.CYL_CARD_ROW_HEIGHT, card.CYL_CARD_PADDING, card.CYL_CARD_MAX_RADIUS, card.CYL_CARD_TOP_MARGIN],
  [c.maxWidth, c.windowInset, c.sideMargin, c.gap, c.rowPitch, c.padding, c.circularRadius, c.topMargin]);
});

test('every card case', () => {
  assert.ok(shared.cases.length >= 18);
  for (const row of shared.cases) {
    const [width] = row.window;
    const [safeLeft, safeRight, safeTop] = row.safe;
    const [x, y, w] = row.anchor;
    const got = card.cylCardFrame({ width, safeLeft, safeRight, safeTop }, { x, y, width: w }, row.rows, card.CYL_CARD_ROW_HEIGHT);
    if (row.opens === false) {
      assert.equal(got, undefined, row.name);
      continue;
    }
    [got.x, got.y, got.width, got.height].forEach((value, i) =>
      assert.ok(Math.abs(value - row.frame[i]) <= 0.1, `${row.name} [${i}] ${value} != ${row.frame[i]}`));
    assert.ok(Math.abs(got.radius - row.radiusCircular) <= 0.1, row.name);
  }
});

test('rows grow with large text; a card too tall scrolls; no rows, no card', () => {
  assert.equal(card.cylCardRowHeight(28), 63.3);
  assert.equal(card.cylCardRowHeight(60), 76);
  const space = { width: 390, safeLeft: 0, safeRight: 0, safeTop: 47 };
  const anchor = { x: 312, y: 776, width: 78 };
  assert.equal(card.cylCardFrame(space, anchor, 0, 63.3), undefined);
  assert.equal(card.cylCardFrame(space, anchor, 40, 63.3).scrolls, true);
  assert.equal(card.cylCardFrame(space, anchor, 2, 63.3).scrolls, false);
  assert.equal(card.cylCardFrame(space, anchor, 2, 63.3).fromRight, true);
  assert.equal(card.cylCardFrame(space, { x: 0, y: 776, width: 78 }, 2, 63.3).fromRight, false);
});

test('the room: on each side the larger of the system bars and the cutout', () => {
  assert.deepStrictEqual(card.cylCardSpace(800, { left: 0, right: 30, top: 24 }, { left: 47, right: 0, top: 0 }),
    { width: 800, safeLeft: 47, safeRight: 30, safeTop: 24 });
});

test('the veil covers everything but the bar and the raised button', () => {
  const holes = [{ x: 0, y: 800, width: 400, height: 10000 }, { x: 160, y: 787, width: 80, height: 13 }];
  const rects = card.cylVeilRects(400, 900, holes);
  const covered = (x, y) => rects.filter((r) => x >= r.x && x < r.x + r.width && y >= r.y && y < r.y + r.height).length;
  for (const [x, y, want] of [[10, 10, 1], [10, 799, 1], [200, 786, 1], [200, 790, 0], [10, 790, 1], [390, 790, 1], [10, 850, 0], [200, 899, 0]]) {
    assert.equal(covered(x, y), want, `${x},${y}`);
  }
  const glass = card.cylVeilRects(400, 900, [{ x: 21, y: 800, width: 358, height: 61 }]);
  assert.equal(glass.reduce((sum, r) => sum + r.width * r.height, 0), 400 * 900 - 358 * 61);
});
