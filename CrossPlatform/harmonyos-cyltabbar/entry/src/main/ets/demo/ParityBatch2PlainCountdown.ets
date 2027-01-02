import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { CYLAnimatedItemController, CYLAnimatedItemStyle, CYLAnimatedItemView } from 'cyl-animated-item';

/**
 * [EN] A plain item that startCountdown turns into a countdown button, with its buttons and the label `cyl-p2-plain-cd-state`
 *      (`countdownState`, polled every 300 ms); its title and running title are plain English test text. Shown at the end of
 *      `ParityBatch2Content` and, on its own, by the ohosTest page `testability/pages/PlainCountdown`, where the UI driver
 *      does not have to scroll a long page to the label.
 * [CN] 由 startCountdown 变为倒计时按钮的普通条目，带按钮与标签 `cyl-p2-plain-cd-state`（`countdownState`，每 300 ms 轮询一次）；
 *      其标题与倒计时标题为英文测试文字。显示在 `ParityBatch2Content` 末尾，并由 ohosTest 页面 `testability/pages/PlainCountdown`
 *      单独显示，这样 UI 驱动无需在长页面中滚动查找该标签。
 */
@Component
export struct ParityBatch2PlainCountdown {
  @State plainStyle: CYLAnimatedItemStyle = CYLAnimatedItemStyle.Plain;
  @State plainCdState: string = '?';
  private plainCountdown: CYLAnimatedItemController = new CYLAnimatedItemController();
  private timer: number = -1;

  aboutToAppear(): void {
    this.timer = setInterval(() => {
      this.plainCdState = `${this.plainCountdown.countdownState}`;
    }, 300);
  }

  aboutToDisappear(): void {
    clearInterval(this.timer);
  }

  build() {
    Column() {
      CYLAnimatedItemView({
        itemId: 'cyl-p2-plain-cd-item', itemTitle: 'Send code', itemStyle: this.plainStyle, countdownRunningTitleFormat: 'wait %d',
        controller: this.plainCountdown,
      })
      Row({ space: 8 }) {
        Button(CYLLocalizedString('Start plain')).fontSize(12).id('cyl-p2-plain-cd-start')
          .onClick(() => this.plainCountdown.startCountdown(20))
        Button(CYLLocalizedString('Start 0')).fontSize(12).id('cyl-p2-plain-cd-zero')
          .onClick(() => this.plainCountdown.startCountdown(0))
        Button(CYLLocalizedString('Countdown style')).fontSize(12).id('cyl-p2-plain-cd-style').onClick(() => {
          this.plainStyle = CYLAnimatedItemStyle.Countdown;
        })
        Button(CYLLocalizedString('Plain style')).fontSize(12).id('cyl-p2-plain-cd-plain').onClick(() => {
          this.plainStyle = CYLAnimatedItemStyle.Plain;
        })
      }
      Row() {
        Text(CYLLocalizedString('countdownState of the plain item')).fontSize(14).width(190).fontColor($r('app.color.cyl_label'))
        Text(this.plainCdState).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p2-plain-cd-state')
      }
      .width('100%')
      .padding({ left: 16 })
      .accessibilityGroup(true)
      .accessibilityText(`${CYLLocalizedString('countdownState of the plain item')}: ${this.plainCdState}`)
    }
    .width('100%')
  }
}
