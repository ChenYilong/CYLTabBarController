// [EN] The logic of the card and the sheet rows that runs without ArkUI: the closing sequence, what the veil leaves clear, the
//      avoid areas, the rows' state and which GIF files are decoded.
// [CN] 可脱离 ArkUI 运行的卡片与面板逻辑：关闭流程、蒙层挖空区域、避让区域、行状态与需解码的 GIF 文件。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';

const { CYLCardCloser } = await import('../src/main/ets/CYLCardCloser.ts');
const { cylAvoidEdges, cylBarHoles, cylBarMoved, cylBarShift, cylCardShift, cylBallOverhang } = await import('../src/main/ets/CYLTabCard.ts');
const { cylSheetRowState } = await import('../src/main/ets/CYLMoreSheetOrder.ts');
const { cylRowStillPaths, cylPlusCentered, cylSwipeStep, cylSwipeTarget, CYL_PLUS_SLOT } = await import('../src/main/ets/CYLPlusSymmetry.ts');

// [EN] A clock the test moves. [CN] 由测试推进的时钟。
function clock() {
  let now = 0;
  let next = 1;
  const tasks = new Map();
  const closer = new CYLCardCloser((task, delay) => {
    tasks.set(next, { at: now + delay, task });
    return next++;
  }, (id) => tasks.delete(id));
  const advance = (ms) => {
    const end = now + ms;
    for (;;) {
      const due = [...tasks].filter(([, t]) => t.at <= end).sort((a, b) => a[1].at - b[1].at)[0];
      if (due === undefined) {
        break;
      }
      tasks.delete(due[0]);
      now = due[1].at;
      due[1].task();
    }
    now = end;
  };
  return { closer, advance };
}

function closing(fallback = 300) {
  const { closer, advance } = clock();
  const events = [];
  closer.setAction(() => events.push('action'));
  assert.ok(closer.close(() => events.push('removed'), fallback));
  return { closer, advance, events };
}

test('the card fades 150 ms, and the action waits for the layer to be gone', () => {
  const { closer, advance, events } = closing();
  assert.equal(closer.close(() => events.push('again'), 0), false);
  advance(149);
  assert.deepStrictEqual(events, []);
  advance(1);
  assert.deepStrictEqual(events, ['removed']);
  closer.layerGone();
  assert.deepStrictEqual(events, ['removed']);
  advance(0);
  assert.deepStrictEqual(events, ['removed', 'action']);
  advance(1000);
  assert.deepStrictEqual(events, ['removed', 'action']);
});

test('without a layer to report, the action runs after the fallback', () => {
  const { advance, events } = closing();
  advance(449);
  assert.deepStrictEqual(events, ['removed']);
  advance(1);
  assert.deepStrictEqual(events, ['removed', 'action']);
});

test('a layer removed from outside during the fade runs nothing early', () => {
  const { closer, advance, events } = closing();
  closer.layerGone();
  advance(0);
  assert.deepStrictEqual(events, []);
  advance(450);
  assert.deepStrictEqual(events, ['removed', 'action']);
});

test('nothing runs once the controller is gone', () => {
  for (const at of [0, 150]) {
    const { closer, advance, events } = closing();
    advance(at);
    closer.dispose();
    closer.layerGone();
    advance(1000);
    assert.ok(!events.includes('action'), `disposed at ${at}`);
    assert.equal(closer.close(() => {}, 0), false);
  }
});

const rect = (x, y, width, height) => ({ x, y, width, height });
const veil = (more) => Object.assign({ container: rect(0, 700, 390, 80), row: rect(326, 720, 42, 42), side: 21,
  capsuleHeight: 56, minimized: false, plus: rect(170, 700, 50, 80), overhang: 0 }, more);

test('the veil leaves the bar clear, and a ball wherever its row is', () => {
  assert.deepStrictEqual(cylBarHoles(veil({})), [rect(21, 700, 348, 56)]);
  // [EN] Right to left puts the ball at the right: the row says so. [CN] 从右到左时球在右侧，以行位置为准。
  assert.deepStrictEqual(cylBarHoles(veil({ minimized: true })), [rect(326, 720, 42, 42)]);
  assert.deepStrictEqual(cylBarHoles(veil({ side: 0, capsuleHeight: 0 })), [rect(0, 700, 390, 10000)]);
});

test('the PlusButton has a hole only for its raised part', () => {
  assert.deepStrictEqual(cylBarHoles(veil({ overhang: 15 }))[1], rect(170, 685, 50, 15));
  assert.equal(cylBarHoles(veil({ overhang: 0 })).length, 1);
});

test('over a minimized ball the raised hole is centred on the ball and as low as the image', () => {
  // [EN] The PlusButton's area is its slot's place before the translation. [CN] PlusButton 区域是槽位平移前的位置。
  assert.deepStrictEqual(cylBarHoles(veil({ minimized: true, overhang: 5 }))[1], rect(322, 715, 50, 5));
  // [EN] Aligned title: the expanded overhang less the sink. [CN] 标题对齐：展开时的凸起减去下移量。
  assert.equal(cylBallOverhang(13, true, true, 42, 52, -14, 8), 5);
  assert.equal(cylBallOverhang(5, true, true, 42, 54, -14, 8), 0);
  assert.equal(cylBallOverhang(13, false, true, 42, 52, -14, 8), 13);
});

