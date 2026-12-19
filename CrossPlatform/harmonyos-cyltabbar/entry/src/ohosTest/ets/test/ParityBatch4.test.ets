import { describe, it, expect } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { display } from '@kit.ArkUI';
import { cylBounds, cylCount, cylExpect, cylExpectNear, cylOpenScreen, cylText } from './ParityTestSupport';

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
 * [EN] `CYLAnimatedItemView.shouldBeginDrag` (veto) and `onItemDragEndWithCancel`. The entry app's page `testability/pages/ParityBatch4`
 *      (pages/ParityBatch4) counts what each draggable item reports; this suite drags every item with the UI driver and reads the counts.
 *      Whether a vertical swipe that starts on an item still scrolls the parent Scroll was tried on the emulator and is NOT tested: the swipe over a label scrolled the page once, a swipe over any item (with or without a veto) moved it by 0 px, and the result changed with the scroll position the earlier cases left. The `cancelled` true path (the system cancels the gesture) is not covered here: no case presses HOME or another system key during a drag.
 * [CN] `CYLAnimatedItemView.shouldBeginDrag`（否决）与 `onItemDragEndWithCancel`。entry 应用的 `testability/pages/ParityBatch4` 页面（pages/ParityBatch4）
 *      统计每个可拖动条目上报的内容；本套件用 UI 驱动拖动每个条目并读取计数。从子条目上开始的纵向滑动是否仍会滚动父 Scroll，曾在模拟器上尝试过，没有被测试：在标签上滑动曾使页面滚动一次，
 *      在任何条目上（无论有无否决）滑动使页面移动 0 px，结果还随之前用例留下的滚动位置而变。`cancelled` 为 true 的路径（系统取消手势）不在此覆盖：没有任何用例在拖动期间按 HOME 或其他系统按键。
 */
export default function parityBatch4Test() {
  describe('ParityBatch4', () => {
    it('a drag with no veto begins, moves and ends with cancelled false', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const text = await cylDragItem(driver, 'unset', 60);
      expect(cylCount(text, 'starts')).assertEqual(1);
      expect(cylCount(text, 'moves') >= 1).assertTrue();
      expect(cylCount(text, 'ends')).assertEqual(1);
      expect(cylCount(text, 'endsWithCancel')).assertEqual(1);
      expect(text.indexOf('cancelled false') >= 0).assertTrue();
      cylExpectLastDelta('no veto', text, 60);
      done();
    });

    it('a veto that answers true lets the drag begin and is asked once', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const text = await cylDragItem(driver, 'allow', 60);
      expect(cylCount(text, 'asked')).assertEqual(1);
      expect(cylCount(text, 'starts')).assertEqual(1);
      expect(cylCount(text, 'ends')).assertEqual(1);
      expect(text.indexOf('cancelled false') >= 0).assertTrue();
      cylExpectLastDelta('veto true', text, 60);
      done();
    });

    it('a veto that answers false stops the drag: no start, no move, no end', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const text = await cylDragItem(driver, 'deny');
      expect(cylCount(text, 'asked')).assertEqual(1);
      expect(cylCount(text, 'starts')).assertEqual(0);
      expect(cylCount(text, 'moves')).assertEqual(0);
      expect(cylCount(text, 'ends')).assertEqual(0);
      expect(cylCount(text, 'endsWithCancel')).assertEqual(0);
      done();
    });

    it('a veto that throws stops the drag too', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const text = await cylDragItem(driver, 'throw');
      expect(cylCount(text, 'asked')).assertEqual(1);
      expect(cylCount(text, 'starts')).assertEqual(0);
      expect(cylCount(text, 'ends')).assertEqual(0);
      done();
    });
  });
}
