import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { ParityBatch4Content } from '../demo/ParityBatch4Content';

/**
 * [EN] HarmonyOS parity batch 4: the demo page. The content is `demo/ParityBatch4Content`, which the ohosTest fixture page
 *      (`testability/pages/ParityBatch4`) shows too. Open it with `cylScreen parity-batch-4`.
 * [CN] 鸿蒙对等批次 4：演示页。内容是 `demo/ParityBatch4Content`，ohosTest 的夹具页面（`testability/pages/ParityBatch4`）也显示它。
 *      用 `cylScreen parity-batch-4` 打开。
 */
@Entry
@Component
struct ParityBatch4 {
  build() {
    Column() {
      Row() {
        Text('‹ ' + CYLLocalizedString('Back')).fontSize(16).fontColor($r('app.color.cyl_back_link')).id('cyl-p4-back')
          .accessibilityGroup(true).accessibilityText(CYLLocalizedString('Back'))
          .onClick(() => this.getUIContext().getRouter().back())
        Text(CYLLocalizedString('HarmonyOS parity batch 4')).fontSize(17).fontWeight(FontWeight.Medium).layoutWeight(1)
          .textAlign(TextAlign.Center).margin({ right: 52 })
      }
      .height(44).width('100%').padding({ left: 12 }).backgroundColor($r('app.color.cyl_bar_background'))

      ParityBatch4Content().layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
}
