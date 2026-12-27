import { CYLAnimatedItemController, CYLAnimatedItemEngines, CYLAnimatedItemStackModel, CYLAnimatedItemStackView,
  CYLAnimatedItemView } from 'cyl-animated-item';

/**
 * [EN] The page `PendingParity.test` opens: a stack filled only by `appendItem` (two items 40 vp apart, the second with a Lottie file; the counts of
 *      their actions in `cyl-pp-taps`) and a plain item with `countdownDuration` 30 whose button calls `startCountdown()` without a value.
 *      The texts are plain English test text.
 * [CN] `PendingParity.test` 打开的页面：只用 `appendItem` 填充的堆叠（两个条目相距 40 vp，第二个带 Lottie 文件；动作执行次数在 `cyl-pp-taps`），以及
 *      `countdownDuration` 为 30 的普通条目，其按钮不带值调用 `startCountdown()`。文字为英文测试文字。
 */
@Entry
@Component
struct PendingParityFixture {
  private model: CYLAnimatedItemStackModel = new CYLAnimatedItemStackModel();
  private animated: CYLAnimatedItemController = new CYLAnimatedItemController();
  private countdown: CYLAnimatedItemController = new CYLAnimatedItemController();
  private timer: number = -1;
  @State private firstTaps: number = 0;
  @State private secondTaps: number = 0;
  @State private ready: string = 'false';
  @State private state: string = '?';
  @State private remaining: string = '?';

  aboutToAppear(): void {
    CYLAnimatedItemEngines.register('Lottie');
    this.model.hugsContent = true;
    this.model.spacing = 4;
    // [EN] The ids are set on the returned items: a returned copy would leave the drawn items without them. [CN] id 设置在返回的条目上：若返回的是副本，绘制出的条目不会带有这些 id。
    const first = this.model.appendItem('First', $r('app.media.startIcon'), '', 'first');
    first.id = 'cyl-pp-first';
    const second = this.model.appendItem('Second', $r('app.media.startIcon'), 'lottie/green_lottie_tab_home.json', 'second', 40);
    second.id = 'cyl-pp-second';
    second.controller = this.animated;
    this.model.setHandler(() => {
      this.firstTaps += 1;
    }, 'first');
    this.model.setHandler(() => {
      this.secondTaps += 1;
    }, 'second');
    this.timer = setInterval(() => {
      this.ready = `${this.animated.animationReady}`;
      this.state = `${this.countdown.countdownState}`;
      this.remaining = `${this.countdown.countdownRemainingSeconds}`;
    }, 200);
  }

  aboutToDisappear(): void {
    clearInterval(this.timer);
  }

  build() {
    Column({ space: 8 }) {
      CYLAnimatedItemStackView({ model: this.model })
      Text(`first ${this.firstTaps}, second ${this.secondTaps}`).id('cyl-pp-taps')
      Text(this.ready).id('cyl-pp-ready')
      CYLAnimatedItemView({
        itemId: 'cyl-pp-cd-item', itemTitle: 'Send code', countdownDuration: 30, countdownRunningTitleFormat: 'wait %d',
        controller: this.countdown,
      })
      Button('startCountdown()').id('cyl-pp-cd-start').onClick(() => this.countdown.startCountdown())
      Text(this.state).id('cyl-pp-cd-state')
      Text(this.remaining).id('cyl-pp-cd-remaining')
    }
    .width('100%')
    .height('100%')
    .padding({ top: 48 })
  }
}
