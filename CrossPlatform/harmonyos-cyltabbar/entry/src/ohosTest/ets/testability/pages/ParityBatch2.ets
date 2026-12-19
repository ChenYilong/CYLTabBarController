import { ParityBatch2Content } from '../../../../main/ets/demo/ParityBatch2Content';

/**
 * [EN] The page `ParityBatch2.test` opens in the test ability's window (router `testability/pages/ParityBatch2`): the content of the demo page
 *      pages/ParityBatch2, so the UI driver reads and presses the same components.
 * [CN] `ParityBatch2.test` 在测试 Ability 的窗口中打开的页面：演示页 pages/ParityBatch2 的内容，因此 UI 驱动读取并点击的是同一批组件。
 */
@Entry
@Component
struct ParityBatch2Fixture {
  build() {
    Column() {
      ParityBatch2Content()
    }
    .width('100%')
    .height('100%')
  }
}
