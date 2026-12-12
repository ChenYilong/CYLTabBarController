// [EN] Unit tests of CYLAnimatedItemSharedLoads.ts (B33, docs/Animated-Item.md): one load per file for the views that show it,
//      unused values kept up to a size in bytes, all of them released on a memory warning, nothing kept after a failure.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemSharedLoads.ts 的单元测试（B33，docs/Animated-Item.md）：显示同一文件的视图只加载一次，未使用的值按字节数上限保留，
//      内存警告时全部释放，失败后不保留。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';

const { CYLAnimatedItemSharedLoads, cylAnimatedItemShareKey, cylAnimatedItemUseShared } = await import('../src/main/ets/CYLAnimatedItemSharedLoads.ts');

function make(idleByteLimit) {
  const disposed = [];
  const loads = [];
  const shared = new CYLAnimatedItemSharedLoads(idleByteLimit, (value) => value.bytes, (value) => disposed.push(value.name));
  const load = (name, bytes = 1) => () => { loads.push(name); return Promise.resolve({ name, bytes }); };
  return { shared, disposed, loads, load };
}

test('the views of one file load it once and get the same value', async () => {
  const { shared, loads, load } = make(10);
  const [a, b] = await Promise.all([shared.acquire('home.svga', load('home')), shared.acquire('home.svga', load('home'))]);
  const c = await shared.acquire('home.svga', load('home'));
  assert.equal(a, b);
  assert.equal(a, c);
  assert.deepEqual(loads, ['home'], 'three views, one load');
  await shared.acquire('chat.svga', load('chat'));
  assert.deepEqual(loads, ['home', 'chat'], 'another file loads on its own');
});

test('the byte cap: unused values are kept up to the cap, and the oldest go first when it is passed', async () => {
  const { shared, disposed, loads, load } = make(10);
  await shared.acquire('a', load('a', 4));
  await shared.acquire('b', load('b', 4));
  await shared.acquire('c', load('c', 4));
  shared.release('a');
  shared.release('b');
  assert.deepEqual(disposed, [], '8 bytes unused, cap 10: both kept');
  assert.equal(shared.idleBytes, 8);
  shared.release('c');
  assert.deepEqual(disposed, ['a'], '12 bytes unused: the oldest goes');
  assert.equal(shared.idleBytes, 8);
  assert.equal(shared.size, 2);
  await shared.acquire('b', load('b', 4));
  assert.deepEqual(loads, ['a', 'b', 'c'], 'a kept value comes back without a load');
  await shared.acquire('a', load('a', 4));
  assert.deepEqual(loads, ['a', 'b', 'c', 'a'], 'a disposed value is loaded again');
});

test('the byte count follows take, give back and eviction', async () => {
  const { shared, disposed, load } = make(10);
  await shared.acquire('a', load('a', 6));
  assert.equal(shared.idleBytes, 0, 'in use: not counted as unused');
  assert.equal(shared.usedBytes, 6);
  shared.release('a');
  assert.equal(shared.idleBytes, 6);
  assert.equal(shared.usedBytes, 0);
  await shared.acquire('a', load('a', 6));
  assert.equal(shared.idleBytes, 0, 'taken again: no longer unused');
  await shared.acquire('b', load('b', 6));
  shared.release('b');
  assert.deepEqual(disposed, [], 'a is in use, so only the 6 bytes of b are unused');
  assert.equal(shared.idleBytes, 6);
  shared.release('a');
  assert.deepEqual(disposed, ['b'], '12 bytes unused: b is the oldest unused');
  assert.equal(shared.idleBytes, 6);
  shared.release('a');
  shared.release('b');
  assert.deepEqual(disposed, ['b'], 'a release without a use does nothing');
  assert.equal(shared.idleBytes, 6);
});

test('a value in use is never disposed, whatever its size and whatever else is unused', async () => {
  const { shared, disposed, load } = make(10);
  const big = await shared.acquire('big', load('big', 50));
  await shared.acquire('a', load('a', 6));
  await shared.acquire('b', load('b', 6));
  shared.release('a');
  shared.release('b');
  assert.deepEqual(disposed, ['a'], 'only an unused value goes');
  shared.releaseIdle();
  assert.deepEqual(disposed, ['a', 'b']);
  assert.equal(await shared.acquire('big', () => Promise.reject(new Error('never called'))), big, 'still there');
  assert.equal(shared.usedBytes, 50);
});

test('a value larger than the cap is not kept unused, and evicts nothing', async () => {
  const { shared, disposed, loads, load } = make(10);
  await shared.acquire('small', load('small', 4));
  shared.release('small');
  await shared.acquire('big', load('big', 11));
  await shared.acquire('big', load('big', 11));
  shared.release('big');
  assert.deepEqual(disposed, [], 'one view still shows it');
  shared.release('big');
  assert.deepEqual(disposed, ['big'], 'released with its last view');
  assert.equal(shared.idleBytes, 4, 'the small one stays');
  await shared.acquire('big', load('big', 11));
  assert.deepEqual(loads, ['small', 'big', 'big']);
  const edge = make(10);
  await edge.shared.acquire('exact', edge.load('exact', 10));
  edge.shared.release('exact');
  assert.deepEqual(edge.disposed, [], 'exactly the cap is kept');
});

