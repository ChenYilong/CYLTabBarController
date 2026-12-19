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

/**
 * [EN] PR 887: `CYLAnimatedItemController.stopAnimation()` and `showAnimationLastFrame()`. The entry app's page `testability/pages/ParityBatch5`
 *      (pages/ParityBatch5) shows the progress and the playing flag of its Lottie item's engine player; this suite presses the buttons with
 *      the UI driver and reads them. Tolerance 0.05 of progress (Lottie rounds to whole frames).
 * [CN] PR 887：`CYLAnimatedItemController.stopAnimation()` 与 `showAnimationLastFrame()`。entry 应用的 `testability/pages/ParityBatch5` 页面（pages/ParityBatch5）
 *      显示其 Lottie 条目引擎播放器的进度与播放标志；本套件用 UI 驱动点击按钮并读取。进度容差 0.05（Lottie 取整到帧）。
 */
export default function parityBatch5Test() {
  describe('ParityBatch5', () => {
    it('the item plays and its engine player reports a progress', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch5', 'cyl-p5-progress');
      await driver.delayMs(2000);
      const progress = await cylText(driver, 'cyl-p5-progress');
      const playing = await cylText(driver, 'cyl-p5-playing');
      console.info(`[ParityBatch5] before any call: progress ${progress}, playing ${playing}`);
      expect(Number.isFinite(Number(progress))).assertTrue();
      expect(playing).assertEqual('true');
      done();
    });

    it('stopAnimation() stops the item on the resting progress 0.5', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch5', 'cyl-p5-progress');
      await cylClick(driver, 'cyl-p5-stop');
      await driver.delayMs(800);
      const progress = Number(await cylText(driver, 'cyl-p5-progress'));
      const playing = await cylText(driver, 'cyl-p5-playing');
      console.info(`[ParityBatch5] after stopAnimation(): progress ${progress}, playing ${playing}`);
      expect(Math.abs(progress - 0.5) <= 0.05).assertTrue();
      expect(playing).assertEqual('false');
      await driver.delayMs(700);
      expect(Math.abs(Number(await cylText(driver, 'cyl-p5-progress')) - 0.5) <= 0.05).assertTrue();
      done();
    });

    it('showAnimationLastFrame() shows progress 1 without playing', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch5', 'cyl-p5-progress');
      await cylClick(driver, 'cyl-p5-last');
      await driver.delayMs(800);
      const progress = Number(await cylText(driver, 'cyl-p5-progress'));
      const playing = await cylText(driver, 'cyl-p5-playing');
      console.info(`[ParityBatch5] after showAnimationLastFrame(): progress ${progress}, playing ${playing}`);
      expect(progress >= 0.95).assertTrue();
      expect(playing).assertEqual('false');
      done();
    });

    it('restartAnimation() plays again after a hold', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch5', 'cyl-p5-progress');
      await cylClick(driver, 'cyl-p5-restart');
      await driver.delayMs(800);
      const playing = await cylText(driver, 'cyl-p5-playing');
      console.info(`[ParityBatch5] after restartAnimation(): progress ${await cylText(driver, 'cyl-p5-progress')}, playing ${playing}`);
      expect(playing).assertEqual('true');
      done();
    });
  });
}
