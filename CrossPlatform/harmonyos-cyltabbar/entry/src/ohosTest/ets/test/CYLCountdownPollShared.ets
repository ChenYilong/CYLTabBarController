import { CYLAnimatedItemController } from 'cyl-animated-item';

/**
 * [EN] The controller of the countdown item of the fixture page `testability/pages/CountdownPoll`; `CYLCountdownPoll.test` starts the countdown and polls it from the test process (one process, so it reads the live values).
 * [CN] 夹具页面 `testability/pages/CountdownPoll` 中倒计时条目的控制器；`CYLCountdownPoll.test` 在测试进程中启动倒计时并轮询它（同一进程，因此读到的是实时值）。
 */
export const cylCountdownPollController: CYLAnimatedItemController = new CYLAnimatedItemController();
