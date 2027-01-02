// [EN] Unit tests of CYLAnimatedItemPlayer.ts (timed player, default playback rules, engine binding) and
//      CYLAnimatedItemGIFTiming.ts. Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemPlayer.ts（定时播放器、默认播放规则、引擎连接）与 CYLAnimatedItemGIFTiming.ts 的单元测试。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';

const P = await import('../src/main/ets/CYLAnimatedItemPlayer.ts');
const { CYLAnimatedItemSource } = await import('../src/main/ets/CYLAnimatedItemSource.ts');
const G = await import('../src/main/ets/CYLAnimatedItemGIFTiming.ts');

class FakeClock {
  t = 0;
  ticks = new Map();
  next = 1;
  now() { return this.t; }
  start(tick) { const id = this.next++; this.ticks.set(id, tick); return id; }
  stop(id) { this.ticks.delete(id); }
  advance(ms) { this.t += ms; [...this.ticks.values()].forEach((tick) => tick()); }
}

class TimedPlayer extends P.CYLAnimatedItemTimedPlayer {
  frames = [];
  get durationMs() { return 1000; }
  render() { this.frames.push(this.progressValue); }
}

function timed() {
  const player = new TimedPlayer('GIF', CYLAnimatedItemSource.parse('a.gif'));
  player.clock = new FakeClock();
  return player;
}

test('a timed player plays one pass at its speed, then ends once', () => {
  const player = timed();
  let ended = 0;
  player.onEnded = () => ended++;
  player.speed = 2;
  player.play();
  assert.equal(player.isPlaying, true);
  player.clock.advance(250);
  assert.equal(player.progress, 0.5);
  player.clock.advance(300);
  assert.equal(player.progress, 1);
  assert.equal(player.isPlaying, false);
  assert.equal(ended, 1);
});

test('a looping timed player wraps around and never ends; stopAtProgress clamps', () => {
  const player = timed();
  let ended = 0;
  player.onEnded = () => ended++;
  player.loops = true;
  player.play();
  player.clock.advance(1250);
  assert.ok(Math.abs(player.progress - 0.25) < 1e-9);
  assert.equal(ended, 0);
  player.stopAtProgress(7);
  assert.equal(player.progress, 1);
  assert.equal(player.isPlaying, false);
  player.speed = 0;
  assert.equal(player.speed, 1, 'speed 0 or less is 1');
});

class Recorder extends P.CYLAnimatedItemPlayer {
  calls = [];
  playing = false;
  get isPlaying() { return this.playing; }
  play() { this.calls.push('play'); this.playing = true; }
  stopAtProgress(p) { this.calls.push('stop ' + p); this.playing = false; }
  destroy() { this.calls.push('destroy'); super.destroy(); }
}

function playback(overrides) {
  return Object.assign({ selected: false, speed: 1, loops: false, restartToken: 0 }, overrides);
}

test('default rules: selected plays, unselected rests at 0, a restart plays, speed and loop apply', () => {
  const driver = new P.CYLAnimatedItemPlaybackDriver();
  const player = new Recorder('Lottie', CYLAnimatedItemSource.parse('a.json'));
  driver.attach(player, playback({ selected: true, speed: 1.5 }));
  assert.deepEqual(player.calls, ['play']);
  assert.equal(player.speed, 1.5);
  driver.update(playback({ selected: false, speed: 1.5 }));
  driver.update(playback({ selected: false, speed: 1.5, restartToken: 1 }));
  driver.update(playback({ selected: true, speed: 3, restartToken: 1 }));
  assert.deepEqual(player.calls, ['play', 'stop 0', 'play', 'play']);
  assert.equal(player.speed, 3);
  player.playing = false;
  driver.update(playback({ selected: true, speed: 3, restartToken: 1, loops: true }));
  assert.equal(player.loops, true);
  assert.deepEqual(player.calls.slice(-1), ['play'], 'turning loop on replays a finished pass of a selected item');
});

