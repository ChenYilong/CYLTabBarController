import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { PlusSymmetryContent } from '../demo/PlusSymmetryContent';

/**
 * [EN] The symmetric PlusButton demo, opened by the row `plus-symmetry` (`--ps cylScreen plus-symmetry`).
 * [CN] 对称 PlusButton 演示页，由行 `plus-symmetry` 打开（`--ps cylScreen plus-symmetry`）。
 */
@Entry
@Component
struct PlusSymmetry {
  build() {
    Column() {
      Row() {
        Text('‹ ' + CYLLocalizedString('Back'))
          .fontSize(16)
          .fontColor($r('app.color.cyl_back_link'))
          .id('cyl-back')
          .accessibilityGroup(true)
          .accessibilityText(CYLLocalizedString('Back'))
          .onClick(() => this.getUIContext().getRouter().back())
        Text(CYLLocalizedString('Symmetric PlusButton'))
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.cyl_label'))
          .maxLines(1)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
          .margin({ right: 52 })
      }
      .height(44)
      .width('100%')
      .padding({ left: 12 })

      Column() {
        PlusSymmetryContent()
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
}
