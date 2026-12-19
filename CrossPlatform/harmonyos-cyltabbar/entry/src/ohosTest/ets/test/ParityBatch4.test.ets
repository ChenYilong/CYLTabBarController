import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';

/**
 * [EN] Shows the fixture page `url` (a page of the demo content, registered in test_pages.json) in the test ability's window through its router,
 *      unless the page's `probeId` label is already on screen, and returns the UI driver. The demo is not started as a second ability: launching the entry
 *      ability from inside the test run froze the shared process (THREAD_BLOCK_6S, "App died", 2026-12-19).
 * [CN] 通过路由在测试 Ability 的窗口中显示回退页面 `url`（演示内容页，已在 test_pages.json 注册），除非该页的 `probeId` 标签已在屏幕上；返回 UI 驱动。
 *      不把演示作为第二个 Ability 启动：在测试运行中启动 entry Ability 曾使共用的进程卡死（THREAD_BLOCK_6S，“App died”，2026-12-19）。
 */
async function cylOpenScreen(url: string, probeId: string): Promise<Driver> {
  const driver = Driver.create();
  const probe = await driver.findComponent(ON.id(probeId));
  if (probe === null || probe === undefined) {
    const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
    expect(uiContext !== undefined).assertTrue();
    await uiContext!.getRouter().pushUrl({ url: url });
    await driver.delayMs(2000);
  }
  return driver;
}

/** [EN] The text of the label `id` ('' when it is not on screen). [CN] 标签 `id` 的文字（不在屏幕上时为 ''）。 */
async function cylText(driver: Driver, id: string): Promise<string> {
  const component = await driver.findComponent(ON.id(id));
  if (component === null || component === undefined) {
    return '';
  }
  return await component.getText();
}

/** [EN] Clicks the button `id`. [CN] 点击按钮 `id`。 */
async function cylClick(driver: Driver, id: string): Promise<void> {
  const component = await driver.findComponent(ON.id(id));
  expect(component !== null && component !== undefined).assertTrue();
  await component.click();
}

/** [EN] The number after `name` in a label such as "asked 1, starts 1, ...". [CN] 形如 “asked 1, starts 1, ...” 的标签中 `name` 后面的数字。 */
function cylCount(text: string, name: string): number {
  const match = text.match(new RegExp(`${name} (-?[0-9]+)`));
  return match === null ? -1 : Number(match[1]);
}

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
 *      The `cancelled` true path (the system cancels the gesture) cannot be injected by the UI driver and is not covered here.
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
  });
}