test('the binding hands the player out, reports it loaded, forwards its end, and releases it', () => {
  const events = [];
  const host = Object.assign(playback({ selected: false }), {
    drivesPlayback: true,
    onLoaded: () => events.push('loaded'),
    onFailed: () => events.push('failed'),
    onEnded: () => events.push('ended'),
    onPlayer: (p) => events.push(p === undefined ? 'player gone' : 'player ' + p.type)
  });
  const binding = new P.CYLAnimatedItemEngineBinding();
  const player = new Recorder('SVGA', CYLAnimatedItemSource.parse('a.svga'));
  binding.ready(host, player);
  assert.deepEqual(events, ['player SVGA', 'loaded']);
  assert.deepEqual(player.calls, ['stop 0']);
  player.didEnd();
  assert.deepEqual(events.slice(-1), ['ended']);
  binding.release();
  assert.deepEqual(events.slice(-1), ['player gone']);
  assert.deepEqual(player.calls.slice(-1), ['destroy']);
});

test('the binding passes the reason of a failure to the host, undefined when the engine gives none', () => {
  const reasons = [];
  const host = Object.assign(playback({ selected: false }), {
    drivesPlayback: true, onLoaded: () => {}, onFailed: (reason) => reasons.push(reason), onEnded: () => {}, onPlayer: () => {}
  });
  const binding = new P.CYLAnimatedItemEngineBinding();
  binding.failed(host, 'not found');
  binding.failed(host);
  assert.deepEqual(reasons, ['not found', undefined]);
});

test('a host that drives the player itself gets it untouched', () => {
  const host = Object.assign(playback({ selected: true }), {
    drivesPlayback: false, onLoaded: () => {}, onFailed: () => {}, onEnded: () => {}, onPlayer: () => {}
  });
  const binding = new P.CYLAnimatedItemEngineBinding();
  const player = new Recorder('PAG', CYLAnimatedItemSource.parse('a.pag'));
  binding.ready(host, player);
  binding.update(Object.assign(host, { selected: false, restartToken: 5 }));
  assert.deepEqual(player.calls, []);
});

test('GIF timing: default delays, the frame at a progress, the last frame at 1', () => {
  const delays = G.cylGIFDelays(3, [0, 200]);
  assert.deepEqual(delays, [100, 200, 100]);
  assert.equal(G.cylGIFDuration(delays), 400);
  assert.equal(G.cylGIFFrameIndex(delays, 0), 0);
  assert.equal(G.cylGIFFrameIndex(delays, 0.3), 1);
  assert.equal(G.cylGIFFrameIndex(delays, 0.8), 2);
  assert.equal(G.cylGIFFrameIndex(delays, 1), 2);
  assert.equal(G.cylGIFFrameIndex([], 0.5), -1);
});

test('GIF timing: a delay of 10 ms or less shows for 100 ms, as browsers and the iOS / Android engines do', () => {
  assert.deepEqual(G.cylGIFDelays(5, [10, 1, 11, 20, -5]), [100, 100, 11, 20, 100]);
});

test('playback speed 0 (paused by scrolling) holds the frame; resuming continues at the item speed', () => {
  const player = timed();
  const driver = new P.CYLAnimatedItemPlaybackDriver();
  driver.attach(player, playback({ selected: true, speed: 2 }));
  player.clock.advance(100);
  driver.update(playback({ selected: true, speed: 0 }));
  player.clock.advance(400);
  assert.ok(Math.abs(player.progress - 0.2) < 1e-9, 'held while paused: ' + player.progress);
  assert.equal(player.speed, 2, 'the speed itself is kept');
  driver.update(playback({ selected: true, speed: 2 }));
  player.clock.advance(100);
  assert.ok(Math.abs(player.progress - 0.4) < 1e-9, 'continues: ' + player.progress);
});

test('a player attached while paused does not advance until resumed', () => {
  const player = timed();
  const driver = new P.CYLAnimatedItemPlaybackDriver();
  driver.attach(player, playback({ selected: true, speed: 0 }));
  player.clock.advance(300);
  assert.equal(player.progress, 0);
  driver.update(playback({ selected: true, speed: 1 }));
  player.clock.advance(300);
  assert.ok(Math.abs(player.progress - 0.3) < 1e-9, 'resumed: ' + player.progress);
});

