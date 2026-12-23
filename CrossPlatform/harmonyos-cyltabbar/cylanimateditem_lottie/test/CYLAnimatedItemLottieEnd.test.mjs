// [EN] Unit tests of cylLottieOneEndPerPass: @ohos/lottie can post `complete` twice for one play-once pass. Run with
//      Node 22.18+ (type stripping): node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem_lottie/test/*.test.mjs
// [CN] cylLottieOneEndPerPass 的单元测试：@ohos/lottie 可能为一遍播放发出两次 `complete`。用 Node 22.18+（类型擦除）运行：
//      node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem_lottie/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';

const helper = new URL('../src/main/ets/CYLAnimatedItemLottieEnd.ts', import.meta.url);

async function item() {
  assert.ok(existsSync(helper), 'CYLAnimatedItemLottieEnd.ts is missing');
  const { cylLottieOneEndPerPass } = await import(helper.href);
  const listeners = new Map();
  const ends = { count: 0 };
  cylLottieOneEndPerPass((event, callback) => listeners.set(event, callback), () => { ends.count += 1; });
  return { ends, post: (event) => listeners.get(event)?.() };
}

test('a complete posted twice for one pass is one end', async () => {
  const lottie = await item();
  lottie.post('_play');
  lottie.post('complete');
  lottie.post('complete');
  assert.equal(lottie.ends.count, 1);
});

test('every new pass reports its own end, also one the app starts on lottieItem', async () => {
  const lottie = await item();
  lottie.post('complete');
  lottie.post('_play');
  lottie.post('complete');
  lottie.post('_play');
  lottie.post('complete');
  assert.equal(lottie.ends.count, 3);
});

test('the Lottie player takes its end through the guard', () => {
  const player = readFileSync(new URL('../src/main/ets/CYLAnimatedItemLottie.ets', import.meta.url), 'utf8');
  assert.match(player, /cylLottieOneEndPerPass\([\s\S]{0,200}addEventListener\([\s\S]{0,120}\(\) => this\.didEnd\(\)\)/);
  assert.doesNotMatch(player, /addEventListener\('complete'/);
});
