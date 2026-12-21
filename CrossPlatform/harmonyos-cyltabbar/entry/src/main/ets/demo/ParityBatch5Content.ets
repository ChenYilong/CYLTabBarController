import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import {
  CYLAnimatedItemController, CYLAnimatedItemEngines, CYLAnimatedItemGIF, CYLAnimatedItemPlayer, CYLAnimatedItemSVGA, CYLAnimatedItemView
} from 'cyl-animated-item';

/**
 * [EN] HarmonyOS parity batch 5: `stopAnimation()` and `showAnimationLastFrame()` of `CYLAnimatedItemController`. A selected,
 *      looping Lottie item with `animationRestingProgress` 0.5; the page keeps the item's engine player (`onAnimationPlayer`) and polls
 *      its `progress` and `isPlaying` into labels (ids `cyl-p5-*`) every 200 ms. The buttons call `stopAnimation()` (progress goes to the
 *      resting progress 0.5, not playing), `showAnimationLastFrame()` (progress 1, not playing) and `restartAnimation()` (plays again).
 *      A second, plain item (ids `cyl-p5-plain-item`, `cyl-p5-plain-stop`, `cyl-p5-plain-last`, `cyl-p5-plain-restart`) is a selected, looping Lottie item that sets neither `animationRestingProgress` nor `animationSpeed`; the page keeps its engine player the same way,
 *      polls its `progress` and `isPlaying` into the labels `cyl-p5-plain-progress` and `cyl-p5-plain-playing`, and its buttons call the same three methods on its own controller.
 *      A third, selected Lottie item plays once (`animationLoops` off) and shows its still image when the pass ends (`showsImageWhenAnimationEnds`); the page counts its `onAnimationEnd` calls (id `cyl-p5-once-ends`), and its
 *      buttons (ids `cyl-p5-once-stop`, `cyl-p5-once-last`, `cyl-p5-once-restart`) call the same three controller methods.
 *      The labels `cyl-p5-progress`, `cyl-p5-playing`, `cyl-p5-plain-progress`, `cyl-p5-plain-playing` and `cyl-p5-once-ends` carry machine-readable English text on purpose (the ohosTest parses it). They are not marked `accessibilityLevel('no')`: on the emulator the UI driver reads a label marked that way as empty text.
 *      A GIF item and an SVGA item (ids `cyl-p5-gif-*`, `cyl-p5-svga-*`; selected, looping) have the same two labels and the buttons for `stopAnimation()`,
 *      `showAnimationLastFrame()` and `restartAnimation()`: UNVERIFIED (static, 2026-12-21).
 *      Shown by pages/ParityBatch5 (`cylScreen parity-batch-5`) and by the ohosTest fixture page; `ParityBatch5.test` drives it with the UI driver.
 * [CN] 鸿蒙对等批次 5：`CYLAnimatedItemController` 的 `stopAnimation()` 与 `showAnimationLastFrame()`。一个选中、循环播放的 Lottie 条目，
 *      `animationRestingProgress` 为 0.5；页面保存条目的引擎播放器（`onAnimationPlayer`），每 200 ms 把其 `progress` 与 `isPlaying` 轮询写入标签
 *      （id `cyl-p5-*`）。按钮调用 `stopAnimation()`（进度回到静止进度 0.5，不播放）、`showAnimationLastFrame()`（进度 1，不播放）与
 *      `restartAnimation()`（重新播放）。
 *      第二个是普通条目（id `cyl-p5-plain-item`、`cyl-p5-plain-stop`、`cyl-p5-plain-last`、`cyl-p5-plain-restart`），为选中、循环播放的 Lottie 条目，既不设置 `animationRestingProgress` 也不设置 `animationSpeed`；页面以同样的方式保存其引擎播放器，
 *      把其 `progress` 与 `isPlaying` 轮询写入标签 `cyl-p5-plain-progress` 与 `cyl-p5-plain-playing`，其按钮在它自己的控制器上调用同样的三个方法。
 *      第三个选中的 Lottie 条目只播放一次（`animationLoops` 关闭），播放结束时显示静态图片（`showsImageWhenAnimationEnds`）；页面统计其 `onAnimationEnd` 的调用次数（id `cyl-p5-once-ends`），
 *      其按钮（id `cyl-p5-once-stop`、`cyl-p5-once-last`、`cyl-p5-once-restart`）调用同样的三个控制器方法。
 *      标签 `cyl-p5-progress`、`cyl-p5-playing`、`cyl-p5-plain-progress`、`cyl-p5-plain-playing` 与 `cyl-p5-once-ends` 有意携带可由机器解析的英文文字（ohosTest 会解析它）。它们没有标记 `accessibilityLevel('no')`：在模拟器上，UI 驱动把这样标记的标签读成空文字。
 *      另有一个 GIF 条目与一个 SVGA 条目（id `cyl-p5-gif-*`、`cyl-p5-svga-*`；选中、循环播放），带同样的两个标签以及调用 `stopAnimation()`、
 *      `showAnimationLastFrame()` 和 `restartAnimation()` 的按钮：未验证（静态编写，2026-12-21）。
 *      由 pages/ParityBatch5（`cylScreen parity-batch-5`）与 ohosTest 的夹具页面显示；`ParityBatch5.test`用 UI 驱动操作它。
 */
