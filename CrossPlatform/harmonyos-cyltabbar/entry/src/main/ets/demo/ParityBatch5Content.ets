import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { CYLAnimatedItemController, CYLAnimatedItemEngines, CYLAnimatedItemPlayer, CYLAnimatedItemView } from 'cyl-animated-item';

/**
 * [EN] HarmonyOS parity batch 5 (PR 887): `stopAnimation()` and `showAnimationLastFrame()` of `CYLAnimatedItemController`. A selected,
 *      looping Lottie item with `animationRestingProgress` 0.5; the page keeps the item's engine player (`onAnimationPlayer`) and polls
 *      its `progress` and `isPlaying` into labels (ids `cyl-p5-*`) every 200 ms. The buttons call `stopAnimation()` (progress goes to the
 *      resting progress 0.5, not playing), `showAnimationLastFrame()` (progress 1, not playing) and `restartAnimation()` (plays again).
 *      Shown by pages/ParityBatch5 (`cylScreen parity-batch-5`) and by the ohosTest fixture page; `ParityBatch5.test` drives it with the UI driver.
 * [CN] 鸿蒙对等批次 5（PR 887）：`CYLAnimatedItemController` 的 `stopAnimation()` 与 `showAnimationLastFrame()`。一个选中、循环播放的 Lottie 条目，
 *      `animationRestingProgress` 为 0.5；页面保存条目的引擎播放器（`onAnimationPlayer`），每 200 ms 把其 `progress` 与 `isPlaying` 轮询写入标签
 *      （id `cyl-p5-*`）。按钮调用 `stopAnimation()`（进度回到静止进度 0.5，不播放）、`showAnimationLastFrame()`（进度 1，不播放）与
 *      `restartAnimation()`（重新播放）。由 pages/ParityBatch5（`cylScreen parity-batch-5`）与 ohosTest 的回退页面显示；`ParityBatch5.test`用 UI 驱动操作它。
 */
@Component
export struct ParityBatch5Content {
  @State progress: string = 'no player';
  @State playing: string = '?';
  @State plainProgress: string = 'no player';
  @State plainPlaying: string = '?';
  @State log: string = '';
  private controller: CYLAnimatedItemController = new CYLAnimatedItemController();
  private player: CYLAnimatedItemPlayer | undefined = undefined;
  private plainController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private plainPlayer: CYLAnimatedItemPlayer | undefined = undefined;
  private timer: number = -1;

  aboutToAppear(): void {
    CYLAnimatedItemEngines.register('Lottie');
    this.timer = setInterval(() => this.poll(), 200);
  }

  aboutToDisappear(): void {
    clearInterval(this.timer);
  }

  private poll(): void {
    const player = this.player;
    if (player === undefined) {
      this.progress = 'no player';
      this.playing = '?';
    } else {
      const value = player.progress;
      this.progress = value === undefined ? 'none' : value.toFixed(2);
      this.playing = `${player.isPlaying}`;
    }
    const plain = this.plainPlayer;
    if (plain === undefined) {
      this.plainProgress = 'no player';
      this.plainPlaying = '?';
    } else {
      const plainValue = plain.progress;
      this.plainProgress = plainValue === undefined ? 'none' : plainValue.toFixed(2);
      this.plainPlaying = `${plain.isPlaying}`;
    }
  }

  private note(text: string): void {
    this.log = `${text}\n${this.log}`.substring(0, 300);
  }

