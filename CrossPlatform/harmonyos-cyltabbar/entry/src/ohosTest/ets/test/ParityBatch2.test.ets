import { CYLAnimatedItemController } from 'cyl-animated-item';
import { describe, it, expect } from '@ohos/hypium';
import { cylClick, cylOpenScreen, cylText, cylWaitText } from './ParityTestSupport';

/** [EN] Whether any text of the window contains `part`, read from the component tree. [CN] 窗口中是否有文字包含 `part`（从组件树读取）。 */
function cylShowsText(part: string): boolean {
  const uiContext = AppStorage.get<UIContext>('cylTestUIContext')!;
  return uiContext.getFilteredInspectorTree(['content']).includes(part);
}

/**
 * [EN] The parent-readable state of `CYLAnimatedItemController` (`animationReady`, `animationFailed`, `animationRestartCount`,
 *      `countdownState`, `countdownRemainingSeconds`). The first case reads a controller in the test process; the others drive
 *      the fixture page `testability/pages/ParityBatch2` of the ohosTest module (it shows the entry app's demo content in the test ability's window), which polls the controllers of its items into labels, with the UI driver.
 *      The two plain-item countdown cases use `testability/pages/PlainCountdown` instead.
 *      Every case after the first opens the fixture page when its probe label `cyl-p2-ready` is not on screen and otherwise keeps the open page; they run in file order, and each case that needs a countdown starts it itself.
 * [CN] `CYLAnimatedItemController` 供父组件读取的状态（`animationReady`、`animationFailed`、`animationRestartCount`、`countdownState`、`countdownRemainingSeconds`）。第一个用例在测试进程中读取控制器；其余用例用 UI 驱动操作
 *      ohosTest 模块的夹具页面 `testability/pages/ParityBatch2`（在测试 ability 的窗口中显示 entry 应用的演示内容），该页轮询各条目的控制器并写入标签。第一个用例之后的每个用例，在其探测标签 `cyl-p2-ready` 不在屏幕上时打开夹具页面，
 *      否则沿用已打开的页面；按文件顺序运行；每个需要倒计时的用例都自己启动它。两个普通条目倒计时用例改用 `testability/pages/PlainCountdown`。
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

    it('animationReady is true once the Lottie file is loaded, and that item is not failed', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      const ready = await cylWaitText(driver, 'cyl-p2-ready', 'true', 3000);
      console.info(`[ParityBatch2] animationReady label: ${ready}`);
      expect(ready).assertEqual('true');
      expect(await cylText(driver, 'cyl-p2-loaded-failed')).assertEqual('false');
      done();
    });

    it('animationFailed is true for a file that does not exist, and that item is not ready', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      const failed = await cylWaitText(driver, 'cyl-p2-failed', 'true', 3000);
      console.info(`[ParityBatch2] animationFailed label: ${failed}`);
      expect(failed).assertEqual('true');
      expect(await cylText(driver, 'cyl-p2-missing-ready')).assertEqual('false');
      done();
    });

    // [EN] Added on 2026-12-24, ran in `ohosTest` on `7dab8bf71`. [CN] 2026-12-24 添加，已随 `7dab8bf71` 的 `ohosTest` 运行。
    it('animationReady is true while the file is still loading', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      expect(await cylText(driver, 'cyl-p2-slow-first')).assertEqual('true false');
      expect(await cylText(driver, 'cyl-p2-missing-first')).assertEqual('false');
      done();
    });

    it('restartAnimation() raises animationRestartCount by exactly one', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      const before = Number(await cylText(driver, 'cyl-p2-restarts'));
      expect(Number.isFinite(before) && before >= 0).assertTrue();
      await cylClick(driver, 'cyl-p2-restart');
      await driver.delayMs(800);
      const after = Number(await cylText(driver, 'cyl-p2-restarts'));
      console.info(`[ParityBatch2] animationRestartCount ${before} -> ${after}`);
      expect(after).assertEqual(before + 1);
      done();
    });

    it('startCountdown(5) reads running with 3 to 5 seconds left, counts down, then finishes with none', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      await cylClick(driver, 'cyl-p2-cd-start');
      await driver.delayMs(1200);
      const running = await cylText(driver, 'cyl-p2-cd-state');
      const first = Number(await cylText(driver, 'cyl-p2-cd-remaining'));
      // [EN] The page polls every 300 ms and the item rounds the seconds up; the read happens 1.2 s plus the driver's own time after the press and shows the last poll, so the label may say 3, 4 or 5. [CN] 页面每 300 ms 轮询一次，条目对秒数向上取整；读取发生在按下之后 1.2 秒加驱动自身耗时，读到的是最近一次轮询的结果，所以标签可能是 3、4 或 5。
      console.info(`[ParityBatch2] after start: state ${running}, remaining ${first}`);
      expect(running).assertEqual('1');
      expect(first >= 3 && first <= 5).assertTrue();
      await driver.delayMs(1500);
      const second = Number(await cylText(driver, 'cyl-p2-cd-remaining'));
      console.info(`[ParityBatch2] 1.5 s later: remaining ${second}`);
      expect(second < first).assertTrue();
      await driver.delayMs(4000);
      const finished = await cylText(driver, 'cyl-p2-cd-state');
      const none = await cylText(driver, 'cyl-p2-cd-remaining');
      console.info(`[ParityBatch2] after the countdown: state ${finished}, remaining ${none}`);
      expect(finished).assertEqual('2');
      expect(none).assertEqual('0');
      done();
    });

    it('resetCountdown() reads idle again after a countdown was running', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch2', 'cyl-p2-ready');
      await cylClick(driver, 'cyl-p2-cd-start');
      await driver.delayMs(800);
      const running = await cylText(driver, 'cyl-p2-cd-state');
      console.info(`[ParityBatch2] before reset: state ${running}`);
      expect(running).assertEqual('1');
      await cylClick(driver, 'cyl-p2-cd-reset');
      await driver.delayMs(800);
      expect(await cylText(driver, 'cyl-p2-cd-state')).assertEqual('0');
      expect(await cylText(driver, 'cyl-p2-cd-remaining')).assertEqual('0');
      done();
    });

    it('startCountdown turns a plain item into a countdown button, and startCountdown(0) resets it', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/PlainCountdown', 'cyl-p2-plain-cd-page');
      await cylClick(driver, 'cyl-p2-plain-cd-start');
      expect(await cylWaitText(driver, 'cyl-p2-plain-cd-state', '1', 2000)).assertEqual('1');
      expect(cylShowsText('wait ')).assertTrue();
      await cylClick(driver, 'cyl-p2-plain-cd-zero');
      expect(await cylWaitText(driver, 'cyl-p2-plain-cd-state', '0', 2000)).assertEqual('0');
      expect(cylShowsText('wait ')).assertFalse();
      done();
    });

    it('a countdown ends when the item stops being a countdown button', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/PlainCountdown', 'cyl-p2-plain-cd-page');
      await cylClick(driver, 'cyl-p2-plain-cd-style');
      await cylClick(driver, 'cyl-p2-plain-cd-start');
      expect(await cylWaitText(driver, 'cyl-p2-plain-cd-state', '1', 2000)).assertEqual('1');
      await cylClick(driver, 'cyl-p2-plain-cd-plain');
      expect(await cylWaitText(driver, 'cyl-p2-plain-cd-state', '0', 2000)).assertEqual('0');
      done();
    });
  });
}
