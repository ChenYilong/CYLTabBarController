// [EN] Unit tests of CYLAnimatedItemPauseState.ts (the host's pause and the scroll pause of an animated item, kept apart) and of
//      the timed player while paused. Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cylanimateditem/test/*.test.mjs
// [CN] CYLAnimatedItemPauseState.ts（动效条目的宿主暂停与滚动暂停，分开记录）以及定时播放器在暂停期间行为的单元测试。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const { CYLAnimatedItemPauseState: S } = await import('../src/main/ets/CYLAnimatedItemPauseState.ts');
const { CYLAnimatedItemTimedPlayer } = await import('../src/main/ets/CYLAnimatedItemPlayer.ts');
const view = await readFile(new URL('../src/main/ets/CYLAnimatedItemView.ets', import.meta.url), 'utf8');

test('a host pause and resume: one event each, none when nothing changes', () => {
  const s = new S();
  assert.equal(s.paused, false);
  assert.equal(s.resumeByHost(), undefined, 'a resume without a pause does nothing');
  assert.equal(s.pauseByHost(), S.DidPause);
  assert.equal(s.paused, true);
  assert.equal(s.pausedByHost, true);
  assert.equal(s.pauseByHost(), undefined, 'already paused');
  assert.equal(s.resumeByHost(), S.DidResume);
  assert.equal(s.paused, false);
  assert.equal(S.DidPause, 'cyl.animation.didPause');
  assert.equal(S.DidResume, 'cyl.animation.didResume');
});

test('the scroll pause alone posts what it posted before', () => {
  const s = new S();
  assert.equal(s.pauseForScroll(), S.DidPause);
  assert.equal(s.pauseForScroll(), undefined);
  assert.equal(s.pausedByScroll, true);
  assert.equal(s.resumeAfterScroll(), S.DidResume);
  assert.equal(s.resumeAfterScroll(), undefined);
});

test('a host pause survives the end of a scroll (host first)', () => {
  const s = new S();
  assert.equal(s.pauseByHost(), S.DidPause);
  assert.equal(s.pauseForScroll(), undefined, 'already paused: no second didPause');
  assert.equal(s.resumeAfterScroll(), undefined, 'the host still holds it: no didResume');
  assert.equal(s.paused, true);
  assert.equal(s.resumeByHost(), S.DidResume);
  assert.equal(s.paused, false);
});

test('a host pause survives the end of a scroll (scroll first)', () => {
  const s = new S();
  assert.equal(s.pauseForScroll(), S.DidPause);
  assert.equal(s.pauseByHost(), undefined);
  assert.equal(s.resumeAfterScroll(), undefined);
  assert.equal(s.paused, true, 'the scroll ended and the host pause holds');
  assert.equal(s.resumeByHost(), S.DidResume);
});

test('a host resume does not play an item in a scroll that still runs', () => {
  const s = new S();
  s.pauseForScroll();
  s.pauseByHost();
  assert.equal(s.resumeByHost(), undefined, 'still scrolling: no didResume');
  assert.equal(s.paused, true);
  assert.equal(s.pausedByHost, false);
  assert.equal(s.resumeAfterScroll(), S.DidResume);
  assert.equal(s.paused, false);
});

test('playing from the start ends the host pause and not the scroll pause', () => {
  const host = new S();
  host.pauseByHost();
  host.restart();
  assert.equal(host.paused, false, 'as playAnimation() on a paused item on iOS');
  assert.equal(host.resumeByHost(), undefined, 'nothing left to resume');
  const both = new S();
  both.pauseByHost();
  both.pauseForScroll();
  both.restart();
  assert.equal(both.paused, true, 'a scroll that still runs keeps it paused, as before');
  assert.equal(both.resumeAfterScroll(), S.DidResume);
});

class CountingPlayer extends CYLAnimatedItemTimedPlayer {
  renders = 0;
  get durationMs() { return 1000; }
  render() { this.renders += 1; }
}

function timedPlayer() {
  const clock = { time: 0, ticks: [], now() { return this.time; }, start(tick) { this.ticks.push(tick); return this.ticks.length; }, stop(id) { this.ticks[id - 1] = null; } };
  const player = new CountingPlayer('PAG', { url: 'a.pag', path: 'a.pag', option: () => undefined });
  player.clock = clock;
  const advance = (ms) => { clock.time += ms; clock.ticks.filter(Boolean).forEach((tick) => tick()); };
  return { player, clock, advance };
}

test('a paused timed player draws nothing, is still playing, and continues from the same frame', () => {
  const { player, advance } = timedPlayer();
  player.play();
  advance(100);
  advance(100);
  assert.equal(player.progress, 0.2);
  const drawn = player.renders;
  player.paused = true;
  for (let i = 0; i < 50; i += 1) {
    advance(16);
  }
  assert.equal(player.renders, drawn, 'no draw of the frame it already shows');
  assert.equal(player.progress, 0.2, 'held');
  assert.equal(player.isPlaying, true, 'paused is not stopped');
  player.paused = false;
  advance(100);
  assert.ok(Math.abs(player.progress - 0.3) < 1e-9, 'continues from the held frame, without the paused time: ' + player.progress);
  assert.equal(player.renders, drawn + 1);
});

test('a pause does not start a player that was stopped', () => {
  const { player, advance } = timedPlayer();
  player.stopAtProgress(0.5);
  const drawn = player.renders;
  player.paused = true;
  player.paused = false;
  advance(100);
  assert.equal(player.isPlaying, false);
  assert.equal(player.progress, 0.5);
  assert.equal(player.renders, drawn);
});

test('the view: the controller reaches the host pause, the scroll observer the scroll pause, and the engine gets speed 0 for either', () => {
  assert.match(view, /const pause: \(\) => void = \(\) => this\.cylApplyPauseEvent\(this\.cylPause\.pauseByHost\(\)\);/);
  assert.match(view, /const resume: \(\) => void = \(\) => this\.cylApplyPauseEvent\(this\.cylPause\.resumeByHost\(\)\);/);
  assert.match(view, /this\.cylControllerLink\.attachPlayback\(this\.controller, restart, hold, pause, resume\);/);
  assert.match(view, /cylPauseAnimation\(\): void \{\s*this\.cylApplyPauseEvent\(this\.cylPause\.pauseForScroll\(\)\);/);
  assert.match(view, /cylResumeAnimation\(\): void \{\s*this\.cylApplyPauseEvent\(this\.cylPause\.resumeAfterScroll\(\)\);/);
  assert.match(view, /context\.speed = this\.cylPause\.paused \? 0 : speed;/);
  assert.match(view, /if \(token !== this\.cylLastRestartToken\) \{[^}]*this\.cylPause\.restart\(\);\s*\}\s*this\.cylUpdateContext\(\);/);
  assert.match(view, /pauseAnimation\(\): void \{\s*this\.cylPause\(\);\s*\}/);
  assert.match(view, /resumeAnimation\(\): void \{\s*this\.cylResume\(\);\s*\}/);
  assert.match(view, /private cylApplyPauseEvent\(event: string \| undefined\): void \{\s*if \(event === undefined\) \{\s*return;\s*\}\s*this\.cylUpdateContext\(\);\s*this\.cylPostAnimationEvent\(event\);/);
  assert.doesNotMatch(view, /cylScrollPaused/);
});
