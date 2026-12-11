// [EN] Unit tests of CYLAnimatedItemSharedLoads.ts (B33, docs/Animated-Item.md): one load per file for the views that show it,
//      a bounded number of unused values kept, nothing kept after a failure.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemSharedLoads.ts 的单元测试（B33，docs/Animated-Item.md）：显示同一文件的视图只加载一次，保留数量有上限的未使用值，失败后不保留。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';

const { CYLAnimatedItemSharedLoads } = await import('../src/main/ets/CYLAnimatedItemSharedLoads.ts');

function make(idleLimit) {
  const disposed = [];
  const loads = [];
  const shared = new CYLAnimatedItemSharedLoads(idleLimit, (value) => disposed.push(value.name));
  const load = (name) => () => { loads.push(name); return Promise.resolve({ name }); };
  return { shared, disposed, loads, load };
}

test('the views of one file load it once and get the same value', async () => {
  const { shared, loads, load } = make(2);
  const [a, b] = await Promise.all([shared.acquire('home.svga', load('home')), shared.acquire('home.svga', load('home'))]);
  const c = await shared.acquire('home.svga', load('home'));
  assert.equal(a, b);
  assert.equal(a, c);
  assert.deepEqual(loads, ['home'], 'three views, one load');
  await shared.acquire('chat.svga', load('chat'));
  assert.deepEqual(loads, ['home', 'chat'], 'another file loads on its own');
});

test('a value is disposed only when no view uses it and it is over the idle limit, oldest first', async () => {
  const { shared, disposed, loads, load } = make(1);
  await shared.acquire('a', load('a'));
  await shared.acquire('a', load('a'));
  shared.release('a');
  assert.deepEqual(disposed, [], 'still used by one view');
  shared.release('a');
  assert.deepEqual(disposed, [], 'unused, kept: within the idle limit');
  await shared.acquire('b', load('b'));
  shared.release('b');
  assert.deepEqual(disposed, ['a'], 'two unused values, limit 1: the oldest goes');
  assert.equal(shared.size, 1);
  await shared.acquire('b', load('b'));
  assert.deepEqual(loads, ['a', 'b'], 'the kept value comes back without a load');
  await shared.acquire('a', load('a'));
  assert.deepEqual(loads, ['a', 'b', 'a'], 'a disposed value is loaded again');
  shared.release('a');
  shared.release('a');
  assert.deepEqual(disposed, ['a'], 'a release without a use does nothing');
});

test('idle limit 0 keeps nothing without a view', async () => {
  const { shared, disposed, load } = make(0);
  await shared.acquire('a', load('a'));
  shared.release('a');
  assert.deepEqual(disposed, ['a']);
  assert.equal(shared.size, 0);
});

test('a failed load is not kept, is no use, and the next view loads again', async () => {
  const { shared, disposed, loads, load } = make(2);
  await assert.rejects(shared.acquire('bad', () => Promise.reject(new Error('no bytes'))));
  assert.equal(shared.size, 0);
  const value = await shared.acquire('bad', load('now good'));
  assert.equal(value.name, 'now good');
  assert.deepEqual(loads, ['now good']);
  shared.release('bad');
  shared.release('bad');
  assert.deepEqual(disposed, []);
});

test('a value dropped while it still loads is disposed when the load ends', async () => {
  const { shared, disposed } = make(0);
  let finish;
  const pending = shared.acquire('slow', () => new Promise((resolve) => { finish = resolve; }));
  const other = shared.acquire('slow', () => Promise.reject(new Error('never called')));
  shared.release('slow');
  shared.release('slow');
  assert.deepEqual(disposed, [], 'nothing to dispose yet');
  finish({ name: 'slow' });
  await pending;
  await other;
  assert.deepEqual(disposed, ['slow']);
});
