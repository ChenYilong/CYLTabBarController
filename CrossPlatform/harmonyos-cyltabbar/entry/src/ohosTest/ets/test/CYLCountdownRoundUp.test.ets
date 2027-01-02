import { describe, it, expect } from '@ohos/hypium';
import { cylOpenScreen } from './ParityTestSupport';
import { cylCountdownPollClock, cylCountdownPollController } from './CYLCountdownPollShared';

/** [EN] The page's clock start (ms). [CN] 页面时钟起点（ms）。 */
const CYL_CP_START: number = 1000000;

/** [EN] Opens the page, goes idle and starts a 5 s countdown at the clock start. [CN] 打开页面、回到待机，并在时钟起点开始 5 秒倒计时。 */
async function cylStartFiveSeconds(): Promise<void> {
  try {
    await cylOpenScreen('testability/pages/CountdownPoll', 'cyl-cp-item');
    cylCountdownPollController.resetCountdown();
    cylCountdownPollClock.millis = CYL_CP_START;
    cylCountdownPollController.startCountdown(5);
  } catch (error) {
    console.error(`[CYLCountdownRoundUp] start threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] The seconds left of a countdown button on a clock the test moves, so the result does not depend on how loaded the host is.
 * [CN] 倒计时按钮在测试所移动的时钟上的剩余秒数，因此结果与主机负载无关。
 */
export default function cylCountdownRoundUpTest() {
  describe('CYLCountdownRoundUp', () => {
    it('the seconds left are rounded up', 0, async (done: Function) => {
      await cylStartFiveSeconds();
      const controller = cylCountdownPollController;
      expect(controller.countdownState).assertEqual(1);
      expect(controller.countdownRemainingSeconds).assertEqual(5);
      // [EN] 2.1, 1.9 and 0.1 s left: rounding down or to the nearest second fails one of them. [CN] 剩 2.1、1.9、0.1 秒：向下或四舍五入取整都会使其中之一失败。
      const steps: number[][] = [[2900, 3], [3100, 2], [4900, 1]];
      for (const step of steps) {
        cylCountdownPollClock.millis = CYL_CP_START + step[0];
        controller.refreshCountdown();
        expect(controller.countdownRemainingSeconds).assertEqual(step[1]);
      }
      cylCountdownPollClock.millis = CYL_CP_START + 5000;
      controller.refreshCountdown();
      expect(controller.countdownState).assertEqual(2);
      expect(controller.countdownRemainingSeconds).assertEqual(0);
      done();
    });

    it('the seconds left are read from the clock', 0, async (done: Function) => {
      await cylStartFiveSeconds();
      // [EN] No refresh and no wait between the move and the read. [CN] 移动时钟与读取之间没有刷新，也没有等待。
      cylCountdownPollClock.millis = CYL_CP_START + 1400;
      expect(cylCountdownPollController.countdownRemainingSeconds).assertEqual(4);
      cylCountdownPollController.resetCountdown();
      done();
    });
  });
}