test('a memory warning disposes every unused value and no value in use', async () => {
  const { shared, disposed, loads, load } = make(100);
  await shared.acquire('shown', load('shown', 5));
  await shared.acquire('a', load('a', 5));
  await shared.acquire('b', load('b', 5));
  shared.release('a');
  shared.release('b');
  shared.releaseIdle();
  assert.deepEqual(disposed, ['a', 'b']);
  assert.equal(shared.idleBytes, 0);
  assert.equal(shared.size, 1, 'the one in use stays');
  await shared.acquire('a', load('a', 5));
  assert.deepEqual(loads, ['shown', 'a', 'b', 'a'], 'loaded again afterwards');
  shared.release('shown');
  assert.equal(shared.idleBytes, 5, 'and kept again when given back later');
});

test('a memory warning while a value without a view still loads: disposed when the load ends', async () => {
  const { shared, disposed } = make(100);
  let finish;
  const pending = shared.acquire('slow', () => new Promise((resolve) => { finish = resolve; }));
  shared.release('slow');
  shared.releaseIdle();
  assert.equal(shared.size, 0);
  finish({ name: 'slow', bytes: 5 });
  await pending;
  assert.deepEqual(disposed, ['slow']);
  assert.equal(shared.idleBytes, 0);
});

test('a value whose last view left while it loaded is placed by its size when the load ends', async () => {
  const kept = make(10);
  let finish;
  const pending = kept.shared.acquire('slow', () => new Promise((resolve) => { finish = resolve; }));
  const other = kept.shared.acquire('slow', () => Promise.reject(new Error('never called')));
  kept.shared.release('slow');
  kept.shared.release('slow');
  assert.equal(kept.shared.idleBytes, 0, 'its size is not known yet');
  finish({ name: 'slow', bytes: 6 });
  await pending;
  await other;
  assert.deepEqual(kept.disposed, [], 'within the cap: kept');
  assert.equal(kept.shared.idleBytes, 6);
  const over = make(5);
  const second = over.shared.acquire('slow', () => new Promise((resolve) => { finish = resolve; }));
  over.shared.release('slow');
  finish({ name: 'slow', bytes: 6 });
  await second;
  assert.deepEqual(over.disposed, ['slow'], 'over the cap: released');
  assert.equal(over.shared.size, 0);
});

test('cap 0 keeps nothing unused: views alive together share one load, and the file is released with its last view', async () => {
  const { shared, disposed, loads, load } = make(0);
  const first = await shared.acquire('home.svga', load('home'));
  const second = await shared.acquire('home.svga', load('home'));
  assert.equal(first, second);
  assert.deepEqual(loads, ['home'], 'two views alive together: one load');
  shared.release('home.svga');
  assert.deepEqual(disposed, [], 'one view still shows it');
  shared.release('home.svga');
  assert.deepEqual(disposed, ['home'], 'the last view is gone: released at once');
  assert.equal(shared.size, 0, 'nothing is held for a file no view shows');
  await shared.acquire('home.svga', load('home'));
  assert.deepEqual(loads, ['home', 'home'], 'a later view loads the file again');
});

test('a failed load is not kept, is no use, and the next view loads again', async () => {
  const { shared, disposed, loads, load } = make(10);
  await assert.rejects(shared.acquire('bad', () => Promise.reject(new Error('no bytes'))));
  assert.equal(shared.size, 0);
  const value = await shared.acquire('bad', load('now good'));
  assert.equal(value.name, 'now good');
  assert.deepEqual(loads, ['now good']);
  shared.release('bad');
  shared.release('bad');
  assert.deepEqual(disposed, []);
  assert.equal(shared.idleBytes, 1);
});

// [EN] What CYLAnimatedItemSVGAView does to show a file, with the view's own function and a stand-in for the view.
// [CN] CYLAnimatedItemSVGAView 显示文件时的做法：使用视图自己调用的函数，视图本身用替身代替。
function makeView(shared, disposedOwn) {
  const view = { disappeared: false, loadedUrl: '', use: undefined };
  view.show = async (path, load) => {
    view.loadedUrl = path;
    view.use = await cylAnimatedItemUseShared(shared, cylAnimatedItemShareKey(path), load,
      () => !view.disappeared && view.loadedUrl === path, (value) => disposedOwn.push(value.name));
    return view.use;
  };
  view.disappear = () => { view.disappeared = true; view.use?.release(); };
  return view;
}

