// [EN] Runs `cylOnSelectRequest` of the controller (types removed): a select request by index or by identifier selects an enabled tab only. The device case is in LiquidGlassSwitch.test.ets, by identifier. Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] 运行控制器的 `cylOnSelectRequest`（去掉类型）：按索引或标识符的选中请求只选中可用的 Tab。设备用例在 LiquidGlassSwitch.test.ets 中，按标识符请求。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { controllerClass } from './cyl-source.mjs';

const Controller = controllerClass(['cylOnSelectRequest(): void {', 'private cylTabEnabled(index: number): boolean {'], { CYLPlusButtonPageIndex: -1 });

// [EN] The tabs that a request selects; tab 1 is disabled. [CN] 请求所选中的 Tab；Tab 1 不可用。
function selected(request) {
  const controller = new Controller();
  const taps = [];
  Object.assign(controller, {
    selectRequest: `${request}#1`, plusButton: undefined, cylSelect: (index) => taps.push(index),
    tabBarItemsAttributes: [{ identifier: 'home' }, { identifier: 'same', enabled: false }, { identifier: 'message', enabled: true }],
  });
  controller.cylOnSelectRequest();
  return taps;
}

test('a request by index selects an enabled tab, and neither a disabled one nor one that does not exist', () => {
  assert.deepEqual(selected('0'), [0]);
  assert.deepEqual(selected('2'), [2]);
  assert.deepEqual(selected('1'), []);
  assert.deepEqual(selected('3'), []);
  assert.deepEqual(selected('-1'), []);
});

test('a request by identifier selects an enabled tab, and neither a disabled one nor an unknown one', () => {
  assert.deepEqual(selected('id:home'), [0]);
  assert.deepEqual(selected('id:message'), [2]);
  assert.deepEqual(selected('id:same'), []);
  assert.deepEqual(selected('id:none'), []);
  assert.deepEqual(selected(''), []);
});
