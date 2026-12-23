import { describe, it, expect } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { display } from '@kit.ArkUI';
import { cylBounds, cylCount, cylExpect, cylOpenScreen, cylText } from './ParityTestSupport';

/**
 * [EN] How much the field `field` grew from the text `before` to the text `after`. The page's counts only go up within one page instance; a case reads `before` after `cylOpenScreen` because a page opened again starts at 0.
 * [CN] 字段 `field` 从文字 `before` 到文字 `after` 增加了多少。页面的计数在同一个页面实例内只增不减；用例在 `cylOpenScreen` 之后读取 `before`，因为再次打开的页面从 0 开始。
 */
function cylGrew(before: string, after: string, field: string): number {
  return cylCount(after, field) - cylCount(before, field);
}

/**
 * [EN] Asserts what one drag of an item with a veto did, from the label text `from` to the label text `to`: the veto was asked once. With `begun` true, `starts`, `ends` and `endsWithCancel` each grew by one and `moves` grew;
 *      with `begun` false none of these four grew. `endsWithCancel` counts the calls of `onItemDragEndWithCancel`.
 * [CN] 断言一次拖动对有否决条目产生的影响，从标签文字 `from` 到标签文字 `to`：否决被询问一次。`begun` 为 true 时，`starts`、`ends`、`endsWithCancel` 各增加一，`moves` 增加；
 *      `begun` 为 false 时这四个计数都没有增加。`endsWithCancel` 统计 `onItemDragEndWithCancel` 的调用次数。
 */
function cylExpectOneDrag(which: string, from: string, to: string, begun: boolean): void {
  cylExpect(`${which} drag: asked once`, cylGrew(from, to, 'asked') === 1, `asked grew by ${cylGrew(from, to, 'asked')}`);
  cylExpect(`${which} drag: starts`, cylGrew(from, to, 'starts') === (begun ? 1 : 0), `starts grew by ${cylGrew(from, to, 'starts')}`);
  cylExpect(`${which} drag: moves`, begun ? cylGrew(from, to, 'moves') >= 1 : cylGrew(from, to, 'moves') === 0, `moves grew by ${cylGrew(from, to, 'moves')}`);
  cylExpect(`${which} drag: ends`, cylGrew(from, to, 'ends') === (begun ? 1 : 0), `ends grew by ${cylGrew(from, to, 'ends')}`);
  cylExpect(`${which} drag: endsWithCancel`, cylGrew(from, to, 'endsWithCancel') === (begun ? 1 : 0), `endsWithCancel grew by ${cylGrew(from, to, 'endsWithCancel')}`);
}

/**
 * [EN] Drags the item `name` to the right by 200 px and down by `downPx` px, and returns its label's text. The gesture is one `driver.drag` at 300 px/s, which this file calls a swipe. A swipe that is expected to begin a drag goes down by a little (`downPx` 60): the drag runs through `parallelGesture`,
 *      so a large vertical part could also scroll the parent Scroll. A swipe that is expected to begin none (the veto answers false or throws, or the item is not enabled) passes no `downPx` and stays horizontal.
 * [CN] 把条目 `name` 向右拖动 200 px、向下拖动 `downPx` px，并返回其标签文字。手势是一次速度为 300 px/s 的 `driver.drag`，本文件称之为滑动。预期会开始拖动的滑动稍向下（`downPx` 为 60）：拖动经由 `parallelGesture`，较大的纵向分量也可能滚动父 Scroll。
 *      预期不会开始拖动的滑动（否决返回 false 或抛出异常，或条目未启用）不传 `downPx`，保持水平。
 */
