// [EN] Unit tests of CYLGlassRelease: a lifted finger selects the tab under the lens, a cancelled touch or pan does not, and neither does the plus
//      slot, the selected tab or a disabled tab. Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLGlassRelease 的单元测试：手指抬起时选中镜片下的 Tab；被取消的触摸或拖动不选中；加号槽位、已选中的 Tab、不可用的 Tab 也不选中。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { cylGlassReleaseTab } = await import('../src/main/ets/CYLGlassRelease.ts');

test('a lifted finger over another enabled tab selects it', () => {
  assert.equal(cylGlassReleaseTab(false, 3, 0, true), 3);
});

test('a lifted finger over the selected tab, the plus slot or a disabled tab selects nothing', () => {
  assert.equal(cylGlassReleaseTab(false, 0, 0, true), -1);
  assert.equal(cylGlassReleaseTab(false, -1, 0, true), -1);
  assert.equal(cylGlassReleaseTab(false, 3, 0, false), -1);
});

test('a cancelled touch or pan selects nothing, whatever slot is under the lens', () => {
  assert.equal(cylGlassReleaseTab(true, 3, 0, true), -1);
  assert.equal(cylGlassReleaseTab(true, 1, 2, true), -1);
});
