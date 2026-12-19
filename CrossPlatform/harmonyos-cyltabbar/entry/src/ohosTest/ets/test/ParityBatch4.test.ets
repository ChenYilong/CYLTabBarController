import { describe, it, expect } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { display } from '@kit.ArkUI';
import { cylBounds, cylCount, cylExpect, cylOpenScreen, cylText } from './ParityTestSupport';

/**
 * [EN] How much the field `field` of the item `name`'s label grew from the text `before` to the text `after`. The page's counts only ever go up and are never reset, and a case does not
 *      reopen the page when its probe label is on screen, so a case compares the counts of its own drags instead of reading absolute values.
 * [CN] 条目 `name` 的标签中字段 `field` 从文字 `before` 到文字 `after` 增加了多少。页面的计数只增不减且从不重置，而探测标签在屏幕上时用例不会重新打开页面，所以用例比较自己拖动造成的计数变化，而不读取绝对值。
 */
function cylGrew(before: string, after: string, field: string): number {
  return cylCount(after, field) - cylCount(before, field);
}

/**
 * [EN] Drags the item `name` to the right by 200 px and down by `downPx` px, and returns its label's text. A vetoed drag stays horizontal, and a drag that
 *      is not vetoed goes down by a little (60 px): the drag runs through `parallelGesture`, so a large vertical part could also scroll the parent Scroll.
 * [CN] 把条目 `name` 向右拖动 200 px、向下拖动 `downPx` px，并返回其标签文字。被否决的拖动保持水平；未被否决的拖动稍向下（60 px）：拖动经由 `parallelGesture`，较大的纵向分量也可能滚动父 Scroll。
 */
async function cylDragItem(driver: Driver, name: string, downPx: number = 0): Promise<string> {
  const bounds = await cylBounds(driver, `cyl-p4-${name}-item`);
  const y = Math.round((bounds.top + bounds.bottom) / 2);
  await driver.drag(Math.round(bounds.left + 10), y, Math.round(bounds.left + 210), y + downPx, 300);
  await driver.delayMs(600);
  const text = await cylText(driver, `cyl-p4-${name}`);
  console.info(`[ParityBatch4] ${name}: ${text}`);
  return text;
}

/** [EN] Asserts the last dx / dy the item reported (vp) match the drag of 200 px to the right and `downPx` px down. [CN] 断言条目上报的最后 dx / dy（vp）与向右 200 px、向下 `downPx` px 的拖动一致。 */
function cylExpectLastDelta(name: string, text: string, downPx: number): void {
  const density = display.getDefaultDisplaySync().densityPixels;
  const dx = Number(/lastDx (-?\d+)/.exec(text)?.[1]);
  const dy = Number(/lastDy (-?\d+)/.exec(text)?.[1]);
  // [EN] The page rounds to whole vp; the driver stops about one frame short of 200 px, so 15% + 3 vp. [CN] 页面取整到 vp；驱动可能差约一帧，因此容差为 15% + 3 vp。
  cylExpect(`${name}: the last dx is about 200 px`, Number.isFinite(dx) && Math.abs(dx - 200 / density) <= 200 / density * 0.15 + 3, `dx ${dx} vp (200 px = ${200 / density} vp)`);
  cylExpect(`${name}: the last dy is about ${downPx} px`, Number.isFinite(dy) && Math.abs(dy - downPx / density) <= downPx / density * 0.15 + 3, `dy ${dy} vp (${downPx} px = ${downPx / density} vp)`);
}

/**
 * [EN] `CYLAnimatedItemView.shouldBeginDrag` (veto) and `onItemDragEndWithCancel`. The page, the fixture page `testability/pages/ParityBatch4` of the ohosTest module (it shows the entry app's demo content in the test ability's window),
 *      counts what each draggable item reports; this suite drags every item with the UI driver and reads the counts.
 *      Whether a vertical swipe that starts on an item still scrolls the parent Scroll is NOT tested here. The `cancelled` true path (the system cancels the gesture) is not covered here: no case presses HOME or another system key during a drag.
 * [CN] `CYLAnimatedItemView.shouldBeginDrag`（否决）与 `onItemDragEndWithCancel`。该页，即 ohosTest 模块的夹具页面 `testability/pages/ParityBatch4`（在测试 ability 的窗口中显示 entry 应用的演示内容），
 *      统计每个可拖动条目上报的内容；本套件用 UI 驱动拖动每个条目并读取计数。从子条目上开始的纵向滑动是否仍会滚动父 Scroll，在此没有被测试。`cancelled` 为 true 的路径（系统取消手势）不在此覆盖：没有任何用例在拖动期间按 HOME 或其他系统按键。
 */
