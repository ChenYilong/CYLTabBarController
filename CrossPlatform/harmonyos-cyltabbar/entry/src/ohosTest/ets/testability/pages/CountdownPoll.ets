import { CYLAnimatedItemStyle, CYLAnimatedItemView } from 'cyl-animated-item';
import { cylCountdownPollClock, cylCountdownPollController } from '../../test/CYLCountdownPollShared';

/**
 * [EN] The page `CYLCountdownRoundUp.test` opens (router `testability/pages/CountdownPoll`): one countdown item on the test's clock,
 *      whose controller the test reads directly.
 * [CN] `CYLCountdownRoundUp.test` 打开的页面（路由 `testability/pages/CountdownPoll`）：一个使用测试时钟的倒计时条目，测试直接读取其控制器。
 */
@Entry
@Component
struct CountdownPollFixture {
  build() {
    Column() {
      CYLAnimatedItemView({
        itemTitle: '',
        itemStyle: CYLAnimatedItemStyle.Countdown,
        countdownDuration: 20,
        countdownIdleTitle: 'Get code',
        countdownRunningTitleFormat: '%d s left',
        countdownFinishedTitle: 'Resend',
        countdownClock: () => cylCountdownPollClock.millis,
        controller: cylCountdownPollController,
      })
        .id('cyl-cp-item')
    }
    .width('100%')
    .height('100%')
  }
}
