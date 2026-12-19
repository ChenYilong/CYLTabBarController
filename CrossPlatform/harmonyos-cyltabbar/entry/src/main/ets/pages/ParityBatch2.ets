import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { ParityBatch2Content } from '../demo/ParityBatch2Content';

/**
 * [EN] HarmonyOS parity batch 2: the demo page. The content is `demo/ParityBatch2Content`, which the ohosTest fixture page
 *      (`testability/pages/ParityBatch2`) shows too. Open it with `cylScreen parity-batch-2`.
 * [CN] 鸿蒙对等批次 2：演示页。内容是 `demo/ParityBatch2Content`，ohosTest 的夹具页面（`testability/pages/ParityBatch2`）也显示它。
 *      用 `cylScreen parity-batch-2` 打开。
 */
@Entry
@Component
struct ParityBatch2 {
  build() {
    Column() {
      Row() {
        Text('‹ ' + CYLLocalizedString('Back')).fontSize(16).fontColor($r('app.color.cyl_back_link')).id('cyl-back')
          .accessibilityGroup(true).accessibilityText(CYLLocalizedString('Back'))
          .onClick(() => this.getUIContext().getRouter().back())
        Text(CYLLocalizedString('HarmonyOS parity batch 2')).fontSize(17).fontWeight(FontWeight.Medium).layoutWeight(1)
          .textAlign(TextAlign.Center).margin({ right: 52 })
      }
      .height(44).width('100%').padding({ left: 12 }).backgroundColor($r('app.color.cyl_bar_background'))

      ParityBatch2Content().layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
}
