// [EN] Unit tests of CYLScrollHide: a page only a little longer than its visible area keeps the bar, a longer one can still scroll after the bar is hidden, a finger that moves
//      back brings the bar back, and a page that moves by itself does nothing. Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLScrollHide 的单元测试：只比可见区域稍长的页面保留 TabBar；更长的页面在 TabBar 隐藏后仍可滚动；手指往回移动会使 TabBar 恢复；页面自行移动不起作用。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import { controllerClass, sourceLines } from './cyl-source.mjs';
import './cyl-ts-import.mjs';

const { CYLScrollFinger, cylDragShowsBar, cylScrollLowerBound, cylScrollMayHide } = await import('../src/main/ets/CYLScrollHide.ts');

// [EN] A page that can scroll by `length` vp, moved by `steps` as a scroll container without a rubber band does; returns the position where the bar hides, or -1. [CN] 可滚动 `length` vp 的页面，
//      按没有回弹的滚动容器移动 `steps`；返回 TabBar 隐藏时的位置，不隐藏则为 -1。
function hidesAt(length, gain, steps) {
  let position = 0;
  let bound = 0;
  for (const step of steps) {
    const next = Math.min(length, Math.max(0, position + step));
    bound = cylScrollLowerBound(bound, next - position);
    position = next;
    if (step > 0 && cylScrollMayHide(bound, gain)) {
      return position;
    }
  }
  return -1;
}

test('a page 40 vp longer than its visible area never loses an 84 vp bar, however often it is scrolled', () => {
  assert.equal(hidesAt(40, 84, Array.from({ length: 200 }, (_, i) => i % 20 < 10 ? 12 : -12)), -1);
});

test('where the bar hides, the page is still longer than its new visible area', () => {
  for (const gain of [19, 56, 84]) {
    for (let length = 1; length < 400; length++) {
      const position = hidesAt(length, gain, Array.from({ length: 200 }, () => 7));
      if (position >= 0) {
        assert.ok(length - gain > 16, `gain ${gain}, a page ${length} vp longer`);
      }
    }
  }
  assert.ok(hidesAt(1000, 84, Array.from({ length: 200 }, () => 7)) > 0, 'a long page still hides the bar');
});

test('the lower bound starts at 0, adds up, and a scroll back that is longer than it leaves 0', () => {
  assert.equal(cylScrollLowerBound(0, 30), 30);
  assert.equal(cylScrollLowerBound(30, -10), 20);
  assert.equal(cylScrollLowerBound(20, -500), 0);
});

test('a finger that moves back brings the bar back: down where scrolling down hides it, up where scrolling up does', () => {
  assert.equal(cylDragShowsBar(0, 25, true), true);
  assert.equal(cylDragShowsBar(0, -25, true), false);
  assert.equal(cylDragShowsBar(0, -25, false), true);
  assert.equal(cylDragShowsBar(0, 25, false), false);
  assert.equal(cylDragShowsBar(0, 24, true), false, 'a small movement is not a drag');
});

test('a movement that is more sideways than up or down, such as a page swipe, brings nothing back', () => {
  assert.equal(cylDragShowsBar(200, 60, true), false);
  assert.equal(cylDragShowsBar(-200, 60, true), false);
  assert.equal(cylDragShowsBar(60, 60, true), false);
  assert.equal(cylDragShowsBar(40, 60, true), true);
});

// [EN] A finger that came down at 0, 0 and moved to `x`, `y`. [CN] 手指在 0, 0 按下并移动到 `x`、`y`。
function fingerTo(x, y) {
  const finger = new CYLScrollFinger();
  finger.start(0, 0);
  finger.move(x, y);
  return finger;
}

test('while a finger scrolls a page, only reports that go its way count, and a finger that turns back is followed', () => {
  const finger = fingerTo(0, -10);
  assert.equal(finger.report(12, 0), true);
  assert.equal(finger.report(-12, 16), false, 'the page corrects its position');
  finger.move(0, -7);
  assert.equal(finger.report(-3, 32), false, '3 vp are not a new direction');
  finger.move(0, -6);
  assert.equal(finger.report(-12, 48), true);
  assert.equal(finger.report(12, 64), false);
});

