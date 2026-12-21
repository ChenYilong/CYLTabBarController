import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { ParityBatch5Content } from '../demo/ParityBatch5Content';

/**
 * [EN] HarmonyOS parity batch 5: the demo page. The content is `demo/ParityBatch5Content`, which the ohosTest fixture page
 *      (`testability/pages/ParityBatch5`) shows too. Open it with `cylScreen parity-batch-5`.
 * [CN] 鸿蒙对等批次 5：演示页。内容是 `demo/ParityBatch5Content`，ohosTest 的夹具页面（`testability/pages/ParityBatch5`）也显示它。
 *      用 `cylScreen parity-batch-5` 打开。
 */
@Entry
@Component
struct ParityBatch5 {
  build() {
    Column() {
      Row() {
        Text('‹ ' + CYLLocalizedString('Back')).fontSize(16).fontColor($r('app.color.cyl_back_link')).id('cyl-p5-back')
          .accessibilityGroup(true).accessibilityText(CYLLocalizedString('Back'))
          .onClick(() => this.getUIContext().getRouter().back())
        Text(CYLLocalizedString('HarmonyOS parity batch 5')).fontSize(17).fontWeight(FontWeight.Medium).layoutWeight(1)
          .textAlign(TextAlign.Center).margin({ right: 52 })
      }
      .height(44).width('100%').padding({ left: 12 }).backgroundColor($r('app.color.cyl_bar_background'))

      ParityBatch5Content().layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
}
