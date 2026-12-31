import { LiquidGlassLongPageContent } from '../../../../main/ets/demo/LiquidGlassLongPageContent';

/**
 * [EN] The page `CYLLiquidGlassLongPage.test` opens in the test ability's window (router `testability/pages/LiquidGlassLongPage`): the content of the
 *      demo page pages/LiquidGlassLongPage, so the UI driver reads and presses the same components. The container around it counts the fingers that come down in AppStorage `cylTestLgDowns`, as a host that listens to
 *      every touch does. AppStorage `cylTestLgPlainPlus` true: the plus button has no title.
 * [CN] `CYLLiquidGlassLongPage.test` 在测试 Ability 的窗口中打开的页面（路由 `testability/pages/LiquidGlassLongPage`）：演示页
 *      pages/LiquidGlassLongPage 的内容，因此 UI 驱动读取并操作的是同一批组件。其外层容器在 AppStorage `cylTestLgDowns` 中统计按下的手指，如同监听所有触摸的宿主。AppStorage `cylTestLgPlainPlus` 为 true 时加号按钮没有标题。
 */
@Entry
@Component
struct LiquidGlassLongPageFixture {
  build() {
    Column() {
      LiquidGlassLongPageContent({ showFixtureControls: true, plusHasNoTitle: AppStorage.get<boolean>('cylTestLgPlainPlus') === true })
    }
    .width('100%')
    .height('100%')
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        AppStorage.setOrCreate<number>('cylTestLgDowns', (AppStorage.get<number>('cylTestLgDowns') ?? 0) + 1);
      }
    })
  }
}
