import { ParityBatch2PlainCountdown } from '../../../../main/ets/demo/ParityBatch2PlainCountdown';

/**
 * [EN] The page the plain-item countdown cases of `ParityBatch2.test` open (router `testability/pages/PlainCountdown`): the
 *      block at the end of the demo page pages/ParityBatch2, alone, so it is on screen without scrolling.
 * [CN] `ParityBatch2.test` 中普通条目倒计时用例打开的页面（路由 `testability/pages/PlainCountdown`）：演示页 pages/ParityBatch2
 *      末尾的区块单独显示，无需滚动即在屏幕上。
 */
@Entry
@Component
struct PlainCountdownFixture {
  build() {
    Column() {
      ParityBatch2PlainCountdown()
    }
    .id('cyl-p2-plain-cd-page')
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }
}