test('view level: two views of one file make one load and draw the same images; the file goes with the last view', async () => {
  const { shared, disposed, loads, load } = make(0);
  const own = [];
  const first = makeView(shared, own);
  const second = makeView(shared, own);
  const [a, b] = await Promise.all([first.show('icons/home.svga', load('home')), second.show('icons/home.svga', load('home'))]);
  assert.deepEqual(loads, ['home'], 'two views, one parse and one decode');
  assert.equal(a.value, b.value);
  first.disappear();
  assert.deepEqual(disposed, [], 'the second view still draws the images');
  first.disappear();
  a.release();
  assert.deepEqual(disposed, [], 'a view gives its use back once, however often it is asked');
  second.disappear();
  assert.deepEqual(disposed, ['home']);
  assert.deepEqual(own, [], 'a shared file is never released as a view\'s own');
});

test('view level: a view gone while its file loads gets no use and gives the file back', async () => {
  const { shared, disposed } = make(0);
  let finish;
  const view = makeView(shared, []);
  const pending = view.show('icons/slow.svga', () => new Promise((resolve) => { finish = resolve; }));
  view.disappear();
  finish({ name: 'slow', bytes: 1 });
  assert.equal(await pending, undefined, 'no player is built for it');
  assert.deepEqual(disposed, ['slow'], 'given back: nothing is left in use');
  assert.equal(shared.usedBytes, 0);
  assert.equal(shared.size, 0);
});

test('view level: a view that took another file while the first loaded keeps only the second', async () => {
  const { shared, disposed, load } = make(0);
  let finish;
  const view = makeView(shared, []);
  const first = view.show('a.svga', () => new Promise((resolve) => { finish = resolve; }));
  const second = view.show('b.svga', load('b'));
  finish({ name: 'a', bytes: 1 });
  assert.equal(await first, undefined);
  assert.equal((await second).value.name, 'b');
  assert.deepEqual(disposed, ['a']);
  assert.equal(shared.size, 1);
});

test('view level: a remote file is loaded for each view and released by that view alone', async () => {
  const { shared, disposed, loads, load } = make(100);
  const own = [];
  const first = makeView(shared, own);
  const second = makeView(shared, own);
  await first.show('https://example.com/a.svga', load('remote 1'));
  await second.show('https://example.com/a.svga', load('remote 2'));
  assert.deepEqual(loads, ['remote 1', 'remote 2'], 'not shared: its content may change');
  assert.equal(shared.size, 0);
  first.disappear();
  assert.deepEqual(own, ['remote 1']);
  const gone = makeView(shared, own);
  gone.disappeared = true;
  assert.equal(await gone.show('http://example.com/b.svga', load('remote 3')), undefined);
  assert.deepEqual(own, ['remote 1', 'remote 3'], 'a view gone mid-load releases its own copy');
  assert.deepEqual(disposed, []);
  assert.equal(cylAnimatedItemShareKey('HTTPS/not-a-url.svga'), 'HTTPS/not-a-url.svga');
});

test('view level: a failed load reaches the view as an error and leaves no use', async () => {
  const { shared } = make(100);
  const view = makeView(shared, []);
  await assert.rejects(view.show('missing.svga', () => Promise.reject(new Error('no bytes'))), /no bytes/);
  assert.equal(shared.size, 0);
});

test('the SVGA view: 8 MB of unused files at most, released on any memory level, one listener per process', async () => {
  const { readFile } = await import('node:fs/promises');
  const source = await readFile(new URL('../src/main/ets/CYLAnimatedItemSVGA.ets', import.meta.url), 'utf8');
  assert.match(source, /const CYL_SVGA_IDLE_BYTES = 8 \* 1024 \* 1024;/);
  assert.match(source, /new CYLAnimatedItemSharedLoads<CYLSVGAFile>\(CYL_SVGA_IDLE_BYTES,/);
  assert.match(source, /onMemoryLevel\(level: AbilityConstant\.MemoryLevel\): void \{\s*CYL_SVGA_FILES\.releaseIdle\(\);/);
  assert.match(source, /if \(cylSVGAListensForMemory\) \{\s*return;\s*\}\s*cylSVGAListensForMemory = true;/);
  assert.equal(source.match(/\.on\('environment'/g)?.length, 1);
  // [EN] The view takes its file through the function the tests above run, with its own two conditions.
  // [CN] 视图通过上面测试所运行的函数取得文件，并带有它自己的两个条件。
  assert.match(source, /cylAnimatedItemUseShared<CYLSVGAFile>\(CYL_SVGA_FILES, key, \(\) => cylLoadSVGAFile\(context, source\),\s*\(\) => !this\.disappeared && source\.url === this\.loadedUrl, cylReleaseSVGAFile\)/);
  assert.match(source, /const key = cylAnimatedItemShareKey\(source\.path\);/);
  assert.match(source, /new CYLAnimatedItemSVGAPlayer\(source, movie, bitmaps, \(\) => held\.release\(\)\)/);
  assert.doesNotMatch(source, /CYL_SVGA_FILES\.(acquire|release)\(/, 'no take or give back beside that function');
});