test('a hold command stops the player at its progress (stopAnimation, showAnimationLastFrame); a restart wins over a hold in the same update', () => {
  const player = new Recorder('Lottie', CYLAnimatedItemSource.parse('a.json'));
  const driver = new P.CYLAnimatedItemPlaybackDriver();
  driver.attach(player, playback({ selected: true, holdToken: 0 }));
  player.calls.length = 0;
  driver.update(playback({ selected: true, holdToken: 1, holdProgress: 1 }));
  assert.deepEqual(player.calls, ['stop 1'], 'showAnimationLastFrame');
  player.calls.length = 0;
  driver.update(playback({ selected: true, holdToken: 1, holdProgress: 0.5 }));
  assert.deepEqual(player.calls, [], 'the same token again does nothing');
  driver.update(playback({ selected: true, holdToken: 2, holdProgress: 7 }));
  assert.deepEqual(player.calls, ['stop 1'], 'the progress is clamped to 0...1');
  player.calls.length = 0;
  driver.update(playback({ selected: true, holdToken: 3, holdProgress: -2 }));
  assert.deepEqual(player.calls, ['stop 0'], 'a negative progress is clamped to 0');
  player.calls.length = 0;
  driver.update(playback({ selected: true, holdToken: 5, holdProgress: NaN }));
  assert.deepEqual(player.calls, ['stop 0'], 'NaN gives 0');
  player.calls.length = 0;
  driver.update(playback({ selected: true, holdToken: 6, holdProgress: Infinity }));
  assert.deepEqual(player.calls, ['stop 1'], '+Infinity gives 1, as iOS min(1, max(0, v))');
  player.calls.length = 0;
  driver.update(playback({ selected: true, holdToken: 7, holdProgress: -Infinity }));
  assert.deepEqual(player.calls, ['stop 0'], '-Infinity gives 0');
  player.calls.length = 0;
  driver.update(playback({ selected: true, holdToken: 4, holdProgress: 1, restartToken: 1 }));
  assert.deepEqual(player.calls, ['play'], 'a restart wins');
});

test('the resting progress goes through the same clamp: NaN gives 0 once, Infinity gives 1', () => {
  assert.equal(P.cylAnimatedItemClampProgress(NaN), 0);
  assert.equal(P.cylAnimatedItemClampProgress(Infinity), 1);
  assert.equal(P.cylAnimatedItemClampProgress(-Infinity), 0);
  assert.equal(P.cylAnimatedItemClampProgress(0.4), 0.4);
  const player = new Recorder('Lottie', CYLAnimatedItemSource.parse('a.json'));
  const driver = new P.CYLAnimatedItemPlaybackDriver();
  driver.attach(player, playback({ selected: false, restingProgress: NaN }));
  assert.deepEqual(player.calls, ['stop 0'], 'a NaN resting progress stops at 0 on attach');
  player.calls.length = 0;
  driver.update(playback({ selected: false, restingProgress: NaN }));
  assert.deepEqual(player.calls, [], 'an identical NaN update does not stop again');
  driver.update(playback({ selected: false, restingProgress: Infinity }));
  assert.deepEqual(player.calls, ['stop 1'], 'a resting Infinity stops at 1');
  player.calls.length = 0;
  driver.update(playback({ selected: false, restingProgress: Infinity }));
  assert.deepEqual(player.calls, [], 'an identical Infinity update does not stop again');
  driver.update(playback({ selected: true, restingProgress: NaN }));
  player.calls.length = 0;
  driver.update(playback({ selected: false, restingProgress: NaN }));
  assert.deepEqual(player.calls, ['stop 0'], 'deselecting with a NaN resting progress stops at 0');
});

test('the clamp helper is not exported by the package index', async () => {
  const { readFile } = await import('node:fs/promises');
  const index = await readFile(new URL('../Index.ets', import.meta.url), 'utf8');
  assert.ok(!index.includes('cylAnimatedItemClampProgress'));
});

test('stopAnimation holds on the resting progress, showAnimationLastFrame on 1 (iOS)', () => {
  assert.equal(P.cylAnimatedItemHoldProgress(true, 0.4), 1);
  assert.equal(P.cylAnimatedItemHoldProgress(false, 0.4), 0.4);
  assert.equal(P.cylAnimatedItemHoldProgress(false, 0), 0);
  // [EN] The helper returns the raw resting progress; the driver passes it through `cylAnimatedItemClampProgress` (the tests above: 7, -2, NaN, Infinity). [CN] 辅助函数返回原始静止进度；驱动用 `cylAnimatedItemClampProgress` 处理它（上面的测试：7、-2、NaN、Infinity）。
  assert.equal(P.cylAnimatedItemHoldProgress(false, 3), 3);
  assert.equal(P.cylAnimatedItemHoldProgress(false, -1), -1);
  assert.ok(Number.isNaN(P.cylAnimatedItemHoldProgress(false, NaN)));
  assert.equal(P.cylAnimatedItemHoldProgress(true, NaN), 1);
});

