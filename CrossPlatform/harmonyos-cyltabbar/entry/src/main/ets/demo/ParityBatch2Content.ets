import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import {
  CYLAnimatedItemAnimationContext, CYLAnimatedItemController, CYLAnimatedItemEngines, CYLAnimatedItemStyle, CYLAnimatedItemView
} from 'cyl-animated-item';

/**
 * [EN] HarmonyOS parity batch 2: what a parent reads from `CYLAnimatedItemController`: `animationReady`, `animationFailed`,
 *      `animationRestartCount`, `countdownState` and `countdownRemainingSeconds`. None of them triggers a render, so the page polls them every
 *      300 ms into the labels (ids `cyl-p2-*`); the buttons call `restartAnimation()`, `startCountdown(5)` and `resetCountdown()`.
 *      Shown by pages/ParityBatch2 (`cylScreen parity-batch-2`) and by the ohosTest fixture page; `ParityBatch2.test` drives it with the UI driver.
 * [CN] 鸿蒙对等批次 2：父组件从 `CYLAnimatedItemController` 读取的状态：`animationReady`、`animationFailed`、`animationRestartCount`、
 *      `countdownState`、`countdownRemainingSeconds`。它们都不会触发渲染，因此页面每 300 ms 轮询一次并写入标签（id `cyl-p2-*`）；按钮调用
 *      `restartAnimation()`、`startCountdown(5)` 与 `resetCountdown()`。由 pages/ParityBatch2（`cylScreen parity-batch-2`）与 ohosTest 的夹具页面显示；`ParityBatch2.test`用 UI 驱动操作它。
 */
interface CYLP2Row {
  label: string;
  value: string;
  id: string;
}

@Component
export struct ParityBatch2Content {
  @State ready: string = '?';
  @State failed: string = '?';
  @State loadedFailed: string = '?';
  @State missingReady: string = '?';
  @State restarts: string = '?';
  @State cdState: string = '?';
  @State cdRemaining: string = '?';
  @State plainStyle: CYLAnimatedItemStyle = CYLAnimatedItemStyle.Plain;
  @State plainCdState: string = '?';
  private plainCountdown: CYLAnimatedItemController = new CYLAnimatedItemController();
  @State log: string = '';
  private loaded: CYLAnimatedItemController = new CYLAnimatedItemController();
  private missing: CYLAnimatedItemController = new CYLAnimatedItemController();
  private countdown: CYLAnimatedItemController = new CYLAnimatedItemController();
  private timer: number = -1;
  /** [EN] `animationReady` / `animationFailed` as first read, in the item's `.onAppear`. [CN] 在条目 `.onAppear` 中第一次读到的 `animationReady` / `animationFailed`。 */
  @State slowFirst: string = '?';
  @State missingFirst: string = '?';
  private slow: CYLAnimatedItemController = new CYLAnimatedItemController();

  aboutToAppear(): void {
    CYLAnimatedItemEngines.register('Lottie');
    this.poll();
    this.timer = setInterval(() => this.poll(), 300);
  }

  aboutToDisappear(): void {
    clearInterval(this.timer);
  }

  /** [EN] Copies the controllers' readouts into the labels. [CN] 把控制器的读数复制到标签。 */
  private poll(): void {
    this.ready = `${this.loaded.animationReady}`;
    this.failed = `${this.missing.animationFailed}`;
    this.loadedFailed = `${this.loaded.animationFailed}`;
    this.missingReady = `${this.missing.animationReady}`;
    this.restarts = `${this.loaded.animationRestartCount}`;
    this.cdState = `${this.countdown.countdownState}`;
    this.cdRemaining = `${this.countdown.countdownRemainingSeconds}`;
    this.plainCdState = `${this.plainCountdown.countdownState}`;
  }

  private note(text: string): void {
    this.log = `${text}\n${this.log}`.substring(0, 400);
  }

  /** [EN] An engine view that never reports loaded, as a file that is still loading. [CN] 从不报告已加载的引擎视图，代表仍在加载的文件。 */
  @Builder
  silentAnimation(context: CYLAnimatedItemAnimationContext) {
    Text('…').fontSize(12).fontColor($r('app.color.cyl_label'))
  }

  @Builder
  caption(text: string) {
    Text(text).fontSize(13).fontColor($r('app.color.cyl_inset_caption')).margin({ top: 18, bottom: 6 })
  }

  @Builder
  row(item: CYLP2Row) {
    Row() {
      Text(item.label).fontSize(14).width(190).fontColor($r('app.color.cyl_label'))
      Text(item.value).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id(item.id)
    }
    .width('100%')
    .padding({ left: 16 })
    .accessibilityGroup(true)
    .accessibilityText(`${item.label}: ${item.value}`)
  }

