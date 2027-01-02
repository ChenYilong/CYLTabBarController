// [EN] A badge takes no touch: its dot and its text are leaves with no hit test of their own, as the iOS anchor. Run by `node --test`.
// [CN] 角标不接收触摸：红点与文字是不参与命中测试的叶子节点，与 iOS 的锚点一致。由 `node --test` 运行。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const view = readFileSync(new URL('../src/main/ets/CYLBadge.ets', import.meta.url), 'utf8');

test('the dot, the text and their overlay take no touch', () => {
  assert.match(view, /\.fill\(this\.badge\.backgroundColor \?\? this\.appearance\(\)\.backgroundColor\)\s*(?:\/\/.*\s*)?\.hitTestBehavior\(HitTestMode\.None\)/, 'the dot');
  assert.match(view, /color: this\.badge\.borderColor \?\? this\.appearance\(\)\.borderColor \?\? Color\.Transparent \}\)\s*\.hitTestBehavior\(HitTestMode\.None\)/, 'the text');
  assert.equal(view.match(/\.hitTestBehavior\(HitTestMode\.None\)/g)?.length, 3);
});
