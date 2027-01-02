import { describe, it, expect } from '@ohos/hypium';
import { Driver, Point, Rect } from '@kit.TestKit';
import { display } from '@kit.ArkUI';
import { cylBounds, cylClick, cylContinueScreen, cylCount, cylExpect, cylOpenScreen, cylText } from './ParityTestSupport';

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

/** [EN] A fresh batch 4 page: the probe id is never on screen, so the page is always replaced, with its counts at 0 and no scroll. [CN] 全新的批次 4 页面：探测 id 永远不在屏幕上，因此页面总是被替换，计数为 0 且未滚动。 */
async function cylFreshPage(): Promise<Driver> {
  return await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-fresh');
}

/**
 * [EN] The bounds of `id` after scrolling it out of the bottom of the screen: `cylBounds` stops as soon as the component is barely
 *      visible, where a swipe could be taken by the system.
 * [CN] 把 `id` 从屏幕底部滚上来之后的边界：组件刚一可见 `cylBounds` 就停止查找，那里的滑动可能被系统截走。
 */
async function cylShown(driver: Driver, id: string): Promise<Rect> {
  try {
    const bounds = await cylBounds(driver, id);
    const size = await driver.getDisplaySize();
    if ((bounds.top + bounds.bottom) / 2 <= size.y * 0.7) {
      return bounds;
    }
    const x = Math.round(size.x * 0.97);
    await driver.swipe(x, Math.round(size.y * 0.7), x, Math.round(size.y * 0.3), 600);
    await driver.delayMs(800);
    return await cylBounds(driver, id);
  } catch (error) {
    console.error(`[ParityBatch4] cylShown threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] What one upward swipe did: how far the item's label went up (px) and the label text before and after. [CN] 一次向上滑动的结果：条目标签上移的距离（px）以及前后的标签文字。 */
interface CYLP4Swipe {
  up: number;
  before: string;
  after: string;
}

/** [EN] Swipes 300 px up, starting on the centre of the item `name`, on a fresh page, and prints what happened. [CN] 在全新页面上从条目 `name` 的中心向上滑动 300 px，并打印结果。 */
async function cylSwipeUpFrom(driver: Driver, name: string): Promise<CYLP4Swipe> {
  try {
    const before = await cylText(driver, `cyl-p4-${name}`);
    const item = await cylBounds(driver, `cyl-p4-${name}-item`);
    const top = (await cylBounds(driver, `cyl-p4-${name}`)).top;
    const x = Math.round((item.left + item.right) / 2);
    const y = Math.round((item.top + item.bottom) / 2);
    await driver.swipe(x, y, x, y - 300, 300);
    await driver.delayMs(800);
    const up = top - (await cylBounds(driver, `cyl-p4-${name}`)).top;
    const after = await cylText(driver, `cyl-p4-${name}`);
    console.info(`[ParityBatch4] swipe up from ${name}: the label went up ${up} px; ${after}`);
    return { up: up, before: before, after: after };
  } catch (error) {
    console.error(`[ParityBatch4] cylSwipeUpFrom threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] Swipes `distance` px to the right from `dx` px inside the left edge of `bounds`, then waits. [CN] 从 `bounds` 左边缘内 `dx` px 处向右滑动 `distance` px，然后等待。 */
async function cylSwipeRight(driver: Driver, bounds: Rect, dx: number, distance: number): Promise<void> {
  try {
    const y = Math.round((bounds.top + bounds.bottom) / 2);
    await driver.swipe(Math.round(bounds.left + dx), y, Math.round(bounds.left + dx + distance), y, 300);
    await driver.delayMs(800);
  } catch (error) {
    console.error(`[ParityBatch4] cylSwipeRight threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] `CYLAnimatedItemView.shouldBeginDrag` (veto) and `onItemDragEndWithCancel`. The page, the fixture page `testability/pages/ParityBatch4` of the ohosTest module (it shows the entry app's demo content in the test ability's window),
 *      counts what each item reports; this suite drags every item with the UI driver and reads the counts.
 *      The three cases with 'vertical swipe' in their title assert what iOS does with a parent scroll view; the item's pan is judged before it is
 *      recognised, so a swipe of an item whose drag is off or vetoed is expected to scroll the page (ran in `ohosTest` on `7dab8bf71`). The system-cancelled path (the system cancels the gesture) is not covered here: no case presses HOME or another system key during a drag.
 * [CN] `CYLAnimatedItemView.shouldBeginDrag`（否决）与 `onItemDragEndWithCancel`。该页，即 ohosTest 模块的夹具页面 `testability/pages/ParityBatch4`（在测试 ability 的窗口中显示 entry 应用的演示内容），
 *      统计每个条目上报的内容；本套件用 UI 驱动拖动每个条目并读取计数。标题含 'vertical swipe' 的三个用例按 iOS 在父滚动视图中的行为断言；条目的平移在识别之前先经过判定，因此拖动未启用或被否决的条目上的滑动预期会滚动页面（已随 `7dab8bf71` 的 `ohosTest` 运行）。系统取消手势的路径不在此覆盖：没有任何用例在拖动期间按 HOME 或其他系统按键。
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

    it('dragMovesView true without isDragEnabled: the swipe reaches the item (one touch-down) and starts no drag, and the title does not move during it, while a swipe of an enabled item without a veto on the same page does start one', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const beforeText = await cylText(driver, 'cyl-p4-nodrag');
      const beforeControl = await cylText(driver, 'cyl-p4-unset');
      const text = await cylDragItem(driver, 'nodrag');
      // [EN] The swipe reached the item when `touches` (the touch-down events the page counts on this item) grew by exactly 1; no drag began when `starts`, `moves`, `ends` and `endsWithCancel` did not grow. `maxShift` is the largest shift of the title during the swipe, read from the component tree, which includes the item's translate (a title that is not found reads NaN and fails). The swipe has no vertical part (`downPx` stays 0): a vertical part could scroll the parent Scroll and move the item. [CN] 滑动到达了条目的依据是 `touches`（页面在该条目上统计的按下事件）恰好增加 1；没有开始拖动的依据是 `starts`、`moves`、`ends`、`endsWithCancel` 没有增加。`maxShift` 是滑动期间标题的最大偏移，取自组件树，包含条目的位移（找不到标题时为 NaN，用例失败）。该滑动没有纵向分量（`downPx` 保持为 0）：纵向分量可能滚动父 Scroll 并移动条目。
      cylExpect('not enabled: the swipe reaches the item (one touch-down)', cylGrew(beforeText, text, 'touches') === 1, `touches grew by ${cylGrew(beforeText, text, 'touches')}`);
      for (const field of ['starts', 'moves', 'ends', 'endsWithCancel']) {
        cylExpect(`not enabled: ${field} stays`, cylGrew(beforeText, text, field) === 0, `${field} grew by ${cylGrew(beforeText, text, field)}`);
      }
      cylExpect('not enabled: the title does not move during the swipe', cylCount(text, 'maxShift') <= 2, `maxShift ${cylCount(text, 'maxShift')} px`);
      // [EN] The control: a swipe of the item without a veto (`unset`), which is enabled, begins a drag. Its horizontal part is the same 200 px and it goes down 60 px. The control shows only that a swipe reaches an enabled item without a veto on this page. [CN] 对照：对没有否决且已启用的条目（`unset`）做滑动会开始拖动。它的水平部分同为 200 px，并向下 60 px。对照只说明滑动能够到达本页上已启用且没有否决的条目。
      const control = await cylDragItem(driver, 'unset', 60);
      cylExpect('control: an enabled item without a veto begins a drag', cylGrew(beforeControl, control, 'starts') === 1, `starts grew by ${cylGrew(beforeControl, control, 'starts')}`);
      done();
    });

    it('a vetoed vertical swipe that starts on an item scrolls the parent Scroll', 0, async (done: Function) => {
      const swipe = await cylSwipeUpFrom(await cylFreshPage(), 'deny');
      cylExpect('vetoed: the page scrolls', swipe.up >= 150, `the label went up ${swipe.up} px`);
      cylExpect('vetoed: asked once', cylGrew(swipe.before, swipe.after, 'asked') === 1, `asked grew by ${cylGrew(swipe.before, swipe.after, 'asked')}`);
      cylExpect('vetoed: no start', cylGrew(swipe.before, swipe.after, 'starts') === 0, `starts grew by ${cylGrew(swipe.before, swipe.after, 'starts')}`);
      done();
    });

    it('a vertical swipe that starts on an item with drag off scrolls the parent Scroll', 0, async (done: Function) => {
      const swipe = await cylSwipeUpFrom(await cylFreshPage(), 'nodrag');
      cylExpect('drag off: the page scrolls', swipe.up >= 150, `the label went up ${swipe.up} px`);
      cylExpect('drag off: the swipe reached the item', cylGrew(swipe.before, swipe.after, 'touches') === 1, `touches grew by ${cylGrew(swipe.before, swipe.after, 'touches')}`);
      done();
    });

    it('control: a vertical swipe on an item whose drag begins does not scroll the parent Scroll', 0, async (done: Function) => {
      const swipe = await cylSwipeUpFrom(await cylFreshPage(), 'allow');
      cylExpect('allowed: the drag starts', cylGrew(swipe.before, swipe.after, 'starts') === 1, `starts grew by ${cylGrew(swipe.before, swipe.after, 'starts')}`);
      cylExpect('allowed: the drag moves', cylGrew(swipe.before, swipe.after, 'moves') >= 1, `moves grew by ${cylGrew(swipe.before, swipe.after, 'moves')}`);
      cylExpect('allowed: the page stays', Math.abs(swipe.up) <= 10, `the label went up ${swipe.up} px`);
      done();
    });

    it('a mouse wheel over a draggable item scrolls the page and begins no drag', 0, async (done: Function) => {
      const driver = await cylFreshPage();
      const before = await cylText(driver, 'cyl-p4-allow');
      const item = await cylBounds(driver, 'cyl-p4-allow-item');
      const top = (await cylBounds(driver, 'cyl-p4-allow')).top;
      const at: Point = { x: Math.round((item.left + item.right) / 2), y: Math.round((item.top + item.bottom) / 2) };
      await driver.mouseScroll(at, true, 3);
      await driver.delayMs(800);
      const up = top - (await cylBounds(driver, 'cyl-p4-allow')).top;
      const after = await cylText(driver, 'cyl-p4-allow');
      console.info(`[ParityBatch4] mouse wheel over allow: the label went up ${up} px; ${after}`);
      cylExpect('wheel: not asked', cylGrew(before, after, 'asked') === 0, `asked grew by ${cylGrew(before, after, 'asked')}`);
      cylExpect('wheel: no start', cylGrew(before, after, 'starts') === 0, `starts grew by ${cylGrew(before, after, 'starts')}`);
      cylExpect('wheel: the page scrolls', up > 10, `the label went up ${up} px`);
      done();
    });

    it('a drag that ends inside the item reports no tap', 0, async (done: Function) => {
      const driver = await cylFreshPage();
      const before = await cylText(driver, 'cyl-p4-unset');
      await cylSwipeRight(driver, await cylBounds(driver, 'cyl-p4-unset-item'), 10, 60);
      const dragged = await cylText(driver, 'cyl-p4-unset');
      cylExpect('drag inside: it starts', cylGrew(before, dragged, 'starts') === 1, `starts grew by ${cylGrew(before, dragged, 'starts')}`);
      cylExpect('drag inside: no tap', cylGrew(before, dragged, 'taps') === 0, `taps grew by ${cylGrew(before, dragged, 'taps')}`);
      await cylClick(driver, 'cyl-p4-unset-item');
      await driver.delayMs(500);
      const tapped = await cylText(driver, 'cyl-p4-unset');
      cylExpect('a tap afterwards is reported', cylGrew(dragged, tapped, 'taps') === 1, `taps grew by ${cylGrew(dragged, tapped, 'taps')}`);
      done();
    });

    it('a slow press on an item without onItemLongPress is a tap', 0, async (done: Function) => {
      const driver = await cylFreshPage();
      const item = await cylBounds(driver, 'cyl-p4-unset-item');
      const before = await cylText(driver, 'cyl-p4-unset');
      // [EN] Longer than a long press: iOS begins none without a long-press handler, so the release is a tap. [CN] 长于长按时间：没有长按处理时 iOS 不开始长按，因此抬起即为点击。
      await driver.longClick(Math.round(item.left + 30), Math.round((item.top + item.bottom) / 2));
      await driver.delayMs(600);
      const after = await cylText(driver, 'cyl-p4-unset');
      cylExpect('slow press: one tap, no drag', cylGrew(before, after, 'taps') === 1 && cylGrew(before, after, 'starts') === 0, `${before} -> ${after}`);
      done();
    });

    // [EN] Setup for the tap case after it: keeps the page that the slow press case left (its `cyl-p4-unset` label is at the top, so the page is not loaded again), and scrolls the gesture item on screen, which is further down. [CN] 其后点击用例的准备：保留慢按用例留下的页面（其 `cyl-p4-unset` 标签在顶部，因此不再加载页面），并把位于更下方的手势条目滚到屏幕上。
    it('a page with the gesture item shown for the tap case', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const item = await cylShown(driver, 'cyl-p4-gestures-item');
      cylExpect('the gesture item is on screen for the tap case', item.bottom > item.top, `top ${item.top}, bottom ${item.bottom}`);
      done();
    });

    it('a tap calls its own callback once and no other', 0, async (done: Function) => {
      // [EN] Continues the page the setup case left with the gesture item shown: the probe is checked at once, without a reload. [CN] 继续准备用例留下、已显示手势条目的页面：探测条目立即检查，不重新加载。
      const driver = await cylContinueScreen('cyl-p4-gestures-item');
      const item = await cylShown(driver, 'cyl-p4-gestures-item');
      const x = Math.round(item.left + 30);
      const y = Math.round((item.top + item.bottom) / 2);
      const before = await cylText(driver, 'cyl-p4-gestures');
      await driver.click(x, y);
      await driver.delayMs(600);
      const after = await cylText(driver, 'cyl-p4-gestures');
      cylExpect('tap: taps only', cylGrew(before, after, 'taps') === 1 && cylGrew(before, after, 'longs') === 0 && cylGrew(before, after, 'accessory') === 0, `${before} -> ${after}`);
      done();
    });

    // [EN] The next two cases open the page that the case before left on screen: its gesture item is still shown, so the page is not loaded again and the search does not start from the top.
    //      Each reads its own `before`, so each also passes on a freshly loaded page. [CN] 接下来的两个用例打开前一个用例留在屏幕上的页面：其手势条目仍然显示，因此不重新加载页面，查找也不从顶部开始。
    //      每个用例都读取自己的 `before`，因此在重新加载的页面上同样通过。
    it('a long press calls its own callback once and no other', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-gestures-item');
      const item = await cylShown(driver, 'cyl-p4-gestures-item');
      const x = Math.round(item.left + 30);
      const y = Math.round((item.top + item.bottom) / 2);
      const before = await cylText(driver, 'cyl-p4-gestures');
      await driver.longClick(x, y);
      await driver.delayMs(600);
      const after = await cylText(driver, 'cyl-p4-gestures');
      cylExpect('long press: longs only', cylGrew(before, after, 'longs') === 1 && cylGrew(before, after, 'taps') === 0 && cylGrew(before, after, 'accessory') === 0, `${before} -> ${after}`);
      done();
    });

    it('an accessory tap calls its own callback once and no other', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-gestures-item');
      await cylShown(driver, 'cyl-p4-gestures-item');
      const before = await cylText(driver, 'cyl-p4-gestures');
      await cylClick(driver, 'cyl-p4-gestures-item-accessory');
      await driver.delayMs(600);
      const after = await cylText(driver, 'cyl-p4-gestures');
      cylExpect('accessory: accessory only', cylGrew(before, after, 'accessory') === 1 && cylGrew(before, after, 'taps') === 0 && cylGrew(before, after, 'longs') === 0, `${before} -> ${after}`);
      done();
    });

    it('a drag that starts on the accessory reports no accessory tap', 0, async (done: Function) => {
      const driver = await cylFreshPage();
      await cylShown(driver, 'cyl-p4-gestures-item');
      const before = await cylText(driver, 'cyl-p4-gestures');
      await cylSwipeRight(driver, await cylShown(driver, 'cyl-p4-gestures-item-accessory'), 10, 30);
      const dragged = await cylText(driver, 'cyl-p4-gestures');
      cylExpect('accessory drag: it starts', cylGrew(before, dragged, 'starts') === 1, `starts grew by ${cylGrew(before, dragged, 'starts')}`);
      cylExpect('accessory drag: no accessory tap', cylGrew(before, dragged, 'accessory') === 0, `accessory grew by ${cylGrew(before, dragged, 'accessory')}`);
      await cylClick(driver, 'cyl-p4-gestures-item-accessory');
      await driver.delayMs(500);
      const tapped = await cylText(driver, 'cyl-p4-gestures');
      cylExpect('an accessory tap afterwards is reported', cylGrew(dragged, tapped, 'accessory') === 1, `accessory grew by ${cylGrew(dragged, tapped, 'accessory')}`);
      done();
    });

    it('after a handled long press the same touch begins no drag', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-gestures-item');
      const item = await cylShown(driver, 'cyl-p4-gestures-item');
      const before = await cylText(driver, 'cyl-p4-gestures');
      const y = Math.round((item.top + item.bottom) / 2);
      // [EN] `driver.drag` holds a long press before it moves; `driver.swipe` does not. [CN] `driver.drag` 在移动前先长按；`driver.swipe` 不会。
      await driver.drag(Math.round(item.left + 10), y, Math.round(item.left + 110), y, 300);
      await driver.delayMs(800);
      const held = await cylText(driver, 'cyl-p4-gestures');
      cylExpect('held: a long press', cylGrew(before, held, 'longs') === 1, `longs grew by ${cylGrew(before, held, 'longs')}`);
      cylExpect('held: the veto is not asked and no drag starts', cylGrew(before, held, 'asked') === 0 && cylGrew(before, held, 'starts') === 0, `${before} -> ${held}`);
      done();
    });

    it('the next swipe after a handled long press starts a drag', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-gestures-item');
      const item = await cylShown(driver, 'cyl-p4-gestures-item');
      const y = Math.round((item.top + item.bottom) / 2);
      // [EN] The long press of the case before, without assertions of its own; the swipe below follows it. [CN] 前一个用例中的长按，本身不做断言；下面的滑动紧随其后。
      await driver.drag(Math.round(item.left + 10), y, Math.round(item.left + 110), y, 300);
      await driver.delayMs(800);
      const held = await cylText(driver, 'cyl-p4-gestures');
      await cylSwipeRight(driver, await cylShown(driver, 'cyl-p4-gestures-item'), 10, 100);
      const swiped = await cylText(driver, 'cyl-p4-gestures');
      cylExpect('the next swipe starts a drag', cylGrew(held, swiped, 'starts') === 1, `starts grew by ${cylGrew(held, swiped, 'starts')}`);
      done();
    });

    it('a countdown reports one start and at least one tick', 0, async (done: Function) => {
      // [EN] Opens on the gesture item the case before left on screen, so the count item (the next row) is found by a short search. [CN] 在前一个用例留在屏幕上的手势条目处打开，因此从紧邻的计数条目开始的查找很短。
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-gestures-item');
      await cylShown(driver, 'cyl-p4-count-item');
      const before = await cylText(driver, 'cyl-p4-count');
      await cylClick(driver, 'cyl-p4-count-item');
      await driver.delayMs(4500);
      const after = await cylText(driver, 'cyl-p4-count');
      console.info(`[ParityBatch4] countdown: ${after}`);
      cylExpect('countdown: one start', cylGrew(before, after, 'cdStarts') === 1, `cdStarts grew by ${cylGrew(before, after, 'cdStarts')}`);
      cylExpect('countdown: it ticks', cylGrew(before, after, 'cdTicks') >= 1, `cdTicks grew by ${cylGrew(before, after, 'cdTicks')}`);
      done();
    });

    it('a countdown reports one finish', 0, async (done: Function) => {
      // [EN] Opens on the count item the case before left on screen. [CN] 在前一个用例留在屏幕上的计数条目处打开。
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-count-item');
      await cylShown(driver, 'cyl-p4-count-item');
      const before = await cylText(driver, 'cyl-p4-count');
      await cylClick(driver, 'cyl-p4-count-item');
      await driver.delayMs(4500);
      const after = await cylText(driver, 'cyl-p4-count');
      console.info(`[ParityBatch4] countdown: ${after}`);
      cylExpect('countdown: one finish', cylGrew(before, after, 'cdFinishes') === 1, `cdFinishes grew by ${cylGrew(before, after, 'cdFinishes')}`);
      done();
    });

    it('isDragEnabled turned false during a drag ends it at once with cancelled true and springs back', 0, async (done: Function) => {
      // [EN] Opens on the count item the countdown case left on screen; the midoff item is the next row. [CN] 在倒计时用例留在屏幕上的计数条目处打开；midoff 条目是下一行。
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-count-item');
      const density = display.getDefaultDisplaySync().densityPixels;
      const before = await cylText(driver, 'cyl-p4-midoff');
      await cylSwipeRight(driver, await cylShown(driver, 'cyl-p4-midoff-item'), 10, 400);
      const first = await cylText(driver, 'cyl-p4-midoff');
      console.info(`[ParityBatch4] midoff: ${first}`);
      cylExpect('midoff: one start', cylGrew(before, first, 'starts') === 1, `starts grew by ${cylGrew(before, first, 'starts')}`);
      cylExpect('midoff: no onItemDragEnd', cylGrew(before, first, 'ends') === 0, `ends grew by ${cylGrew(before, first, 'ends')}`);
      cylExpect('midoff: one end with cancel', cylGrew(before, first, 'endsWithCancel') === 1 && first.indexOf('cancelled true') >= 0, first);
      cylExpect('midoff: it followed the finger first', cylCount(first, 'maxShift') > 0, `maxShift ${cylCount(first, 'maxShift')} px`);
      cylExpect('midoff: back in place when the finger lifts', Math.abs(cylCount(first, 'shift')) <= 2 * density, `shift ${cylCount(first, 'shift')} px`);
      done();
    });

    it('isDragEnabled switched on again starts the next drag', 0, async (done: Function) => {
      // [EN] The drag after the case before, on the same item. [CN] 前一个用例之后，同一条目上的拖动。
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-midoff-item');
      const first = await cylText(driver, 'cyl-p4-midoff');
      await cylSwipeRight(driver, await cylBounds(driver, 'cyl-p4-midoff-item'), 10, 120);
      const second = await cylText(driver, 'cyl-p4-midoff');
      cylExpect('midoff: switched on again, the next drag starts', cylGrew(first, second, 'starts') === 1, `starts grew by ${cylGrew(first, second, 'starts')}`);
      done();
    });

    it('dragMovesView switched on during a drag: the item follows from then on', 0, async (done: Function) => {
      const driver = await cylFreshPage();
      const density = display.getDefaultDisplaySync().densityPixels;
      await cylSwipeRight(driver, await cylShown(driver, 'cyl-p4-switchon-item'), 10, 400);
      const text = await cylText(driver, 'cyl-p4-switchon');
      console.info(`[ParityBatch4] switchon: ${text}`);
      const finger = cylCount(text, 'lastDx') * density;
      const shift = cylCount(text, 'shift');
      cylExpect('switched on: a drag was reported', finger > 100, `lastDx ${finger} px`);
      cylExpect('switched on: the title is where the finger is', Math.abs(shift - finger) <= finger * 0.25 + 10, `shift ${shift} px vs ${finger} px`);
      done();
    });

    it('dragMovesView switched off during a drag: the item stays where it was, as on iOS', 0, async (done: Function) => {
      // [EN] Opens on the item the switched-on case left on screen; this item is the next row, so the search starts next to it.
      // [CN] 在开启用例留在屏幕上的条目处打开；本条目是下一行，因此查找从它旁边开始。
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-switchon-item');
      const density = display.getDefaultDisplaySync().densityPixels;
      const before = await cylText(driver, 'cyl-p4-switchoff');
      await cylSwipeRight(driver, await cylShown(driver, 'cyl-p4-switchoff-item'), 10, 400);
      await driver.delayMs(800);
      const text = await cylText(driver, 'cyl-p4-switchoff');
      console.info(`[ParityBatch4] switchoff: ${text}`);
      cylExpect('switched off: the drag ends', cylGrew(before, text, 'ends') === 1, `ends grew by ${cylGrew(before, text, 'ends')}`);
      cylExpect('switched off: the title keeps its shift', cylCount(text, 'after') > 2 * density, `after ${cylCount(text, 'after')} px`);
      done();
    });
  });
}