test('the item and the controller have the stop and last-frame commands', async () => {
  const { readFile } = await import('node:fs/promises');
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  const engine = await readFile(new URL('../src/main/ets/CYLAnimatedItemEngine.ets', import.meta.url), 'utf8');
  for (const s of ['stopAnimation(): void', 'showAnimationLastFrame(): void', 'cylHold: (lastFrame: boolean) => void', 'this.cylHold(false)', 'this.cylHold(true)',
    'cylAnimatedItemHoldProgress(lastFrame, this.drivesAnimationPlayback ? this.animationRestingProgress : 0)', 'state.restingProgress = cylAnimatedItemRestingProgress(type, this.animationRestingProgress)', 'state.holdToken', 'state.holdProgress']) {
    assert.ok(view.includes(s), `view has ${s}`);
  }
  assert.ok(engine.includes('holdToken') && engine.includes('holdProgress'), 'the engine state carries the hold');
});

function hostDriven(overrides, onPlayer = () => {}) {
  return Object.assign(playback(overrides), {
    drivesPlayback: false, onLoaded: () => {}, onFailed: () => {}, onEnded: () => {}, onPlayer
  });
}

test('a host-driven player gets a stop or last-frame once, and nothing else', () => {
  const binding = new P.CYLAnimatedItemEngineBinding();
  const player = new Recorder('PAG', CYLAnimatedItemSource.parse('a.pag'));
  const host = hostDriven({ selected: true, holdToken: 0 });
  binding.ready(host, player);
  binding.update(Object.assign(host, { holdToken: 1, holdProgress: 1 }));
  assert.deepEqual(player.calls, ['stop 1']);
  binding.update(host);
  binding.update(Object.assign(host, { selected: false, restartToken: 3 }));
  binding.update(Object.assign(host, { holdToken: 0 }));
  assert.deepEqual(player.calls, ['stop 1']);
  binding.update(Object.assign(host, { holdToken: 2, holdProgress: 7 }));
  assert.deepEqual(player.calls, ['stop 1', 'stop 1']);
});

test('turning showsLastFrameWhenSelected off does not start a stopped item, but plays one that was not stopped', () => {
  const driver = new P.CYLAnimatedItemPlaybackDriver();
  const player = new Recorder('PAG', CYLAnimatedItemSource.parse('a.pag'));
  driver.attach(player, playback({ selected: true, showsLastFrameWhenSelected: true }));
  driver.update(playback({ selected: true, showsLastFrameWhenSelected: true, holdToken: 1, holdProgress: 0 }));
  driver.update(playback({ selected: true, showsLastFrameWhenSelected: false, holdToken: 1, holdProgress: 0 }));
  assert.deepEqual(player.calls, ['stop 1', 'stop 0']);
  driver.update(playback({ selected: true, showsLastFrameWhenSelected: true, holdToken: 1, holdProgress: 0 }));
  assert.deepEqual(player.calls, ['stop 1', 'stop 0', 'stop 1']);
  const free = new Recorder('PAG', CYLAnimatedItemSource.parse('a.pag'));
  const other = new P.CYLAnimatedItemPlaybackDriver();
  other.attach(free, playback({ selected: true, showsLastFrameWhenSelected: true }));
  other.update(playback({ selected: true, showsLastFrameWhenSelected: false }));
  assert.deepEqual(free.calls, ['stop 1', 'play']);
});

test('a stop still reaches a player handed out host-driven after drivesAnimationPlayback was turned on', () => {
  const binding = new P.CYLAnimatedItemEngineBinding();
  const player = new Recorder('PAG', CYLAnimatedItemSource.parse('a.pag'));
  const host = hostDriven({ selected: true, holdToken: 0 }, (p) => p?.play());
  binding.ready(host, player);
  binding.update(Object.assign(host, { drivesPlayback: true }));
  assert.deepEqual(player.calls, ['play'], 'turning it on applies nothing');
  binding.update(Object.assign(host, { holdToken: 1, holdProgress: 0.5 }));
  assert.deepEqual(player.calls, ['play', 'stop 0.5']);
});

