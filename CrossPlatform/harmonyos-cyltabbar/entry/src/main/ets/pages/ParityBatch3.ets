import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { ParityBatch3Content } from '../demo/ParityBatch3Content';

/**
 * [EN] HarmonyOS parity batch 3: the demo page. The content is `demo/ParityBatch3Content`, which the ohosTest fixture page
 *      (`testability/pages/ParityBatch3`) shows too. Open it with `cylScreen parity-batch-3`.
 * [CN] 鸿蒙对等批次 3：演示页。内容是 `demo/ParityBatch3Content`，ohosTest 的夹具页面（`testability/pages/ParityBatch3`）也显示它。
 *      用 `cylScreen parity-batch-3` 打开。
 */
@Entry
@Component
struct ParityBatch3 {
  build() {
    Column() {
      Row() {
        Text('‹ ' + CYLLocalizedString('Back')).fontSize(16).fontColor($r('app.color.cyl_back_link')).id('cyl-p3-back')
          .accessibilityGroup(true).accessibilityText(CYLLocalizedString('Back'))
          .onClick(() => this.getUIContext().getRouter().back())
        Text(CYLLocalizedString('HarmonyOS parity batch 3')).fontSize(17).fontWeight(FontWeight.Medium).layoutWeight(1)
          .textAlign(TextAlign.Center).margin({ right: 52 })
      }
      .height(44).width('100%').padding({ left: 12 }).backgroundColor($r('app.color.cyl_bar_background'))

      ParityBatch3Content().layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
}