test('a PlusButton without an aligned title is centred in the ball', () => {
  // [EN] No title, or alignsTitle false: the expanded overhang plays no part. [CN] 无标题或 alignsTitle 为 false：与展开时的凸起无关。
  assert.equal(cylBallOverhang(13, true, false, 42, 52, -14, 8), 11);
  assert.equal(cylBallOverhang(13, true, false, 42, 54, -14, 8), 12);
  assert.equal(cylBallOverhang(13, true, false, 42, 40, 0, 8), 0);
  assert.equal(cylBallOverhang(13, false, false, 42, 52, -14, 8), 13);
});

test('a cutout away from the edge counts up to its far side, and an empty rectangle for nothing', () => {
  const none = { left: 0, top: 0, width: 0, height: 0 };
  assert.deepStrictEqual(cylAvoidEdges({ left: 12, top: 0, width: 35, height: 400 }, none, none, 800), { left: 47, right: 0, top: 0 });
  assert.deepStrictEqual(cylAvoidEdges(none, { left: 750, top: 0, width: 38, height: 400 }, { left: 0, top: 10, width: 800, height: 30 }, 800),
    { left: 0, right: 50, top: 40 });
});

test('each thing a sheet row shows changes its state', () => {
  const base = ['t', 's', 'i', false, '', true];
  const states = new Set([cylSheetRowState(...base)]);
  ['u', 'v', 'j', true, '3', false].forEach((value, i) => {
    const changed = base.slice();
    changed[i] = value;
    states.add(cylSheetRowState(...changed));
  });
  assert.equal(states.size, 7);
});

test('GIF files are decoded for rows only, once each', () => {
  assert.deepStrictEqual(cylRowStillPaths(['a.gif', undefined, 'a.gif', 'b.gif'], true), ['a.gif', 'b.gif']);
  assert.deepStrictEqual(cylRowStillPaths(['a.gif'], false), []);
});

test('insets are mirrored only around a PlusButton in the middle', () => {
  assert.equal(cylPlusCentered([0, CYL_PLUS_SLOT, 1]), true);
  assert.equal(cylPlusCentered([CYL_PLUS_SLOT, 0]), false);
  assert.equal(cylPlusCentered([0, 1]), false);
});

test('a page swipe skips the tabs that cannot be selected', () => {
  const not = (...off) => (index) => !off.includes(index);
  const order = [0, 1, 2, 3, 4];
  assert.equal(cylSwipeTarget(order, 0, 1, not(1)), 2);
  assert.equal(cylSwipeTarget(order, 0, 1, not(1, 2, 3, 4)), -1);
  assert.equal(cylSwipeTarget(order, 4, 1, not()), 0);
  assert.equal(cylSwipeTarget(order, 0, -1, not(4)), 3);
  // [EN] The order as shown, and the PlusButton's page counts as the first. [CN] 按显示顺序；PlusButton 页面按第一个处理。
  assert.equal(cylSwipeTarget([2, 0, 1], 2, 1, not(0)), 1);
  assert.equal(cylSwipeTarget(order, -1, 1, not()), 1);
  assert.equal(cylSwipeTarget([], 0, 1, not()), -1);
});

test('a page swipe goes the other way in right to left', () => {
  assert.equal(cylSwipeStep(-100, false), 1);
  assert.equal(cylSwipeStep(100, false), -1);
  assert.equal(cylSwipeStep(-100, true), -1);
  assert.equal(cylSwipeStep(100, true), 1);
});

test('the bar is moved to where the pressed control is now', () => {
  // [EN] The stored places are 9 vp below the control the finger is on. [CN] 保存的位置比手指所在的控件低 9 vp。
  const row = rect(21, 725, 348, 61);
  const control = rect(30, 716, 60, 61);
  const shift = cylBarShift(row, control, false);
  assert.deepStrictEqual(cylBarMoved(row, shift), rect(21, 716, 348, 61));
  assert.deepStrictEqual(cylBarMoved(rect(0, 725, 390, 70), shift), rect(0, 716, 390, 70));
  assert.equal(cylBarShift(row, control, true), 0);
});

test('the shift is dropped while the bar is not as it was when the card opened', () => {
  assert.equal(cylCardShift(-9, false, false, 725, 725), -9);
  assert.equal(cylCardShift(-9, false, true, 725, 725), 0);
  assert.equal(cylCardShift(0, true, false, 725, 725), 0);
});

test('the shift is dropped once the row is reported at another place', () => {
  // [EN] The corrected place arrives while the card is open: shifting it again would count the error twice. [CN] 卡片打开期间上报了修正后的位置：再偏移会把误差算两次。
  assert.equal(cylCardShift(-9, false, false, 725, 725), -9);
  assert.equal(cylCardShift(-9, false, false, 725, 716), 0);
});

test('from the PlusButton page a swipe can reach the first tab', () => {
  const only = (tab) => (index) => index === tab;
  assert.equal(cylSwipeTarget([0, 1, 2, 3, 4], -1, 1, only(0)), 0);
  assert.equal(cylSwipeTarget([0, 1, 2, 3, 4], -1, -1, only(0)), 0);
  assert.equal(cylSwipeTarget([0], -1, 1, only(0)), 0);
  assert.equal(cylSwipeTarget([0], 0, 1, only(0)), -1);
});