test('a hold asked before a host-driven player was ready applies before onPlayer, so the host play() wins', () => {
  const binding = new P.CYLAnimatedItemEngineBinding();
  const player = new Recorder('PAG', CYLAnimatedItemSource.parse('a.pag'));
  const host = hostDriven({ selected: true, holdToken: 4, holdProgress: 0 }, (p) => p?.play());
  binding.update(host);
  binding.ready(host, player);
  assert.deepEqual(player.calls, ['stop 0', 'play']);
});

test('attach keeps an outstanding hold; without one a selected item plays', () => {
  const held = new Recorder('PAG', CYLAnimatedItemSource.parse('a.pag'));
  new P.CYLAnimatedItemPlaybackDriver().attach(held, playback({ selected: true, holdToken: 1, holdProgress: 1 }));
  assert.deepEqual(held.calls, ['stop 1']);
  const free = new Recorder('PAG', CYLAnimatedItemSource.parse('a.pag'));
  new P.CYLAnimatedItemPlaybackDriver().attach(free, playback({ selected: true, holdToken: 0 }));
  assert.deepEqual(free.calls, ['play']);
});

test('a hold token reset to 0 is no new hold: the new selection decides', () => {
  const driver = new P.CYLAnimatedItemPlaybackDriver();
  const player = new Recorder('PAG', CYLAnimatedItemSource.parse('a.pag'));
  driver.attach(player, playback({ selected: false, holdToken: 1, holdProgress: 0.5 }));
  driver.update(playback({ selected: true, holdToken: 0, holdProgress: 0.5 }));
  assert.deepEqual(player.calls, ['stop 0.5', 'play']);
});

test('turning loops on does not start a stopped item again (iOS)', () => {
  const driver = new P.CYLAnimatedItemPlaybackDriver();
  const player = new Recorder('PAG', CYLAnimatedItemSource.parse('a.pag'));
  driver.attach(player, playback({ selected: true, loops: false, holdToken: 1, holdProgress: 0 }));
  driver.update(playback({ selected: true, loops: true, holdToken: 1, holdProgress: 0 }));
  assert.deepEqual(player.calls, ['stop 0']);
});

test('the item numbers each hold anew and drops it on a restart, a new selection and a new file, before the context', async () => {
  const { readFile } = await import('node:fs/promises');
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  assert.match(view, /this\.cylHoldCounter \+= 1;\s*this\.cylHoldToken = this\.cylHoldCounter;/);
  assert.match(view, /if \(restarted \|\| selectionChanged\) \{\s*this\.cylHoldToken = 0;\s*\}[\s\S]*?this\.cylUpdateContext\(\);/);
  assert.match(view, /cylAnimationDidChange\(\): void \{[^}]*this\.cylHoldToken = 0;[\s\S]*?this\.cylUpdateContext\(\);/);
});

test('a GIF rests on its first frame whatever animationRestingProgress says, as iOS; other types keep it', async () => {
  const { readFile } = await import('node:fs/promises');
  const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');
  assert.equal(P.cylAnimatedItemRestingProgress('GIF', 0.5), 0);
  assert.equal(P.cylAnimatedItemRestingProgress('GIF', 1), 0);
  assert.equal(P.cylAnimatedItemRestingProgress('Lottie', 0.5), 0.5);
  assert.equal(P.cylAnimatedItemRestingProgress('SVGA', 7), 1);
  assert.match(view, /state\.holdProgress = this\.cylHoldLastFrame \? this\.cylHoldProgress : cylAnimatedItemRestingProgress\(type, this\.cylHoldProgress\);/,
    'a stop rests the GIF on 0, a last frame stays 1');
});

