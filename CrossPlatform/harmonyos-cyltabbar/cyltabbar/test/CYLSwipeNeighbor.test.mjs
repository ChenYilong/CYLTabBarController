// [EN] Unit tests of CYLSwipeNeighbor: from the plus page the neighbours are those of the plus button's slot.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLSwipeNeighbor 的单元测试：在加号页面时按加号按钮的槽位取相邻 Tab。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import './cyl-ts-import.mjs';

const { cylSwipeFrom } = await import('../src/main/ets/CYLSwipeNeighbor.ts');

// [EN] The neighbour as the controller computes it, four tabs, none disabled. [CN] 按控制器的方式计算相邻 Tab：4 个 Tab，均可用。
const neighbor = (selectedIndex, step, plusSlot) => (((cylSwipeFrom(selectedIndex, step, plusSlot) + step) % 4) + 4) % 4;

test('from the plus page in the middle the swipe goes to the tabs beside the plus button', () => {
  assert.equal(neighbor(-1, 1, 2), 2);
  assert.equal(neighbor(-1, -1, 2), 1);
});

test('from a plus button in the first slot the next tab is tab 0, and the previous one wraps to the last', () => {
  assert.equal(neighbor(-1, 1, 0), 0);
  assert.equal(neighbor(-1, -1, 0), 3);
});

test('from a plus button in the last slot the next tab wraps to tab 0', () => {
  assert.equal(neighbor(-1, 1, 4), 0);
  assert.equal(neighbor(-1, -1, 4), 3);
});

test('a selected tab is the start, and without a plus slot the start is tab 0', () => {
  assert.equal(cylSwipeFrom(1, 1, 2), 1);
  assert.equal(cylSwipeFrom(1, -1, 2), 1);
  assert.equal(cylSwipeFrom(-1, 1, -1), 0);
});

test('source text: the controller starts the step from the plus slot', () => {
  const controller = readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8');
  assert.match(controller, /cylSwipeFrom\(this\.selectedIndex, step, this\.cylSlots\(\)\.findIndex\(\(slot: CYLSlot\) => slot\.tabIndex === CYLPlusButtonPageIndex\)\)/);
});