@Component
export struct ParityBatch5Content {
  @State progress: string = 'no player';
  @State playing: string = '?';
  @State plainProgress: string = 'no player';
  @State plainPlaying: string = '?';
  @State onceEnds: number = 0;
  @State log: string = '';
  @State gifProgress: string = 'no player';
  @State gifPlaying: string = '?';
  @State svgaProgress: string = 'no player';
  @State svgaPlaying: string = '?';
  private gifController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private gifPlayer: CYLAnimatedItemPlayer | undefined = undefined;
  private svgaController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private svgaPlayer: CYLAnimatedItemPlayer | undefined = undefined;
  private controller: CYLAnimatedItemController = new CYLAnimatedItemController();
  private player: CYLAnimatedItemPlayer | undefined = undefined;
  private plainController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private plainPlayer: CYLAnimatedItemPlayer | undefined = undefined;
  private onceController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private timer: number = -1;

  aboutToAppear(): void {
    CYLAnimatedItemEngines.register('Lottie');
    CYLAnimatedItemGIF.register();
    CYLAnimatedItemSVGA.register();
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
    this.gifProgress = this.progressText(this.gifPlayer);
    this.gifPlaying = this.gifPlayer === undefined ? '?' : `${this.gifPlayer.isPlaying}`;
    this.svgaProgress = this.progressText(this.svgaPlayer);
    this.svgaPlaying = this.svgaPlayer === undefined ? '?' : `${this.svgaPlayer.isPlaying}`;
  }

