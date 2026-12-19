import { describe, it, expect } from '@ohos/hypium';
import { cylClick, cylOpenScreen, cylText } from './ParityTestSupport';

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
