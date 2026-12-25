// [EN] Unit tests of CYLGIFImagePlayback (GIF tab images rest until played). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLGIFImagePlayback（GIF Tab 图片在播放前静止）的单元测试。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';
import { controllerClass } from './cyl-source.mjs';

const { cylIsGIFImagePath, cylGIFDuration, CYLGIFImagePlayback, CYLGIFImageState } = await import('../src/main/ets/CYLGIFImagePlayback.ts');

test('a GIF path is recognized before its query', () => {
  assert.equal(cylIsGIFImagePath('https://example.com/tab_fire.GIF?v=2'), true);
  assert.equal(cylIsGIFImagePath('gif/a.gif#tint=title'), true);
  assert.equal(cylIsGIFImagePath('home.png'), false);
  assert.equal(cylIsGIFImagePath(undefined), false);
  assert.equal(cylIsGIFImagePath({ id: 1 }), false, 'a Resource is not a path');
});

test('the duration adds the delays, 100 ms for a missing one', () => {
  assert.equal(cylGIFDuration([100, 200, 300]), 600);
  assert.equal(cylGIFDuration([0, 50]), 150);
  assert.equal(cylGIFDuration([]), 100);
  assert.equal(cylGIFDuration([5, 10, 11]), 211, 'a delay of 10 ms or less counts 100 ms, as the GIF engine');
});

test('a GIF image rests, plays one pass per play, then rests', () => {
  const playback = new CYLGIFImagePlayback();
  assert.equal(playback.stateOf(3), CYLGIFImageState.Resting, 'rests at launch');
  const first = playback.play(3);
  assert.equal(playback.stateOf(3), CYLGIFImageState.PlayingOnce);
  const second = playback.play(3);
  assert.notEqual(first, second, 'a re-tap restarts it');
  assert.equal(playback.finish(3, first), false, 'an older pass does not end the newer one');
  assert.equal(playback.finish(3, second), true);
  assert.equal(playback.stateOf(3), CYLGIFImageState.Resting);
});

test('looping repeats the selected GIF image, and off rests them all', () => {
  const playback = new CYLGIFImagePlayback();
  playback.play(1);
  playback.setLoops(true, 2, 4);
  assert.equal(playback.stateOf(2), CYLGIFImageState.Looping, 'the selected one repeats');
  const token = playback.tokenOf(2);
  assert.equal(playback.finish(2, token), false, 'a looping GIF does not end');
  playback.play(0);
  assert.equal(playback.stateOf(0), CYLGIFImageState.Looping, 'a play while looping repeats');
  playback.setLoops(false, 2, 4);
  for (const index of [0, 1, 2, 3]) {
    assert.equal(playback.stateOf(index), CYLGIFImageState.Resting);
  }
});

// [EN] The loader of the controller, run with a stand-in for the image kit: what it decodes with is released once and after the last use, whatever fails.
// [CN] 控制器的加载方法，用图像库的替身运行：无论哪一步失败，解码所用的对象都在最后一次使用之后释放一次。
for (const [name, fails, kept] of [
  ['frames and delays', {}, [2, 300]],
  ['no delays', { getDelayTimeList: true }, [2, 100]],
  ['a corrupt file: no frames', { createPixelMapList: true }, undefined],
]) {
  test(`the image source of a GIF tab image is released: ${name}`, async () => {
    const calls = [];
    const warnings = [];
    const call = (key, value) => async () => {
      calls.push(key);
      if (fails[key]) {
        throw new Error(`${key} failed`);
      }
      return value;
    };
    const source = { createPixelMapList: call('createPixelMapList', ['a', 'b']), getDelayTimeList: call('getDelayTimeList', [100, 200]), release: call('release') };
    const Controller = controllerClass(['private async cylLoadGIFImage(path: string): Promise<void> {'], {
      getContext: () => ({}),
      cylReadImageBytes: async () => new Uint8Array([1, 2, 3]),
      image: { createImageSource: () => source },
      CYLGIFImageFrames: class { constructor(frames, duration) { this.read = [frames.length, duration]; } },
      cylGIFDuration,
      console: { warn: (text) => warnings.push(text) },
    });
    const controller = Object.assign(new Controller(), { cylGIFFrames: new Map(), cylGIFLoading: new Set(), cylGIFRevision: 0 });
    await controller.cylLoadGIFImage('a.gif');
    assert.equal(calls.filter((key) => key === 'release').length, 1, calls.join(', '));
    assert.equal(calls.at(-1), 'release', calls.join(', '));
    assert.deepEqual(controller.cylGIFFrames.get('a.gif')?.read, kept);
    assert.equal(controller.cylGIFRevision, kept === undefined ? 0 : 1);
    assert.equal(controller.cylGIFLoading.size, 0, 'it can be loaded again');
    assert.equal(warnings.length, kept === undefined ? 1 : 0, warnings.join(', '));
  });
}