test('after the finger lifts, the way back of the rubber band does not count, at both edges, also when the finger rested before', () => {
  for (const way of [1, -1]) {
    const finger = fingerTo(0, -50 * way);
    finger.report(40 * way, 0);
    finger.end(5000);
    for (let now = 5016; now < 6000; now += 16) {
      assert.equal(finger.report(-5 * way, now), false, `way ${way}`);
    }
  }
});

test('every report counts without a finger: a page that no finger touched, a scroll 600 ms after the last one, and a sideways movement', () => {
  const none = new CYLScrollFinger();
  assert.equal(none.report(10, 100), true);
  assert.equal(none.report(-10, 116), true);
  const lifted = fingerTo(0, -50);
  lifted.end(1000);
  assert.equal(lifted.report(-10, 1599), false);
  assert.equal(lifted.report(-10, 2199), true, 'a scroll by code');
  const sideways = fingerTo(50, -50);
  assert.equal(sideways.report(10, 0), true);
  assert.equal(sideways.report(-10, 0), true);
});

test('a finger on a scroll bar or a letter index moves the page the other way: far enough, that counts', () => {
  const finger = fingerTo(0, -10);
  assert.equal(finger.report(-300, 0), false);
  assert.equal(finger.report(-20, 16), true);
  finger.end(20);
  assert.equal(finger.report(-20, 32), false, 'not after the finger lifted');
  const other = fingerTo(0, -10);
  other.report(-300, 0);
  other.report(10, 16);
  assert.equal(other.report(-20, 32), false, 'a report that goes the way of the finger starts the distance again');
});

test('a bar that was brought back stays while the page glides on, until a new finger or a pause of 600 ms', () => {
  const finger = fingerTo(0, -50);
  assert.equal(finger.mayHide(), true);
  finger.end(0);
  finger.report(20, 16);
  finger.hold();
  for (let now = 32; now < 5000; now += 16) {
    finger.report(20, now);
    assert.equal(finger.mayHide(), false, `${now} ms`);
  }
  finger.report(20, 6000);
  assert.equal(finger.mayHide(), true, 'after a pause');
  finger.hold();
  finger.start(0, 0);
  assert.equal(finger.mayHide(), true, 'a new finger');
});

// [EN] The controller's own methods, run with the values of a bar `gain` vp high and a clock. `scroll` reports `total` vp in steps of 12 every 16 ms and returns how far it went before the bar was hidden, or -1.
// [CN] 控制器自己的方法，使用高 `gain` vp 的 TabBar 的值与一个时钟运行。`scroll` 每 16 毫秒以 12 为步长报告共 `total` vp，返回 TabBar 被隐藏之前滚动的距离，未隐藏则为 -1。
const CYLTabBarMinimizeBehavior = { Never: 'never', Automatic: 'automatic', OnScrollDown: 'onScrollDown', OnScrollUp: 'onScrollUp' };
const CYLTabBarStyleType = { FlatDesign: 'flatDesign', LiquidGlass: 'liquidGlass' };
const TouchType = { Down: 0, Up: 1, Move: 2, Cancel: 3 };
const clock = { now: 100000 };
const Controller = controllerClass([
  'cylOnScroll(): void {', 'private cylScrollBehavior(): CYLTabBarMinimizeBehavior {', 'private cylHiddenGain(): number {', 'private cylOnPagesTouch(event: TouchEvent): void {', 'cylRestoreFromScroll(): void {',
], { cylScrollLowerBound, cylScrollMayHide, cylDragShowsBar, CYLTabBarMinimizeBehavior, CYLTabBarStyleType, CYLLiquidGlassTokens: { ROW_HEIGHT_COLLAPSED: 42 }, TouchType, Date: { now: () => clock.now } });

function bar(behavior, glass = false, gain = 84) {
  const controller = new Controller();
  Object.assign(controller, {
    tabBarMinimizeBehavior: behavior, hidesTabBarOnScroll: false, tabBarStyleType: glass ? CYLTabBarStyleType.LiquidGlass : CYLTabBarStyleType.FlatDesign,
    cylBarHeight: gain, cylScrolled: 0, cylIgnoreScrollUntil: 0, cylScrollFinger: new CYLScrollFinger(), cylPagesTouchId: -1, cylPagesTouchX: 0, cylPagesTouchY: 0, hidden: false,
    cylGlassRowHeight: () => 61,
    cylSetScrollHidden(hidden) { this.hidden = hidden; this.scrollHidden = hidden && !glass; },
    cylGlassMinimized() { return glass && this.hidden; },
    cylSetGlassCollapsed(collapsed) { this.hidden = collapsed; },
  });
  controller.scrollHidden = false;
  return {
    controller,
    scroll(total) {
      const step = Math.sign(total) * 12;
      for (let gone = 12; gone <= Math.abs(total); gone += 12) {
        clock.now += 16;
        controller.scrollDelta = step;
        controller.cylOnScroll();
        if (controller.hidden) {
          return gone;
        }
      }
      return -1;
    },
    restore() {
      controller.cylRestoreFromScroll();
      clock.now += 700;
    },
    touch(type, y) {
      controller.cylOnPagesTouch({ type, changedTouches: [{ id: 0, windowX: 100, windowY: y }] });
    },
  };
}