  build() {
    Scroll() {
      Column() {
        this.caption(CYLLocalizedString('animationReady / animationRestartCount (a Lottie file, controller.restartAnimation())'))
        Column({ space: 8 }) {
          CYLAnimatedItemView({
            itemTitle: CYLLocalizedString('Lottie'), itemAccessibilityText: CYLLocalizedString('Lottie item'), image: $r('app.media.startIcon'), animationUrl: 'lottie/green_lottie_tab_home.json',
            iconSize: 56, isItemSelected: true, controller: this.loaded,
          })
            .id('cyl-p2-loaded-item')
          Button(CYLLocalizedString('Restart')).accessibilityText(CYLLocalizedString('Restart')).accessibilityDescription(CYLLocalizedString('Calls restartAnimation()')).id('cyl-p2-restart').onClick(() => {
            this.loaded.restartAnimation();
            this.note('restartAnimation()');
          })
        }
        .width('100%')
        this.row({ label: CYLLocalizedString('animationReady'), value: this.ready, id: 'cyl-p2-ready' })
        this.row({ label: CYLLocalizedString('animationRestartCount'), value: this.restarts, id: 'cyl-p2-restarts' })
        this.row({ label: CYLLocalizedString('animationFailed (the loaded one)'), value: this.loadedFailed, id: 'cyl-p2-loaded-failed' })

        this.caption(CYLLocalizedString('animationFailed (a file that does not exist)'))
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('Missing'), itemAccessibilityText: CYLLocalizedString('Missing file item'), image: $r('app.media.startIcon'), animationUrl: 'lottie/does_not_exist.json',
          iconSize: 40, isItemSelected: true, controller: this.missing,
        })
          .id('cyl-p2-missing-item')
          .onAppear(() => {
            this.missingFirst = `${this.missing.animationReady}`;
          })
        this.row({ label: CYLLocalizedString('animationFailed'), value: this.failed, id: 'cyl-p2-failed' })
        this.row({ label: CYLLocalizedString('animationReady (the missing one)'), value: this.missingReady, id: 'cyl-p2-missing-ready' })
        this.row({ label: 'animationReady, first read (missing)', value: this.missingFirst, id: 'cyl-p2-missing-first' })
        CYLAnimatedItemView({
          itemTitle: 'Slow', itemAccessibilityText: 'item whose engine view never reports loaded', image: $r('app.media.startIcon'),
          animationUrl: 'lottie/green_lottie_tab_home.json', iconSize: 40, isItemSelected: true, controller: this.slow,
          animationBuilder: (context: CYLAnimatedItemAnimationContext) => {
            this.silentAnimation(context)
          },
        })
          .id('cyl-p2-slow-item')
          .onAppear(() => {
            this.slowFirst = `${this.slow.animationReady} ${this.slow.animationFailed}`;
          })
        this.row({ label: 'animationReady animationFailed, first read (still loading)', value: this.slowFirst, id: 'cyl-p2-slow-first' })

        this.caption(CYLLocalizedString('countdownState (0 idle, 1 running, 2 finished) / countdownRemainingSeconds'))
        CYLAnimatedItemView({
          itemTitle: '', itemStyle: CYLAnimatedItemStyle.Countdown, countdownDuration: 20,
          countdownIdleTitle: CYLLocalizedString('Get code'), countdownRunningTitleFormat: CYLLocalizedString('%d s left'), countdownFinishedTitle: CYLLocalizedString('Resend'), controller: this.countdown,
        })
          .id('cyl-p2-countdown-item')
        Row({ space: 8 }) {
          Button(CYLLocalizedString('Start 5 s')).accessibilityText(CYLLocalizedString('Start 5 s')).accessibilityDescription(CYLLocalizedString('Calls startCountdown(5)')).id('cyl-p2-cd-start').onClick(() => {
            this.countdown.startCountdown(5);
            this.note('startCountdown(5)');
          })
          Button(CYLLocalizedString('Reset')).accessibilityText(CYLLocalizedString('Reset')).accessibilityDescription(CYLLocalizedString('Calls resetCountdown()')).id('cyl-p2-cd-reset').onClick(() => {
            this.countdown.resetCountdown();
            this.note('resetCountdown()');
          })
        }
        .margin({ top: 8 })
        this.row({ label: CYLLocalizedString('countdownState'), value: this.cdState, id: 'cyl-p2-cd-state' })
        this.row({ label: CYLLocalizedString('countdownRemainingSeconds'), value: this.cdRemaining, id: 'cyl-p2-cd-remaining' })

        // [EN] A plain item that startCountdown turns into a countdown button; the texts are plain English test text. [CN] startCountdown 会把该普通条目变为倒计时按钮；文字为英文测试文字。
        CYLAnimatedItemView({
          itemId: 'cyl-p2-plain-cd-item', itemTitle: 'Send code', itemStyle: this.plainStyle, countdownRunningTitleFormat: 'wait %d',
          controller: this.plainCountdown,
        })
        Row({ space: 8 }) {
          Button('Start plain').fontSize(12).id('cyl-p2-plain-cd-start').onClick(() => this.plainCountdown.startCountdown(20))
          Button('Start 0').fontSize(12).id('cyl-p2-plain-cd-zero').onClick(() => this.plainCountdown.startCountdown(0))
          Button('Countdown style').fontSize(12).id('cyl-p2-plain-cd-style').onClick(() => {
            this.plainStyle = CYLAnimatedItemStyle.Countdown;
          })
          Button('Plain style').fontSize(12).id('cyl-p2-plain-cd-plain').onClick(() => {
            this.plainStyle = CYLAnimatedItemStyle.Plain;
          })
        }
        this.row({ label: 'countdownState of the plain item', value: this.plainCdState, id: 'cyl-p2-plain-cd-state' })

        this.caption(CYLLocalizedString('log'))
        Text(this.log).fontSize(12).fontColor($r('app.color.cyl_label')).id('cyl-p2-log').width('100%').padding({ left: 16 })
      }
      .width('100%')
      .padding({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.cyl_grouped_background'))
  }
}
