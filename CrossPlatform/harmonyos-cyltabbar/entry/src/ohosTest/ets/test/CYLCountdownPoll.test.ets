import { describe, it, expect } from '@ohos/hypium';
import { cylOpenScreen } from './ParityTestSupport';
import { cylCountdownPollController } from './CYLCountdownPollShared';

/**
 * [EN] Evidence case (item 33 of PR 893): after `startCountdown(5)` the test reads `countdownState` and `countdownRemainingSeconds` of the live controller every 200 ms for 6.2 s and prints every reading with its time
 *      (`[CYLCountdownPoll] t=<ms> state=<0|1|2> remaining=<n> ceilOfTimeLeft=<n>`), so that the round-up of the seconds is visible between the ticks. It asserts only what must hold: the readings never rise, the first is running, the last is finished with 0.
 * [CN] 证据用例（PR 893 的第 33 项）：`startCountdown(5)` 之后，测试每 200 ms 读取一次实时控制器的 `countdownState` 与 `countdownRemainingSeconds`，共 6.2 秒，并打印每次读数及其时间
 *      （`[CYLCountdownPoll] t=<ms> state=<0|1|2> remaining=<n> ceilOfTimeLeft=<n>`），使两次 tick 之间秒数的向上取整可见。只断言必然成立的事：读数从不上升，第一个读数为运行中，最后一个为已结束且为 0。
 */
export default function cylCountdownPollTest() {
  describe('CYLCountdownPoll', () => {
    it('countdownRemainingSeconds polled every 200 ms after startCountdown(5) never rises and ends finished at 0', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/CountdownPoll', 'cyl-cp-item');
      const controller = cylCountdownPollController;
      const startedAt = Date.now();
      controller.startCountdown(5);
      let previous = 99;
      let rises = 0;
      let firstState = -1;
      let lastState = -1;
      let lastRemaining = -1;
      let readings = 0;
      while (Date.now() - startedAt < 6200) {
        const elapsed = Date.now() - startedAt;
        const state = controller.countdownState;
        const remaining = controller.countdownRemainingSeconds;
        const ceilOfTimeLeft = Math.max(0, Math.ceil((5000 - elapsed) / 1000));
        console.info(`[CYLCountdownPoll] t=${elapsed} state=${state} remaining=${remaining} ceilOfTimeLeft=${ceilOfTimeLeft}`);
        if (readings === 0) {
          firstState = state;
        }
        if (remaining > previous) {
          rises++;
        }
        previous = remaining;
        lastState = state;
        lastRemaining = remaining;
        readings++;
        await driver.delayMs(200);
      }
      console.info(`[CYLCountdownPoll] readings ${readings}, rises ${rises}, first state ${firstState}, last state ${lastState}, last remaining ${lastRemaining}`);
      expect(rises).assertEqual(0);
      expect(firstState).assertEqual(1);
      expect(lastState).assertEqual(2);
      expect(lastRemaining).assertEqual(0);
      done();
    });
  });
}