test('OnScrollUp: a page that opened at its end hides the bar after its height and 16 vp upwards, and again after another tab and back', () => {
  const up = bar(CYLTabBarMinimizeBehavior.OnScrollUp);
  assert.equal(up.scroll(-600), 108, 'the first step past 84 + 16 vp');
  up.restore();
  assert.equal(up.scroll(-600), 108, 'the distance starts again');
});

test('OnScrollUp: a scroll down does not shorten the way up, and never hides the bar', () => {
  const up = bar(CYLTabBarMinimizeBehavior.OnScrollUp);
  assert.equal(up.scroll(480), -1);
  assert.equal(up.scroll(-600), 108);
});

test('OnScrollDown: the same distance downwards, and a scroll up takes it away', () => {
  const down = bar(CYLTabBarMinimizeBehavior.OnScrollDown);
  assert.equal(down.scroll(96), -1);
  assert.equal(down.scroll(-48), -1);
  assert.equal(down.scroll(600), 60);
});

test('a Liquid Glass bar minimizes after the difference between the capsule and the ball and 16 vp', () => {
  assert.equal(bar(CYLTabBarMinimizeBehavior.OnScrollDown, true).scroll(600), 36, '61 - 42 + 16 = 35');
  assert.equal(bar(CYLTabBarMinimizeBehavior.OnScrollUp, true).scroll(-600), 36);
});

test('the glide of the page that was left is not counted for the tab that comes', () => {
  const down = bar(CYLTabBarMinimizeBehavior.OnScrollDown);
  down.touch(TouchType.Down, 600);
  down.touch(TouchType.Move, 500);
  down.touch(TouchType.Up, 500);
  assert.equal(down.scroll(60), -1);
  down.controller.cylRestoreFromScroll();
  assert.equal(down.scroll(720), -1, 'the page glides on');
  assert.equal(down.controller.cylScrolled, 0);
  clock.now += 700;
  assert.equal(down.scroll(600), 108, 'the next scroll starts from 0');
});

test('a finger that moves back brings the bar back in both directions and styles, the other way it does not', () => {
  for (const glass of [false, true]) {
    for (const [behavior, back] of [[CYLTabBarMinimizeBehavior.OnScrollDown, 60], [CYLTabBarMinimizeBehavior.OnScrollUp, -60]]) {
      const hidden = bar(behavior, glass);
      hidden.controller.cylSetScrollHidden(true);
      hidden.touch(TouchType.Down, 400);
      hidden.touch(TouchType.Move, 400 - back);
      assert.equal(hidden.controller.hidden, true, `${behavior}, glass ${glass}: the way that hides it`);
      hidden.touch(TouchType.Down, 400);
      hidden.touch(TouchType.Move, 400 + back);
      assert.equal(hidden.controller.hidden, false, `${behavior}, glass ${glass}: back`);
    }
  }
});

// [EN] `cyl_reportScroll` from the source over a stand-in for AppStorage that hands the value to the bar, as `@StorageProp` with `@Watch` does; a report every 16 ms, without a finger.
// [CN] 从源码取出的 `cyl_reportScroll`，使用 AppStorage 的替身：把值交给 TabBar，与带 `@Watch` 的 `@StorageProp` 相同；每 16 毫秒报告一次，没有手指。
function reporter(controller) {
  const lines = sourceLines('CYLTabBarController.ets');
  const start = lines.findIndex((line) => line.startsWith('export function cyl_reportScroll('));
  const code = stripTypeScriptTypes(lines.slice(start, lines.indexOf('}', start) + 1).join('\n').replace('export ', ''));
  const stored = [];
  const AppStorage = {
    setOrCreate(key, value) {
      stored.push([key, value]);
      controller.scrollDelta = value;
      controller.cylOnScroll();
    },
  };
  const cyl_reportScroll = new Function('AppStorage', 'CYLScrollStorageKey', `let cylScrollCounter = 0;\n${code}\nreturn cyl_reportScroll;`)(AppStorage, 'cyl_scrollDelta');
  return {
    stored,
    times(count, ...report) {
      for (let i = 0; i < count; i++) {
        clock.now += 16;
        cyl_reportScroll(...report);
      }
      return controller.hidden;
    },
  };
}

