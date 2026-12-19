import { CYLAnimatedItemController } from 'cyl-animated-item';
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
 * [EN] PR 884: the parent-readable state of `CYLAnimatedItemController` (`animationReady`, `animationFailed`, `animationRestartCount`,
 *      `countdownState`, `countdownRemainingSeconds`). The first two cases read a controller in the test process; the others drive the entry
 *      app's page `testability/pages/ParityBatch2` (pages/ParityBatch2), which polls the controllers of its items into labels, with the UI driver.
 * [CN] PR 884：`CYLAnimatedItemController` 供父组件读取的状态。前两个用例在测试进程中读取控制器；其余用例用 UI 驱动操作 entry 应用的
 *      `testability/pages/ParityBatch2` 页面（pages/ParityBatch2），该页轮询各条目的控制器并写入标签。
 */
export default function parityBatch2Test() {
  describe('ParityBatch2', () => {
    it('a controller that is not attached reads idle, not ready, not failed', 0, () => {
      const controller = new CYLAnimatedItemController();
      expect(controller.animationReady).assertFalse();
      expect(controller.animationFailed).assertFalse();
      expect(controller.animationRestartCount).assertEqual(0);
      expect(controller.countdownState).assertEqual(0);
      expect(controller.countdownRemainingSeconds).assertEqual(0);
    });

    it('the readout is a copy of what the item notes', 0, () => {
      const controller = new CYLAnimatedItemController();
      controller.readout.noteLoaded();
      controller.readout.noteAnimationRestart();
      controller.readout.noteCountdown(1, 4.9);
      expect(controller.animationReady).assertTrue();
      expect(controller.animationRestartCount).assertEqual(1);
      expect(controller.countdownState).assertEqual(1);
      expect(controller.countdownRemainingSeconds).assertEqual(4);
      controller.readout.noteCountdown(2, 3);
      expect(controller.countdownRemainingSeconds).assertEqual(0);
      controller.readout.noteFailed();
      expect(controller.animationReady).assertFalse();
      expect(controller.animationFailed).assertTrue();
    });

    it('animationReady is true once the Lottie file is loaded', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      await driver.delayMs(1500);
      const ready = await cylText(driver, 'cyl-p2-ready');
      console.info(`[ParityBatch2] animationReady label: ${ready}`);
      expect(ready).assertEqual('true');
      done();
    });

    it('animationFailed is true for a file that does not exist', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      const failed = await cylText(driver, 'cyl-p2-failed');
      console.info(`[ParityBatch2] animationFailed label: ${failed}`);
      expect(failed).assertEqual('true');
      done();
    });

    it('restartAnimation() raises animationRestartCount', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      const before = Number(await cylText(driver, 'cyl-p2-restarts'));
      await cylClick(driver, 'cyl-p2-restart');
      await driver.delayMs(800);
      const after = Number(await cylText(driver, 'cyl-p2-restarts'));
      console.info(`[ParityBatch2] animationRestartCount ${before} -> ${after}`);
      expect(after > before).assertTrue();
      done();
    });

    it('startCountdown(5) reads running with seconds left, then finished with none', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      await cylClick(driver, 'cyl-p2-cd-start');
      await driver.delayMs(1200);
      const running = await cylText(driver, 'cyl-p2-cd-state');
      const left = Number(await cylText(driver, 'cyl-p2-cd-remaining'));
      console.info(`[ParityBatch2] after start: state ${running}, remaining ${left}`);
      expect(running).assertEqual('1');
      expect(left >= 1 && left <= 5).assertTrue();
      await driver.delayMs(5000);
      const finished = await cylText(driver, 'cyl-p2-cd-state');
      const none = await cylText(driver, 'cyl-p2-cd-remaining');
      console.info(`[ParityBatch2] after the countdown: state ${finished}, remaining ${none}`);
      expect(finished).assertEqual('2');
      expect(none).assertEqual('0');
      done();
    });

    it('resetCountdown() reads idle again', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      await cylClick(driver, 'cyl-p2-cd-reset');
      await driver.delayMs(800);
      expect(await cylText(driver, 'cyl-p2-cd-state')).assertEqual('0');
      done();
    });
  });
}
