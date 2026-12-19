import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';
import { cylBounds, cylCount, cylOpenScreen, cylText } from './ParityTestSupport';

/** [EN] Drags the item `id` to the right by 200 px and returns its label's text. [CN] 把条目 `id` 向右拖动 200 px，并返回其标签文字。 */
async function cylDragItem(driver: Driver, name: string): Promise<string> {
  const item = await driver.findComponent(ON.id(`cyl-p4-${name}-item`));
  expect(item !== null && item !== undefined).assertTrue();
  const bounds = await item.getBounds();
  const y = Math.round((bounds.top + bounds.bottom) / 2);
  await driver.drag(Math.round(bounds.left + 10), y, Math.round(bounds.left + 210), y, 300);
  await driver.delayMs(600);
  const text = await cylText(driver, `cyl-p4-${name}`);
  console.info(`[ParityBatch4] ${name}: ${text}`);
  return text;
}

/**
 * [EN] PR 886: `CYLAnimatedItemView.shouldBeginDrag` (veto) and `onItemDragEndWithCancel`. The entry app's page `testability/pages/ParityBatch4`
 *      (pages/ParityBatch4) counts what each draggable item reports; this suite drags every item with the UI driver and reads the counts.
 *      The last case scrolls the page, so it runs last. The `cancelled` true path (the system cancels the gesture) cannot be injected by the UI driver and is not covered here.
 * [CN] PR 886：`CYLAnimatedItemView.shouldBeginDrag`（否决）与 `onItemDragEndWithCancel`。entry 应用的 `testability/pages/ParityBatch4` 页面（pages/ParityBatch4）
 *      统计每个可拖动条目上报的内容；本套件用 UI 驱动拖动每个条目并读取计数。`cancelled` 为 true 的路径（系统取消手势）无法由 UI 驱动注入，不在此覆盖。
 */
export default function parityBatch4Test() {
  describe('ParityBatch4', () => {
    it('a drag with no veto begins, moves and ends with cancelled false', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const text = await cylDragItem(driver, 'unset');
      expect(cylCount(text, 'starts')).assertEqual(1);
      expect(cylCount(text, 'moves') >= 1).assertTrue();
      expect(cylCount(text, 'ends')).assertEqual(1);
      expect(cylCount(text, 'endsWithCancel')).assertEqual(1);
      expect(text.indexOf('cancelled false') >= 0).assertTrue();
      done();
    });

    it('a veto that answers true lets the drag begin and is asked once', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const text = await cylDragItem(driver, 'allow');
      expect(cylCount(text, 'asked')).assertEqual(1);
      expect(cylCount(text, 'starts')).assertEqual(1);
      expect(cylCount(text, 'ends')).assertEqual(1);
      expect(text.indexOf('cancelled false') >= 0).assertTrue();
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

    it('a vetoed vertical drag still scrolls the parent Scroll (the pan runs in parallel with it)', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch4', 'cyl-p4-unset');
      const reference = await cylBounds(driver, 'cyl-p4-unset-item');
      const item = await cylBounds(driver, 'cyl-p4-deny-item');
      const x = Math.round((item.left + item.right) / 2);
      const y = Math.round((item.top + item.bottom) / 2);
      await driver.swipe(x, y, x, y - 300, 300);
      await driver.delayMs(800);
      const moved = reference.top - (await cylBounds(driver, 'cyl-p4-unset-item')).top;
      const text = await cylText(driver, 'cyl-p4-deny');
      console.info(`[ParityBatch4] vetoed vertical swipe over the deny item: the page scrolled by ${moved} px; ${text}`);
      expect(moved > 50).assertTrue();
      expect(cylCount(text, 'ends')).assertEqual(0);
      done();
    });
  });
}
