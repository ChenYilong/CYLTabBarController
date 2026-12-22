import { CYLAnimatedItemStyle, CYLAnimatedItemView } from 'cyl-animated-item';
import { cylCountdownPollController } from '../../test/CYLCountdownPollShared';

/**
 * [EN] The page `CYLCountdownPoll.test` opens (router `testability/pages/CountdownPoll`): one countdown item whose controller the test reads directly.
 * [CN] `CYLCountdownPoll.test` 打开的页面（路由 `testability/pages/CountdownPoll`）：一个倒计时条目，测试直接读取其控制器。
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
        controller: cylCountdownPollController,
      })
        .id('cyl-cp-item')
    }
    .width('100%')
    .height('100%')
  }
}