test('a movement past the edge neither hides the bar nor brings it back, and is not part of the distance', () => {
  for (const [behavior, way] of [[CYLTabBarMinimizeBehavior.OnScrollDown, 12], [CYLTabBarMinimizeBehavior.OnScrollUp, -12]]) {
    const { controller } = bar(behavior);
    const page = reporter(controller);
    assert.equal(page.times(8, way), false, `${behavior}: 96 of 100 vp`);
    assert.equal(page.times(20, way, true), false, `${behavior}: past the edge, the way that hides the bar`);
    assert.equal(page.times(20, -way, true), false);
    assert.equal(page.times(1, way), true, `${behavior}: the distance went on where it was`);
    assert.equal(page.times(20, -way, true), true, `${behavior}: past the edge, the way back`);
    assert.equal(page.times(1, -way, false), false, `${behavior}: a scroll back`);
  }
});

test('one argument, undefined and false are the same report: without a finger a bounce brings the bar back', () => {
  const [one, unset, off] = [[], [undefined], [false]].map((argument) => {
    const { controller } = bar(CYLTabBarMinimizeBehavior.OnScrollDown);
    const page = reporter(controller);
    assert.equal(page.times(20, 12, ...argument), true);
    assert.equal(page.times(1, -12, ...argument), false);
    return page.stored;
  });
  assert.deepEqual(one.slice(0, 2), [['cyl_scrollDelta', 12.0001], ['cyl_scrollDelta', 12.0002]]);
  assert.deepEqual(one.at(-1), ['cyl_scrollDelta', -12.0021]);
  assert.deepEqual(unset, one);
  assert.deepEqual(off, one);
});

// [EN] A List that a mouse wheel moves, 40 vp a step, as far as it can scroll: `extra` vp while the bar is shown, less while it is hidden, because the page is higher then. When the bar hides near the end, the List is past its
//      new end and moves back by itself, which it reports like a scroll. It reports with the example in the comment of `cyl_reportScroll`, or with one argument. Returns how often the bar changed.
// [CN] 由鼠标滚轮移动的 List，每步 40 vp，直到不能再滚动：TabBar 显示时可滚动 `extra` vp，隐藏时页面更高，因此更少。TabBar 在末尾附近隐藏时，List 已越过新的末尾并自行移回，它像滚动一样报告该移动。
//      使用 `cyl_reportScroll` 注释中的示例报告，或只传一个参数。返回 TabBar 变化的次数。
function wheelList(extra, gain, example) {
  const { controller } = bar(CYLTabBarMinimizeBehavior.OnScrollDown, false, gain);
  const page = reporter(controller);
  const comment = readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8').split(/\r?\n/).filter((line) => line.startsWith(' *          ')).map((line) => line.slice(12));
  const start = comment.findIndex((line) => line.includes('.onDidScroll((offset: number) => {'));
  assert.ok(start > 0, 'the example is in the comment');
  const code = stripTypeScriptTypes(`(cyl_reportScroll) => function (offset: number) {\n${comment.slice(start + 1, comment.findIndex((line, index) => index > start && line.trim() === '})')).join('\n')}\n}`);
  let offset = 0;
  let changes = 0;
  const range = () => extra - (controller.hidden ? gain : 0);
  const list = { edge: -1, scroller: { currentOffset: () => ({ yOffset: offset }), isAtEnd: () => offset >= range() } };
  const report = (0, eval)(code)((...told) => page.times(1, ...told));
  const move = (to) => {
    const delta = to - offset;
    if (delta === 0) {
      return;
    }
    offset = to;
    const before = controller.hidden;
    if (example) {
      report.call(list, delta);
    } else {
      page.times(1, delta);
    }
    changes += controller.hidden === before ? 0 : 1;
    move(Math.min(offset, range()));
  };
  return {
    controller,
    wheel(steps, step) {
      for (let i = 0; i < steps; i++) {
        clock.now += 200;
        move(Math.max(0, Math.min(range(), offset + step)));
      }
      return changes;
    },
  };
}

