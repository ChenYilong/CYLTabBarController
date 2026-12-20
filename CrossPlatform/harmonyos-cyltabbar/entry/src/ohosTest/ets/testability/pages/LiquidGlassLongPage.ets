import { LiquidGlassLongPageContent } from '../../../../main/ets/demo/LiquidGlassLongPageContent';

/**
 * [EN] The page `CYLLiquidGlassLongPage.test` opens in the test ability's window (router `testability/pages/LiquidGlassLongPage`): the content of the
 *      demo page pages/LiquidGlassLongPage, so the UI driver reads and presses the same components.
 * [CN] `CYLLiquidGlassLongPage.test` 在测试 Ability 的窗口中打开的页面（路由 `testability/pages/LiquidGlassLongPage`）：演示页
 *      pages/LiquidGlassLongPage 的内容，因此 UI 驱动读取并操作的是同一批组件。
 */
@Entry
@Component
struct LiquidGlassLongPageFixture {
  build() {
    Column() {
      LiquidGlassLongPageContent({ showFixtureControls: true })
    }
    .width('100%')
    .height('100%')
  }
}