export default function parityBatch4Test() {
  describe('ParityBatch4', () => {
    it('a drag with no veto begins, moves and ends with cancelled false', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const before = await cylText(driver, 'cyl-p4-unset');
      const text = await cylDragItem(driver, 'unset', 60);
      expect(cylGrew(before, text, 'starts')).assertEqual(1);
      expect(cylGrew(before, text, 'moves') >= 1).assertTrue();
      expect(cylGrew(before, text, 'ends')).assertEqual(1);
      expect(cylGrew(before, text, 'endsWithCancel')).assertEqual(1);
      expect(text.indexOf('cancelled false') >= 0).assertTrue();
      cylExpectLastDelta('no veto', text, 60);
      done();
    });

    it('a veto that answers true lets each of two drags begin, move and end, and is asked once per drag', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const before = await cylText(driver, 'cyl-p4-allow');
      await cylDragItem(driver, 'allow', 60);
      const text = await cylDragItem(driver, 'allow', 60);
      expect(cylGrew(before, text, 'asked')).assertEqual(2);
      expect(cylGrew(before, text, 'starts')).assertEqual(2);
      expect(cylGrew(before, text, 'moves') >= 2).assertTrue();
      expect(cylGrew(before, text, 'ends')).assertEqual(2);
      expect(cylGrew(before, text, 'endsWithCancel')).assertEqual(2);
      expect(text.indexOf('cancelled false') >= 0).assertTrue();
      cylExpectLastDelta('veto true', text, 60);
      done();
    });

    it('a veto that answers false stops each of two drags: asked once per drag, no start, no move, no end', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const before = await cylText(driver, 'cyl-p4-deny');
      await cylDragItem(driver, 'deny');
      const text = await cylDragItem(driver, 'deny');
      expect(cylGrew(before, text, 'asked')).assertEqual(2);
      expect(cylGrew(before, text, 'starts')).assertEqual(0);
      expect(cylGrew(before, text, 'moves')).assertEqual(0);
      expect(cylGrew(before, text, 'ends')).assertEqual(0);
      expect(cylGrew(before, text, 'endsWithCancel')).assertEqual(0);
      done();
    });

    it('a veto that throws stops the drag too, and a drag of the next item still works afterwards', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const beforeThrow = await cylText(driver, 'cyl-p4-throw');
      const beforeNext = await cylText(driver, 'cyl-p4-unset');
      const thrown = await cylDragItem(driver, 'throw');
      expect(cylGrew(beforeThrow, thrown, 'asked')).assertEqual(1);
      expect(cylGrew(beforeThrow, thrown, 'starts')).assertEqual(0);
      expect(cylGrew(beforeThrow, thrown, 'moves')).assertEqual(0);
      expect(cylGrew(beforeThrow, thrown, 'ends')).assertEqual(0);
      expect(cylGrew(beforeThrow, thrown, 'endsWithCancel')).assertEqual(0);
      // [EN] The second swipe is a real swipe of the next item, an item without a veto: it must begin and end as usual. [CN] 第二次滑动是对下一个条目（没有否决）的真实滑动：它必须照常开始与结束。
      const next = await cylDragItem(driver, 'unset', 60);
      expect(cylGrew(beforeNext, next, 'starts')).assertEqual(1);
      expect(cylGrew(beforeNext, next, 'ends')).assertEqual(1);
      expect(cylGrew(beforeNext, next, 'endsWithCancel')).assertEqual(1);
      done();
    });

    it('dragMovesView true without isDragEnabled: the swipe starts no drag and the item is where it was, while a swipe of an enabled item on the same page does start one', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const beforeText = await cylText(driver, 'cyl-p4-nodrag');
      const beforeBounds = await cylBounds(driver, 'cyl-p4-nodrag-item');
      const beforeControl = await cylText(driver, 'cyl-p4-unset');
      const text = await cylDragItem(driver, 'nodrag', 60);
      // [EN] Only the callbacks and the bounds after the swipe are read: the driver cannot read while a swipe runs, so the item's place during the swipe is not sampled. [CN] 只读取回调计数与滑动之后的边界：驱动在滑动进行时不能读取，所以滑动期间条目的位置没有采样。
      const afterBounds = await cylBounds(driver, 'cyl-p4-nodrag-item');
      for (const field of ['starts', 'moves', 'ends', 'endsWithCancel']) {
        cylExpect(`not enabled: ${field} stays`, cylGrew(beforeText, text, field) === 0, `${field} grew by ${cylGrew(beforeText, text, field)}`);
      }
      cylExpect('not enabled: the item is where it was', afterBounds.left === beforeBounds.left && afterBounds.top === beforeBounds.top, `${beforeBounds.left}, ${beforeBounds.top} -> ${afterBounds.left}, ${afterBounds.top}`);
      // [EN] The control: the same kind of swipe on an enabled item begins a drag, so the swipe of the first item did not stay silent because the swipes do not reach items. [CN] 对照：对已启用的条目做同样的滑动会开始拖动，所以第一个条目的滑动没有回调并不是因为滑动到不了条目。
      const control = await cylDragItem(driver, 'unset', 60);
      cylExpect('control: an enabled item begins a drag', cylGrew(beforeControl, control, 'starts') === 1, `starts grew by ${cylGrew(beforeControl, control, 'starts')}`);
      done();
    });
  });
}