test('the example of cyl_reportScroll: a List that corrects itself after the bar is hidden does not bring the bar back, a scroll up does', () => {
  for (const [step, name] of [[-40, 'a scroll up'], [-80, 'a scroll up that ends at the start']]) {
    const told = wheelList(130, 84, true);
    assert.equal(told.wheel(10, 40), 1);
    assert.equal(told.controller.hidden, true);
    assert.equal(told.wheel(1, step), 2, name);
    assert.equal(told.controller.hidden, false, name);
  }
  assert.equal(wheelList(130, 84, false).wheel(10, 40), 8, 'with one argument the bar flickers');
});

test('the slots and the plus button expand the ball through the restore, so a page that glides on does not minimize it again', () => {
  const text = sourceLines('CYLTabBarController.ets').map((line) => line.trim()).filter((line) => line !== '').join('\n');
  assert.equal(text.split('if (this.cylGlassMinimized()) {\nthis.cylRestoreFromScroll();\n').length - 1, 3, 'a tab, the plus button and the ball itself');
  assert.equal(text.includes('cylSetGlassCollapsed(false)'), false);
});

// [EN] Node does not load the .ets, so the use in the controller is pinned as text; the screen is checked by CYLScrollHidePages.test.ets. [CN] Node 不加载 .ets，因此以文本钉住控制器中的使用；屏幕上的结果由 CYLScrollHidePages.test.ets 检查。
test('the controller adds up the reports, starts again at a tab change and asks before it hides the bar', () => {
  const text = sourceLines('CYLTabBarController.ets').map((line) => line.trim()).filter((line) => line !== '').join('\n');
  const onScroll = text.slice(text.indexOf('cylOnScroll(): void {'), text.indexOf('private cylScrollBehavior()'));
  const added = onScroll.indexOf('this.cylScrolled = cylScrollLowerBound(this.cylScrolled, byUser && this.cylScrollFinger.mayHide() ? way : Math.min(0, way));');
  assert.ok(added > 0 && added < onScroll.indexOf('return;'), 'before any return');
  assert.match(onScroll, /const byUser = this\.cylScrollFinger\.report\(delta, Date\.now\(\)\);/);
  assert.match(onScroll, /if \(!byUser \|\| Math\.abs\(delta\) < 2\) \{\nreturn;/);
  assert.match(onScroll, /if \(hidden && \(Date\.now\(\) < this\.cylIgnoreScrollUntil \|\| !this\.cylScrollFinger\.mayHide\(\) \|\| !cylScrollMayHide\(this\.cylScrolled, this\.cylHiddenGain\(\)\)\)\) \{\nreturn;/);
  const onIndex = text.slice(text.indexOf('cylOnSelectedIndexChange(): void {'), text.indexOf('cylOnTabBarHiddenChange(): void {'));
  assert.match(onIndex, /this\.cylRestoreFromScroll\(\);/, 'a tab change restores the bar, which starts the distance again');
});

test('the controller tells the finger on the pages and a restore to the scroll logic', () => {
  const text = sourceLines('CYLTabBarController.ets').map((line) => line.trim()).filter((line) => line !== '').join('\n');
  const onTouch = text.slice(text.indexOf('private cylOnPagesTouch('), text.indexOf('private cylSetScrollHidden('));
  assert.match(onTouch, /if \(event\.type === TouchType\.Down \|\| finger\.id !== this\.cylPagesTouchId\) \{[^}]*this\.cylScrollFinger\.start\(finger\.windowX, finger\.windowY\);\n\}/);
  assert.match(onTouch, /if \(event\.type === TouchType\.Move\) \{\nthis\.cylScrollFinger\.move\(finger\.windowX, finger\.windowY\);\n\} else if \(event\.type === TouchType\.Up \|\| event\.type === TouchType\.Cancel\) \{\nthis\.cylScrollFinger\.end\(Date\.now\(\)\);\n\}/);
  const restore = text.slice(text.indexOf('cylRestoreFromScroll(): void {'), text.indexOf('cylOnSelectRequest(): void {'));
  assert.match(restore, /this\.cylScrolled = 0;/);
  assert.match(restore, /this\.cylScrollFinger\.hold\(\);/);
});