test('a new resting progress moves a stopped or finished selected item, not a playing, paused or last-frame one (iOS)', () => {
  const driver = new P.CYLAnimatedItemPlaybackDriver();
  const player = new Recorder('Lottie', CYLAnimatedItemSource.parse('a.json'));
  driver.attach(player, playback({ selected: true, holdToken: 1, holdProgress: 0.2, restingProgress: 0.2 }));
  player.calls.length = 0;
  const held = { selected: true, holdToken: 1, holdProgress: 0.2 };
  driver.update(playback({ ...held, restingProgress: 0.6 }));
  assert.deepEqual(player.calls, ['stop 0.6']);
  player.calls.length = 0;
  player.playing = true;
  driver.update(playback({ ...held, restingProgress: 0.7 }));
  assert.deepEqual(player.calls, [], 'playing');
  player.playing = false;
  driver.update(playback({ ...held, restingProgress: 0.8, speed: 0 }));
  assert.deepEqual(player.calls, ['stop 0.8'], 'stopped and paused: it moves, as iOS');
  const pass = new P.CYLAnimatedItemPlaybackDriver();
  const paused = new Recorder('Lottie', CYLAnimatedItemSource.parse('a.json'));
  pass.attach(paused, playback({ selected: true }));
  paused.playing = false;
  paused.calls.length = 0;
  pass.update(playback({ selected: true, restingProgress: 0.8, speed: 0 }));
  assert.deepEqual(paused.calls, [], 'a paused pass');
  driver.update(playback({ ...held, restingProgress: 0.9, showsLastFrameWhenSelected: false }));
  player.calls.length = 0;
  driver.update(playback({ ...held, restingProgress: 0.9, showsLastFrameWhenSelected: true }));
  player.calls.length = 0;
  driver.update(playback({ ...held, restingProgress: 0.1, showsLastFrameWhenSelected: true }));
  assert.deepEqual(player.calls, [], 'it shows the last frame');
});

test('an unselected item playing after a restart is not stopped by a new resting progress; a player without progress is not called', () => {
  const driver = new P.CYLAnimatedItemPlaybackDriver();
  const player = new Recorder('Lottie', CYLAnimatedItemSource.parse('a.json'));
  driver.attach(player, playback({}));
  driver.update(playback({ restartToken: 1 }));
  player.calls.length = 0;
  driver.update(playback({ restartToken: 1, restingProgress: 0.5 }));
  assert.deepEqual(player.calls, []);
  // [EN] With the last-frame flag iOS stops it there (`updateSelectedAnimationFrame`). [CN] 带最后一帧标志时 iOS 会让它停在该值（`updateSelectedAnimationFrame`）。
  driver.update(playback({ restartToken: 1, restingProgress: 0.5, showsLastFrameWhenSelected: true }));
  player.calls.length = 0;
  driver.update(playback({ restartToken: 1, restingProgress: 0.6, showsLastFrameWhenSelected: true }));
  assert.deepEqual(player.calls, ['stop 0.6']);
  class NoProgress extends Recorder {
    get supportsProgress() { return false; }
  }
  const rive = new NoProgress('Rive', CYLAnimatedItemSource.parse('a.riv'));
  const other = new P.CYLAnimatedItemPlaybackDriver();
  other.attach(rive, playback({}));
  rive.calls.length = 0;
  other.update(playback({ restingProgress: 1 }));
  assert.deepEqual(rive.calls, []);
});

test('turning drivesAnimationPlayback on takes the player over without playing: speed, loops and the resting progress (iOS)', () => {
  const binding = new P.CYLAnimatedItemEngineBinding();
  const player = new Recorder('Lottie', CYLAnimatedItemSource.parse('a.json'));
  const host = hostDriven({ selected: true, speed: 2, loops: true, restingProgress: 0.5 });
  binding.ready(host, player);
  assert.deepEqual(player.calls, []);
  binding.update(Object.assign(host, { drivesPlayback: true }));
  assert.deepEqual(player.calls, ['stop 0.5']);
  assert.equal(player.speed, 2);
  assert.equal(player.loops, true);
  binding.update(Object.assign(host, { drivesPlayback: false }));
  binding.update(Object.assign(host, { selected: false }));
  binding.update(Object.assign(host, { selected: true }));
  player.playing = true;
  player.calls.length = 0;
  binding.update(Object.assign(host, { drivesPlayback: true }));
  assert.deepEqual(player.calls, [], 'a playing player is left alone and nothing calls play()');
});
