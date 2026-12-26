import { CYLAnimatedItemController } from 'cyl-animated-item';

/**
 * [EN] The controller and the clock of the countdown item of the fixture page `testability/pages/CountdownPoll`; `CYLCountdownRoundUp.test`
 *      sets the clock and reads the controller (one process, so it reads the live values).
 * [CN] 夹具页面 `testability/pages/CountdownPoll` 中倒计时条目的控制器与时钟；`CYLCountdownRoundUp.test` 设置时钟并读取控制器（同一进程，因此读到的是实时值）。
 */
export const cylCountdownPollController: CYLAnimatedItemController = new CYLAnimatedItemController();

/** [EN] The time the item reads, in ms; it stands still until a case moves it. [CN] 条目读取的时间（ms）；用例移动它之前保持不变。 */
export interface CYLCountdownPollClockValue {
  millis: number;
}

export const cylCountdownPollClock: CYLCountdownPollClockValue = { millis: 1000000 };
