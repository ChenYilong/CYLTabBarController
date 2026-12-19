import { ParityBatch5Content } from '../../../../main/ets/demo/ParityBatch5Content';

/**
 * [EN] The page `ParityBatch5.test` opens in the test ability's window (router `testability/pages/ParityBatch5`): the content of the demo page
 *      pages/ParityBatch5, so the UI driver reads and presses the same components.
 * [CN] `ParityBatch5.test` 在测试 Ability 的窗口中打开的页面：演示页 pages/ParityBatch5 的内容，因此 UI 驱动读取并点击的是同一批组件。
 */
@Entry
@Component
struct ParityBatch5Fixture {
  build() {
    Column() {
      ParityBatch5Content()
    }
    .width('100%')
    .height('100%')
  }
}
