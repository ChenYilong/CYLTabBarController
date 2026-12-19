import { describe, it, expect } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { cylClick, cylOpenScreen, cylReadMoved, cylText } from './ParityTestSupport';

/** [EN] Opens the page of this suite (or keeps it when it is on screen). [CN] 打开本套件的页面（已在屏幕上则沿用）。 */
async function cylOpenBatch5(): Promise<Driver> {
  return await cylOpenScreen('testability/pages/ParityBatch5', 'cyl-p5-progress');
}

/** [EN] The progress label `id` as a number; a missing label fails the test through `cylText`. [CN] 把进度标签 `id` 读成数字；标签缺失时 `cylText` 使测试失败。 */
async function cylProgress(driver: Driver, id: string): Promise<number> {
  return Number(await cylText(driver, id));
}

/**
 * [EN] `CYLAnimatedItemController.stopAnimation()`, `showAnimationLastFrame()` and `restartAnimation()`. The page,
 *      the fixture page `testability/pages/ParityBatch5` of the ohosTest module (it shows the entry app's demo content in the test ability's window), shows the progress and the playing flag of the engine players of two selected, looping
 *      Lottie items: one with `animationRestingProgress` 0.5 (`cyl-p5-*`) and one without (`cyl-p5-plain-*`, resting 0); this suite presses the
 *      buttons with the UI driver and reads them. Tolerance 0.05 of progress (Lottie rounds to whole frames).
 *      All cases share ONE page (opened by the first, kept for the rest) and may run in any order: every case starts by putting the item it
 *      checks into the state it needs with a button of its own, and none depends on the state a previous case left.
 * [CN] `CYLAnimatedItemController.stopAnimation()`、`showAnimationLastFrame()` 与 `restartAnimation()`。该页，即
 *      ohosTest 模块的夹具页面 `testability/pages/ParityBatch5`（在测试 ability 的窗口中显示 entry 应用的演示内容），显示两个选中、循环播放的 Lottie 条目的引擎播放器进度与播放标志：一个 `animationRestingProgress` 为 0.5（`cyl-p5-*`），
 *      一个没有（`cyl-p5-plain-*`，静止进度 0）；本套件用 UI 驱动点击按钮并读取。进度容差 0.05（Lottie 取整到帧）。
 *      所有用例共用同一个页面（由第一个打开，其余沿用），可任意顺序运行：每个用例先用自己的按钮把所检查的条目放入所需状态，不依赖上一个用例留下的状态。
 */