async function cylDragItem(driver: Driver, name: string, downPx: number = 0): Promise<string> {
  try {
    const bounds = await cylBounds(driver, `cyl-p4-${name}-item`);
    const y = Math.round((bounds.top + bounds.bottom) / 2);
    await driver.drag(Math.round(bounds.left + 10), y, Math.round(bounds.left + 210), y + downPx, 300);
    await driver.delayMs(600);
    const text = await cylText(driver, `cyl-p4-${name}`);
    console.info(`[ParityBatch4] ${name}: ${text}`);
    return text;
  } catch (error) {
    console.error(`[ParityBatch4] cylDragItem ${name} threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] Asserts the last dx / dy the item reported (vp) match the drag of 200 px to the right and `downPx` px down. [CN] 断言条目上报的最后 dx / dy（vp）与向右 200 px、向下 `downPx` px 的拖动一致。 */
function cylExpectLastDelta(name: string, text: string, downPx: number): void {
  try {
    const density = display.getDefaultDisplaySync().densityPixels;
    const dx = Number(/lastDx (-?\d+)/.exec(text)?.[1]);
    const dy = Number(/lastDy (-?\d+)/.exec(text)?.[1]);
    // [EN] The page rounds to whole vp and the driver's end point is not exact, so the tolerance is 15% of the distance + 3 vp. [CN] 页面取整到 vp，且驱动的终点不精确，因此容差为距离的 15% + 3 vp。
    cylExpect(`${name}: the last dx is about 200 px`, Number.isFinite(dx) && Math.abs(dx - 200 / density) <= 200 / density * 0.15 + 3, `dx ${dx} vp (200 px = ${200 / density} vp)`);
    cylExpect(`${name}: the last dy is about ${downPx} px`, Number.isFinite(dy) && Math.abs(dy - downPx / density) <= downPx / density * 0.15 + 3, `dy ${dy} vp (${downPx} px = ${downPx / density} vp)`);
  } catch (error) {
    console.error(`[ParityBatch4] cylExpectLastDelta ${name} threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] `CYLAnimatedItemView.shouldBeginDrag` (veto) and `onItemDragEndWithCancel`. The page, the fixture page `testability/pages/ParityBatch4` of the ohosTest module (it shows the entry app's demo content in the test ability's window),
 *      counts what each item reports; this suite drags every item with the UI driver and reads the counts.
 *      Whether a vertical swipe that starts on an item still scrolls the parent Scroll is NOT tested here. The `cancelled` true path (the system cancels the gesture) is not covered here: no case presses HOME or another system key during a drag.
 * [CN] `CYLAnimatedItemView.shouldBeginDrag`（否决）与 `onItemDragEndWithCancel`。该页，即 ohosTest 模块的夹具页面 `testability/pages/ParityBatch4`（在测试 ability 的窗口中显示 entry 应用的演示内容），
 *      统计每个条目上报的内容；本套件用 UI 驱动拖动每个条目并读取计数。从子条目上开始的纵向滑动是否仍会滚动父 Scroll，在此没有被测试。`cancelled` 为 true 的路径（系统取消手势）不在此覆盖：没有任何用例在拖动期间按 HOME 或其他系统按键。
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

    it('a veto that answers true lets each of two drags begin, move and end, is asked once per drag, and the last drag reports cancelled false and a delta of about 200 x 60 px', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const before = await cylText(driver, 'cyl-p4-allow');
      const first = await cylDragItem(driver, 'allow', 60);
      const text = await cylDragItem(driver, 'allow', 60);
      // [EN] Per drag: the first drag from `before`, the second from the text after the first. [CN] 逐次断言：第一次拖动相对 `before`，第二次相对第一次之后的文字。
      cylExpectOneDrag('first', before, first, true);
      cylExpectOneDrag('second', first, text, true);
      expect(text.indexOf('cancelled false') >= 0).assertTrue();
      cylExpectLastDelta('veto true', text, 60);
      done();
    });

    it('a veto that answers false stops each of two drags: asked once per drag, no start, no move, no end', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const before = await cylText(driver, 'cyl-p4-deny');
      const first = await cylDragItem(driver, 'deny');
      const text = await cylDragItem(driver, 'deny');
      cylExpectOneDrag('first', before, first, false);
      cylExpectOneDrag('second', first, text, false);
      done();
    });

    it('a veto that throws stops the drag too, and a drag of an item without a veto still works afterwards', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const beforeThrow = await cylText(driver, 'cyl-p4-throw');
      const beforeUnset = await cylText(driver, 'cyl-p4-unset');
      const thrown = await cylDragItem(driver, 'throw');
      expect(cylGrew(beforeThrow, thrown, 'asked')).assertEqual(1);
      expect(cylGrew(beforeThrow, thrown, 'starts')).assertEqual(0);
      expect(cylGrew(beforeThrow, thrown, 'moves')).assertEqual(0);
      expect(cylGrew(beforeThrow, thrown, 'ends')).assertEqual(0);
      expect(cylGrew(beforeThrow, thrown, 'endsWithCancel')).assertEqual(0);
      // [EN] The second swipe is a real swipe of the item without a veto (`unset`): it must begin and end as usual. [CN] 第二次滑动是对没有否决的条目（`unset`）的真实滑动：它必须照常开始与结束。
      const unsetAfter = await cylDragItem(driver, 'unset', 60);
      expect(cylGrew(beforeUnset, unsetAfter, 'starts')).assertEqual(1);
      expect(cylGrew(beforeUnset, unsetAfter, 'ends')).assertEqual(1);
      expect(cylGrew(beforeUnset, unsetAfter, 'endsWithCancel')).assertEqual(1);
      done();
    });

    it('dragMovesView true without isDragEnabled: the swipe reaches the item (one touch-down) and starts no drag, and the item is back where it was afterwards, while a swipe of an enabled item without a veto on the same page does start one', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const beforeText = await cylText(driver, 'cyl-p4-nodrag');
      const beforeControl = await cylText(driver, 'cyl-p4-unset');
      const beforeBounds = await cylBounds(driver, 'cyl-p4-nodrag-item');
      const text = await cylDragItem(driver, 'nodrag');
      // [EN] The swipe reached the item when `touches` (the touch-down events the page counts on this item) grew by exactly 1 for the one swipe; the detection of a drag is the counts of the four fields `starts`, `moves`, `ends` and `endsWithCancel`, which must not grow. The bounds are read before and after the swipe and never during it, and they are those of the outer `__Common__` node that carries the id, which do not include the item's `translate` (seen in layout dumps of an item built the same way); so the comparison finds neither an item that is left displaced nor one that follows the finger and then springs back. That the item does not move rests on the four counts and on the code. The swipe has no vertical part (`downPx` stays 0): a vertical part could scroll the parent Scroll and move the item. [CN] 滑动到达了条目的依据是 `touches`（页面在该条目上统计的按下事件）因这一次滑动恰好增加 1；拖动的检测依据是 `starts`、`moves`、`ends`、`endsWithCancel` 四个字段的计数不得增加。边界在滑动之前与之后读取，滑动期间不读取，并且读取的是带有该 id 的外层 `__Common__` 节点的边界，它不包含条目的 `translate`（见于构造相同的条目的布局转储）；所以这个比较既发现不了停留在偏移位置的条目，也发现不了跟随手指之后又回弹的条目。条目没有移动，依据的是四个计数与代码。该滑动没有纵向分量（`downPx` 保持为 0）：纵向分量可能滚动父 Scroll 并移动条目。
      const afterBounds = await cylBounds(driver, 'cyl-p4-nodrag-item');
      cylExpect('not enabled: the swipe reaches the item (one touch-down)', cylGrew(beforeText, text, 'touches') === 1, `touches grew by ${cylGrew(beforeText, text, 'touches')}`);
      for (const field of ['starts', 'moves', 'ends', 'endsWithCancel']) {
        cylExpect(`not enabled: ${field} stays`, cylGrew(beforeText, text, field) === 0, `${field} grew by ${cylGrew(beforeText, text, field)}`);
      }
      cylExpect('not enabled: the item is back where it was afterwards', afterBounds.left === beforeBounds.left && afterBounds.top === beforeBounds.top, `${beforeBounds.left}, ${beforeBounds.top} -> ${afterBounds.left}, ${afterBounds.top}`);
      // [EN] The control: a swipe of the item without a veto (`unset`), which is enabled, begins a drag. Its horizontal part is the same 200 px and it goes down 60 px. The control shows only that a swipe reaches an enabled item without a veto on this page. [CN] 对照：对没有否决且已启用的条目（`unset`）做滑动会开始拖动。它的水平部分同为 200 px，并向下 60 px。对照只说明滑动能够到达本页上已启用且没有否决的条目。
      const control = await cylDragItem(driver, 'unset', 60);
      cylExpect('control: an enabled item without a veto begins a drag', cylGrew(beforeControl, control, 'starts') === 1, `starts grew by ${cylGrew(beforeControl, control, 'starts')}`);
      done();
    });
  });
}
