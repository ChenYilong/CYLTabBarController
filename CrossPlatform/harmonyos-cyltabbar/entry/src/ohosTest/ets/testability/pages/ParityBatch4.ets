import { ParityBatch4Content } from '../../../../main/ets/demo/ParityBatch4Content';

/**
 * [EN] The page `ParityBatch4.test` opens in the test ability's window (router `testability/pages/ParityBatch4`): the content of the demo page
 *      pages/ParityBatch4, so the UI driver reads and presses the same components.
 * [CN] `ParityBatch4.test` 在测试 Ability 的窗口中打开的页面：演示页 pages/ParityBatch4 的内容，因此 UI 驱动读取并点击的是同一批组件。
 */
@Entry
@Component
struct ParityBatch4Fixture {
  build() {
    Column() {
      ParityBatch4Content()
    }
    .width('100%')
    .height('100%')
  }
}