export default function parityBatch5Test() {
  describe('ParityBatch5', () => {
    it('both items play and their engine players report a progress between 0 and 1', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      // [EN] Its own starting state: both items restarted by this case, so it does not depend on what another case left (a stopped or held item). [CN] 自己的起始状态：两个条目都由本用例重新开始，不依赖其他用例留下的状态（已停止或停在某一帧的条目）。
      await cylClick(driver, 'cyl-p5-restart');
      await cylClick(driver, 'cyl-p5-plain-restart');
      await driver.delayMs(500);
      const progress = await cylProgress(driver, 'cyl-p5-progress');
      const plain = await cylProgress(driver, 'cyl-p5-plain-progress');
      // [EN] Playing means moving: reading again until the value differs from the first read (for about 2 s) succeeds for both items, whatever the loop length (1 s for the plain item) and the driver's latency. [CN] 播放即在变化：反复读取直到与第一次读取的值不同（约 2 秒），两个条目都应成功，与循环长度（无静止进度的条目为 1 秒）和驱动延迟无关。
      const later = await cylReadMoved(driver, 'cyl-p5-progress', progress, 2000);
      const plainLater = await cylReadMoved(driver, 'cyl-p5-plain-progress', plain, 2000);
      const playing = await cylText(driver, 'cyl-p5-playing');
      const plainPlaying = await cylText(driver, 'cyl-p5-plain-playing');
      console.info(`[ParityBatch5] after both restarts: progress ${progress} / ${plain}, playing ${playing} / ${plainPlaying}`);
      expect(Number.isFinite(progress) && progress >= 0 && progress <= 1).assertTrue();
      expect(Number.isFinite(plain) && plain >= 0 && plain <= 1).assertTrue();
      expect(playing).assertEqual('true');
      expect(plainPlaying).assertEqual('true');
      console.info(`[ParityBatch5] later: progress ${later} / ${plainLater}`);
      expect(Number.isFinite(later) && Number.isFinite(plainLater)).assertTrue();
      expect(later !== progress).assertTrue();
      expect(plainLater !== plain).assertTrue();
      done();
    });

    it('stopAnimation() stops the item on the resting progress 0.5', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      await cylClick(driver, 'cyl-p5-stop');
      await driver.delayMs(800);
      const progress = await cylProgress(driver, 'cyl-p5-progress');
      const playing = await cylText(driver, 'cyl-p5-playing');
      console.info(`[ParityBatch5] after stopAnimation(): progress ${progress}, playing ${playing}`);
      expect(Math.abs(progress - 0.5) <= 0.05).assertTrue();
      expect(playing).assertEqual('false');
      await driver.delayMs(700);
      expect(Math.abs(await cylProgress(driver, 'cyl-p5-progress') - 0.5) <= 0.05).assertTrue();
      done();
    });

    it('stopAnimation() stops an item without a resting progress on 0', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      await cylClick(driver, 'cyl-p5-plain-stop');
      await driver.delayMs(800);
      const progress = await cylProgress(driver, 'cyl-p5-plain-progress');
      const playing = await cylText(driver, 'cyl-p5-plain-playing');
      console.info(`[ParityBatch5] after stopAnimation() with no resting progress: progress ${progress}, playing ${playing}`);
      expect(Math.abs(progress) <= 0.05).assertTrue();
      expect(playing).assertEqual('false');
      await driver.delayMs(700);
      expect(Math.abs(await cylProgress(driver, 'cyl-p5-plain-progress')) <= 0.05).assertTrue();
      done();
    });

    it('showAnimationLastFrame() shows progress 1 without playing', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      await cylClick(driver, 'cyl-p5-last');
      await driver.delayMs(800);
      const progress = await cylProgress(driver, 'cyl-p5-progress');
      const playing = await cylText(driver, 'cyl-p5-playing');
      console.info(`[ParityBatch5] after showAnimationLastFrame(): progress ${progress}, playing ${playing}`);
      expect(progress >= 0.95).assertTrue();
      expect(playing).assertEqual('false');
      done();
    });

    it('restartAnimation() plays again after a hold of its own: the progress moves between two reads', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      // [EN] Its own starting state: the plain item held on its last frame (progress 1, not playing). [CN] 自己的起始状态：无静止进度的条目停在最后一帧（进度 1，不播放）。
      await cylClick(driver, 'cyl-p5-plain-last');
      await driver.delayMs(800);
      expect(await cylText(driver, 'cyl-p5-plain-playing')).assertEqual('false');
      expect(await cylProgress(driver, 'cyl-p5-plain-progress') >= 0.95).assertTrue();
      await cylClick(driver, 'cyl-p5-plain-restart');
      await driver.delayMs(300);
      const first = await cylProgress(driver, 'cyl-p5-plain-progress');
      const second = await cylReadMoved(driver, 'cyl-p5-plain-progress', first, 2000);
      const playing = await cylText(driver, 'cyl-p5-plain-playing');
      console.info(`[ParityBatch5] after restartAnimation(): progress ${first} -> ${second}, playing ${playing}`);
      expect(playing).assertEqual('true');
      // [EN] 300 ms after the restart the item is near the start, not still held on the last frame. [CN] 重新开始 300 ms 后条目靠近起点，而不是仍停在最后一帧。
      expect(first < 0.95).assertTrue();
      expect(Number.isFinite(first) && Number.isFinite(second)).assertTrue();
      expect(first !== second).assertTrue();
      done();
    });
  });
}
