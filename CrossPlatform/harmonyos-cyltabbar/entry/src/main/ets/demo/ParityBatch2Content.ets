import { CYLAnimatedItemController, CYLAnimatedItemEngines, CYLAnimatedItemStyle, CYLAnimatedItemView } from 'cyl-animated-item';

/**
 * [EN] HarmonyOS parity batch 2 (PR 884): what a parent reads from `CYLAnimatedItemController`: `animationReady`, `animationFailed`,
 *      `animationRestartCount`, `countdownState` and `countdownRemainingSeconds`. The values are snapshots, so the page polls them every
 *      300 ms into the labels (ids `cyl-p2-*`); the buttons call `restartAnimation()`, `startCountdown(5)` and `resetCountdown()`.
 *      Shown by pages/ParityBatch2 (`cylScreen parity-batch-2`) and by the ohosTest fixture page; `ParityBatch2.test` drives it with the UI driver.
 * [CN] 鸿蒙对等批次 2（PR 884）：父组件从 `CYLAnimatedItemController` 读取的状态：`animationReady`、`animationFailed`、`animationRestartCount`、
 *      `countdownState`、`countdownRemainingSeconds`。这些值是快照，因此页面每 300 ms 轮询一次并写入标签（id `cyl-p2-*`）；按钮调用
 *      `restartAnimation()`、`startCountdown(5)` 与 `resetCountdown()`。由 pages/ParityBatch2（`cylScreen parity-batch-2`）与 ohosTest 的回退页面显示；`ParityBatch2.test`用 UI 驱动操作它。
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
  @State log: string = '';
  private loaded: CYLAnimatedItemController = new CYLAnimatedItemController();
  private missing: CYLAnimatedItemController = new CYLAnimatedItemController();
  private countdown: CYLAnimatedItemController = new CYLAnimatedItemController();
  private timer: number = -1;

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
  }

  private note(text: string): void {
    this.log = `${text}\n${this.log}`.substring(0, 400);
  }

  @Builder
  caption(text: string) {
    Text(text).fontSize(13).fontColor('#8E8E93').margin({ top: 18, bottom: 6 })
  }

  @Builder
  row(item: CYLP2Row) {
    Row() {
      Text(item.label).fontSize(14).width(190)
      Text(item.value).fontSize(14).fontWeight(FontWeight.Bold).id(item.id)
    }
    .width('100%')
    .padding({ left: 16 })
  }

  build() {
    Scroll() {
      Column() {
        this.caption('animationReady / animationRestartCount (a Lottie file, controller.restartAnimation())')
        Column({ space: 8 }) {
          CYLAnimatedItemView({
            itemTitle: 'Lottie', image: $r('app.media.startIcon'), animationUrl: 'lottie/green_lottie_tab_home.json',
            iconSize: 56, isItemSelected: true, controller: this.loaded,
          })
            .id('cyl-p2-loaded-item')
          Button('Restart').id('cyl-p2-restart').onClick(() => {
            this.loaded.restartAnimation();
            this.note('restartAnimation()');
          })
        }
        .width('100%')
        this.row({ label: 'animationReady', value: this.ready, id: 'cyl-p2-ready' })
        this.row({ label: 'animationRestartCount', value: this.restarts, id: 'cyl-p2-restarts' })
        this.row({ label: 'animationFailed (the loaded one)', value: this.loadedFailed, id: 'cyl-p2-loaded-failed' })

        this.caption('animationFailed (a file that does not exist)')
        CYLAnimatedItemView({
          itemTitle: 'Missing', image: $r('app.media.startIcon'), animationUrl: 'lottie/does_not_exist.json',
          iconSize: 40, isItemSelected: true, controller: this.missing,
        })
          .id('cyl-p2-missing-item')
        this.row({ label: 'animationFailed', value: this.failed, id: 'cyl-p2-failed' })
        this.row({ label: 'animationReady (the missing one)', value: this.missingReady, id: 'cyl-p2-missing-ready' })

        this.caption('countdownState (0 idle, 1 running, 2 finished) / countdownRemainingSeconds')
        CYLAnimatedItemView({
          itemTitle: '', itemStyle: CYLAnimatedItemStyle.Countdown, countdownDuration: 20, countdownIdleTitle: 'Get code',
          countdownRunningTitleFormat: '%d s left', countdownFinishedTitle: 'Resend', controller: this.countdown,
        })
          .id('cyl-p2-countdown-item')
        Row({ space: 8 }) {
          Button('Start 5 s').id('cyl-p2-cd-start').onClick(() => {
            this.countdown.startCountdown(5);
            this.note('startCountdown(5)');
          })
          Button('Reset').id('cyl-p2-cd-reset').onClick(() => {
            this.countdown.resetCountdown();
            this.note('resetCountdown()');
          })
        }
        .margin({ top: 8 })
        this.row({ label: 'countdownState', value: this.cdState, id: 'cyl-p2-cd-state' })
        this.row({ label: 'countdownRemainingSeconds', value: this.cdRemaining, id: 'cyl-p2-cd-remaining' })

        this.caption('log')
        Text(this.log).fontSize(12).id('cyl-p2-log').width('100%').padding({ left: 16 })
      }
      .width('100%')
      .padding({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F2F2F7')
  }
}
