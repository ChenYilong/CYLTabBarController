import { ParityBatch3Content } from '../../../../main/ets/demo/ParityBatch3Content';

/**
 * [EN] The page `ParityBatch3.test` opens in the test ability's window (router `testability/pages/ParityBatch3`): the content of the demo page
 *      pages/ParityBatch3, so the UI driver reads and presses the same components.
 * [CN] `ParityBatch3.test` 在测试 Ability 的窗口中打开的页面：演示页 pages/ParityBatch3 的内容，因此 UI 驱动读取并点击的是同一批组件。
 */
@Entry
@Component
struct ParityBatch3Fixture {
  build() {
    Column() {
      ParityBatch3Content()
    }
    .width('100%')
    .height('100%')
  }
}