  build() {
    Scroll() {
      Column() {
        Text(CYLLocalizedString('selected, looping Lottie item, animationRestingProgress 0.5')).fontSize(13)
          .fontColor($r('app.color.cyl_inset_caption')).margin({ top: 16, bottom: 8 })
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('Lottie'), itemAccessibilityText: CYLLocalizedString('Lottie item with a resting progress of 0.5'), image: $r('app.media.startIcon'), animationUrl: 'lottie/green_lottie_tab_home.json',
          iconSize: 96, isItemSelected: true, animationLoops: true, animationSpeed: 0.3, animationRestingProgress: 0.5,
          controller: this.controller,
          onAnimationPlayer: (player: CYLAnimatedItemPlayer | undefined) => {
            this.player = player;
          },
        })
          .id('cyl-p5-item')
        Row({ space: 8 }) {
          Button(CYLLocalizedString('Stop')).accessibilityText(CYLLocalizedString('Stop')).accessibilityDescription(CYLLocalizedString('Calls stopAnimation()')).id('cyl-p5-stop').onClick(() => {
            this.controller.stopAnimation();
            this.note('stopAnimation()');
          })
          Button(CYLLocalizedString('Last frame')).accessibilityText(CYLLocalizedString('Last frame')).accessibilityDescription(CYLLocalizedString('Calls showAnimationLastFrame()')).id('cyl-p5-last').onClick(() => {
            this.controller.showAnimationLastFrame();
            this.note('showAnimationLastFrame()');
          })
          Button(CYLLocalizedString('Restart')).accessibilityText(CYLLocalizedString('Restart')).accessibilityDescription(CYLLocalizedString('Calls restartAnimation()')).id('cyl-p5-restart').onClick(() => {
            this.controller.restartAnimation();
            this.note('restartAnimation()');
          })
        }
        .margin({ top: 12 })
        Row() {
          Text(CYLLocalizedString('player.progress')).fontSize(14).width(170).fontColor($r('app.color.cyl_label'))
          Text(this.progress).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p5-progress')
        }
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('player.progress')}: ${this.progress}`)
        .width('100%').padding({ left: 16 }).margin({ top: 12 })
        Row() {
          Text(CYLLocalizedString('player.isPlaying')).fontSize(14).width(170).fontColor($r('app.color.cyl_label'))
          Text(this.playing).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p5-playing')
        }
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('player.isPlaying')}: ${this.playing}`)
        .width('100%').padding({ left: 16 })
        Text(CYLLocalizedString('a second item without a resting progress (resting 0), looping at speed 1')).fontSize(13)
          .fontColor($r('app.color.cyl_inset_caption')).margin({ top: 16, bottom: 8 })
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('Plain'), itemAccessibilityText: CYLLocalizedString('Lottie item without a resting progress'), image: $r('app.media.startIcon'), animationUrl: 'lottie/green_lottie_tab_home.json',
          iconSize: 96, isItemSelected: true, animationLoops: true, controller: this.plainController,
          onAnimationPlayer: (player: CYLAnimatedItemPlayer | undefined) => {
            this.plainPlayer = player;
          },
        })
          .id('cyl-p5-plain-item')
        Row({ space: 8 }) {
          Button(CYLLocalizedString('Stop')).accessibilityText(CYLLocalizedString('Stop')).accessibilityDescription(CYLLocalizedString('Calls stopAnimation()')).id('cyl-p5-plain-stop').onClick(() => {
            this.plainController.stopAnimation();
            this.note('plain stopAnimation()');
          })
          Button(CYLLocalizedString('Last frame')).accessibilityText(CYLLocalizedString('Last frame')).accessibilityDescription(CYLLocalizedString('Calls showAnimationLastFrame()')).id('cyl-p5-plain-last').onClick(() => {
            this.plainController.showAnimationLastFrame();
            this.note('plain showAnimationLastFrame()');
          })
          Button(CYLLocalizedString('Restart')).accessibilityText(CYLLocalizedString('Restart')).accessibilityDescription(CYLLocalizedString('Calls restartAnimation()')).id('cyl-p5-plain-restart').onClick(() => {
            this.plainController.restartAnimation();
            this.note('plain restartAnimation()');
          })
        }
        .margin({ top: 12 })
        Row() {
          Text(CYLLocalizedString('plain player.progress')).fontSize(14).width(170).fontColor($r('app.color.cyl_label'))
          Text(this.plainProgress).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p5-plain-progress')
        }
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('plain player.progress')}: ${this.plainProgress}`)
        .width('100%').padding({ left: 16 }).margin({ top: 12 })
        Row() {
          Text(CYLLocalizedString('plain player.isPlaying')).fontSize(14).width(170).fontColor($r('app.color.cyl_label'))
          Text(this.plainPlaying).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p5-plain-playing')
        }
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('plain player.isPlaying')}: ${this.plainPlaying}`)
        .width('100%').padding({ left: 16 })
        Text(this.log).fontSize(12).fontColor($r('app.color.cyl_label')).id('cyl-p5-log').width('100%').padding({ left: 16, top: 12 })
      }
      .width('100%')
      .padding({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.cyl_grouped_background'))
  }
}