  private progressText(player: CYLAnimatedItemPlayer | undefined): string {
    if (player === undefined) {
      return 'no player';
    }
    const value = player.progress;
    return value === undefined ? 'none' : value.toFixed(2);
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
        Text(CYLLocalizedString('a third item that plays once and shows its image when the animation ends')).fontSize(13)
          .fontColor($r('app.color.cyl_inset_caption')).margin({ top: 16, bottom: 8 })
        CYLAnimatedItemView({
          itemId: 'cyl-p5-once', itemTitle: CYLLocalizedString('Once'), itemAccessibilityText: CYLLocalizedString('Lottie item that plays once'), image: $r('app.media.startIcon'), animationUrl: 'lottie/green_lottie_tab_home.json',
          iconSize: 96, isItemSelected: true, animationLoops: false, showsImageWhenAnimationEnds: true, animationSpeed: 2, controller: this.onceController,
          onAnimationEnd: () => {
            this.onceEnds += 1;
          },
        })
          .id('cyl-p5-once-item')
        Row({ space: 8 }) {
          Button(CYLLocalizedString('Stop')).accessibilityText(CYLLocalizedString('Stop')).accessibilityDescription(CYLLocalizedString('Calls stopAnimation()')).id('cyl-p5-once-stop').onClick(() => {
            this.onceController.stopAnimation();
            this.note('once stopAnimation()');
          })
          Button(CYLLocalizedString('Last frame')).accessibilityText(CYLLocalizedString('Last frame')).accessibilityDescription(CYLLocalizedString('Calls showAnimationLastFrame()')).id('cyl-p5-once-last').onClick(() => {
            this.onceController.showAnimationLastFrame();
            this.note('once showAnimationLastFrame()');
          })
          Button(CYLLocalizedString('Restart')).accessibilityText(CYLLocalizedString('Restart')).accessibilityDescription(CYLLocalizedString('Calls restartAnimation()')).id('cyl-p5-once-restart').onClick(() => {
            this.onceController.restartAnimation();
            this.note('once restartAnimation()');
          })
        }
        .margin({ top: 12 })
        Row() {
          Text(CYLLocalizedString('onAnimationEnd calls')).fontSize(14).width(170).fontColor($r('app.color.cyl_label'))
          Text(`${this.onceEnds}`).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p5-once-ends')
        }
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('onAnimationEnd calls')}: ${this.onceEnds}`)
        .width('100%').padding({ left: 16 }).margin({ top: 12 })
        Text(CYLLocalizedString('a GIF item and an SVGA item, selected and looping')).fontSize(13)
          .fontColor($r('app.color.cyl_inset_caption')).margin({ top: 16, bottom: 8 })
        CYLAnimatedItemView({
          itemTitle: 'GIF', itemAccessibilityText: CYLLocalizedString('GIF item'), image: $r('app.media.startIcon'), animationUrl: 'gif/cyl_tab_sample_animated.gif',
          iconSize: 96, isItemSelected: true, animationLoops: true, controller: this.gifController,
          onAnimationPlayer: (player: CYLAnimatedItemPlayer | undefined) => {
            this.gifPlayer = player;
          },
        })
          .id('cyl-p5-gif-item')
        Row({ space: 8 }) {
          Button(CYLLocalizedString('Stop')).accessibilityText(`GIF: ${CYLLocalizedString('Stop')}`).accessibilityDescription(CYLLocalizedString('Calls stopAnimation()')).id('cyl-p5-gif-stop').onClick(() => {
            this.gifController.stopAnimation();
            this.note('gif stopAnimation()');
          })
          Button(CYLLocalizedString('Last frame')).accessibilityText(`GIF: ${CYLLocalizedString('Last frame')}`).accessibilityDescription(CYLLocalizedString('Calls showAnimationLastFrame()')).id('cyl-p5-gif-last').onClick(() => {
            this.gifController.showAnimationLastFrame();
            this.note('gif showAnimationLastFrame()');
          })
          Button(CYLLocalizedString('Restart')).accessibilityText(`GIF: ${CYLLocalizedString('Restart')}`).accessibilityDescription(CYLLocalizedString('Calls restartAnimation()')).id('cyl-p5-gif-restart').onClick(() => {
            this.gifController.restartAnimation();
            this.note('gif restartAnimation()');
          })
        }
        .margin({ top: 12 })
        Row() {
          Text(CYLLocalizedString('player.progress')).fontSize(14).width(170).fontColor($r('app.color.cyl_label'))
          Text(this.gifProgress).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p5-gif-progress')
        }
        .accessibilityGroup(true)
        .accessibilityText(`GIF ${CYLLocalizedString('player.progress')}: ${this.gifProgress}`)
        .width('100%').padding({ left: 16 }).margin({ top: 12 })
        Row() {
          Text(CYLLocalizedString('player.isPlaying')).fontSize(14).width(170).fontColor($r('app.color.cyl_label'))
          Text(this.gifPlaying).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p5-gif-playing')
        }
        .accessibilityGroup(true)
        .accessibilityText(`GIF ${CYLLocalizedString('player.isPlaying')}: ${this.gifPlaying}`)
        .width('100%').padding({ left: 16 })
        CYLAnimatedItemView({
          itemTitle: 'SVGA', itemAccessibilityText: CYLLocalizedString('SVGA item'), image: $r('app.media.startIcon'), animationUrl: 'svga/tab_home.svga',
          iconSize: 96, isItemSelected: true, animationLoops: true, controller: this.svgaController,
          onAnimationPlayer: (player: CYLAnimatedItemPlayer | undefined) => {
            this.svgaPlayer = player;
          },
        })
          .id('cyl-p5-svga-item')
        Row({ space: 8 }) {
          Button(CYLLocalizedString('Stop')).accessibilityText(`SVGA: ${CYLLocalizedString('Stop')}`).accessibilityDescription(CYLLocalizedString('Calls stopAnimation()')).id('cyl-p5-svga-stop').onClick(() => {
            this.svgaController.stopAnimation();
            this.note('svga stopAnimation()');
          })
          Button(CYLLocalizedString('Last frame')).accessibilityText(`SVGA: ${CYLLocalizedString('Last frame')}`).accessibilityDescription(CYLLocalizedString('Calls showAnimationLastFrame()')).id('cyl-p5-svga-last').onClick(() => {
            this.svgaController.showAnimationLastFrame();
            this.note('svga showAnimationLastFrame()');
          })
          Button(CYLLocalizedString('Restart')).accessibilityText(`SVGA: ${CYLLocalizedString('Restart')}`).accessibilityDescription(CYLLocalizedString('Calls restartAnimation()')).id('cyl-p5-svga-restart').onClick(() => {
            this.svgaController.restartAnimation();
            this.note('svga restartAnimation()');
          })
        }
        .margin({ top: 12 })
        Row() {
          Text(CYLLocalizedString('player.progress')).fontSize(14).width(170).fontColor($r('app.color.cyl_label'))
          Text(this.svgaProgress).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p5-svga-progress')
        }
        .accessibilityGroup(true)
        .accessibilityText(`SVGA ${CYLLocalizedString('player.progress')}: ${this.svgaProgress}`)
        .width('100%').padding({ left: 16 }).margin({ top: 12 })
        Row() {
          Text(CYLLocalizedString('player.isPlaying')).fontSize(14).width(170).fontColor($r('app.color.cyl_label'))
          Text(this.svgaPlaying).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p5-svga-playing')
        }
        .accessibilityGroup(true)
        .accessibilityText(`SVGA ${CYLLocalizedString('player.isPlaying')}: ${this.svgaPlaying}`)
        .width('100%').padding({ left: 16 })
        // [EN] The page ends with this 500 vp spacer, so no label that a case reads is within the last 500 vp of the scrolled content. [CN] 页面以这个 500 vp 的空白块结束，所以用例读取的标签都不在滚动内容最后的 500 vp 之内。
        Column().width('100%').height(500).accessibilityLevel('no')
      }
      .width('100%')
      .padding({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.cyl_grouped_background'))
  }
}
