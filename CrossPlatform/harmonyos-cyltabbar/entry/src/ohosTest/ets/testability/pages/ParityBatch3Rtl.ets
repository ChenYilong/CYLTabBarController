import { ParityBatch3RtlContent } from '../../../../main/ets/demo/ParityBatch3Content';

/**
 * [EN] The page the right-to-left case of `ParityBatch3.test` opens (router `testability/pages/ParityBatch3Rtl`).
 * [CN] `ParityBatch3.test` 从右到左用例打开的页面（路由 `testability/pages/ParityBatch3Rtl`）。
 */
@Entry
@Component
struct ParityBatch3RtlFixture {
  build() {
    Column() {
      ParityBatch3RtlContent()
    }
    .width('100%')
    .height('100%')
  }
}
