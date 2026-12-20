import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { LiquidGlassLongPageContent } from '../demo/LiquidGlassLongPageContent';

/**
 * [EN] The demo page of the bottom inset of the pages: a tab bar controller (Liquid Glass at the start) whose Scroll, List, Grid and WaterFlow pages are taller than the screen. The content is
 *      `demo/LiquidGlassLongPageContent`, which the ohosTest fixture page (`testability/pages/LiquidGlassLongPage`) shows too. Open it with
 *      `cylScreen liquid-glass-long-page`.
 * [CN] 页面底部高度的演示页：TabBar 控制器（开始为液态玻璃），其 Scroll、List、Grid 与 WaterFlow 页面高于屏幕。内容是 `demo/LiquidGlassLongPageContent`，
 *      ohosTest 的回退页面（`testability/pages/LiquidGlassLongPage`）也显示它。用 `cylScreen liquid-glass-long-page` 打开。
 */
@Entry
@Component
struct LiquidGlassLongPage {
  build() {
    Column() {
      Row() {
        Text('‹ ' + CYLLocalizedString('Back'))
          .fontSize(16)
          .fontColor('#007AFF')
          .id('cyl-back')
          .accessibilityGroup(true)
          .accessibilityText(CYLLocalizedString('Back'))
          .onClick(() => this.getUIContext().getRouter().back())
        Text(CYLLocalizedString('Liquid Glass long page'))
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
          .margin({ right: 52 })
      }
      .height(44)
      .width('100%')
      .padding({ left: 12 })
      .backgroundColor($r('app.color.cyl_bar_background'))

      LiquidGlassLongPageContent().layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
}
