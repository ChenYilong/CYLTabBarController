// [EN] Static check of the stop / last-frame / restart controls of pages/RiveAndPag: each plain cell has its own controller, and the
//      three buttons call the three controller methods. Rive and PAG run only with their libraries, so the pictures are taken by hand.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/RiveAndPag.test.mjs
// [CN] pages/RiveAndPag 的停止、最后一帧与重播控件的静态检查：每个无着色单元有自己的控制器，三个按钮调用控制器的三个方法。
//      Rive 与 PAG 需要各自的库才能运行，因此画面由手工截取。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from './cyl-source-text.mjs';

const page = cylSourceCode(readFileSync(new URL('../src/main/ets/pages/RiveAndPag.ets', import.meta.url), 'utf8'));

test('the three buttons of a cell call stop, last frame and restart, with ids', () => {
  for (const [part, call] of [['stop', 'stopAnimation'], ['last', 'showAnimationLastFrame'], ['restart', 'restartAnimation']]) {
    assert.match(page, new RegExp(`\\.id\\(\`cyl-rp-\\$\\{this\\.kind\\}-${part}\`\\)\\.onClick\\(\\(\\) => this\\.controller\\.${call}\\(\\)\\)`));
  }
});

test('both engines have their controls, with a progress and a playing label', () => {
  assert.match(page, /CYLRivePagProbe\(\{ kind: 'rive', url: RIVE_MENU/);
  assert.match(page, /CYLRivePagProbe\(\{ kind: 'pag', url: PAG_FILE/);
  assert.match(page, /\.id\(`cyl-rp-\$\{this\.kind\}-progress`\)/);
  assert.match(page, /\.id\(`cyl-rp-\$\{this\.kind\}-playing`\)/);
});

test('each probe can turn showsLastFrameWhenSelected on, for the last-frame picture', () => {
  assert.match(page, /showsLastFrameWhenSelected: this\.lastFrameFlag,/);
  assert.match(page, /\.id\(`cyl-rp-\$\{this\.kind\}-flag`\)/);
});
