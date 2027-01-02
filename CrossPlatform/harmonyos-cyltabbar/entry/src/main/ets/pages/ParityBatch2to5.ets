import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import {
  CYLAnimatedItemAlignment, CYLAnimatedItemBackgroundStyle, CYLAnimatedItemController, CYLAnimatedItemEngines, CYLAnimatedItemStyle,
  CYLAnimatedItemView
} from 'cyl-animated-item';

const CYL_PARITY_LOTTIE: string = 'lottie/green_lottie_tab_home.json';

/**
 * [EN] HarmonyOS parity batches 2 to 5, one page that shows the members of these batches together: the controller readout
 *      (`animationReady`, `animationFailed`, `animationRestartCount`, `countdownState`, `countdownRemainingSeconds`), the layout props
 *      (`alignment`, `contentInset…`, `accessoryWidth` / `accessoryHeight`, `iconHidden`, `dragMovesView`), the drag callbacks
 *      (`shouldBeginDrag`, `onItemDragEndWithCancel`) and `stopAnimation()` / `showAnimationLastFrame()`. No ohosTest drives this page; the ParityBatch2 to 5 demo pages and their `ParityBatchN.test` cover the same members.
 *      Open it with `cylScreen parity-batch-2-5`. Every control and value has an id (`cyl-all-pN-*`), except the Back button (`cyl-all-back`), for the emulator check.
 * [CN] 鸿蒙对等批次 2 至 5：一个页面集中展示这些批次的成员：控制器读数
 *      （`animationReady`、`animationFailed`、`animationRestartCount`、`countdownState`、`countdownRemainingSeconds`）、布局属性
 *      （`alignment`、`contentInset…`、`accessoryWidth` / `accessoryHeight`、`iconHidden`、`dragMovesView`）、拖动回调
 *      （`shouldBeginDrag`、`onItemDragEndWithCancel`）以及 `stopAnimation()` / `showAnimationLastFrame()`。没有 ohosTest 驱动本页；ParityBatch2 至 5 的演示页及其 `ParityBatchN.test` 覆盖相同的成员。
 *      用 `cylScreen parity-batch-2-5` 打开。除返回按钮（`cyl-all-back`）外，每个控件与数值都有 id（`cyl-all-pN-*`），供模拟器检查使用。
 */
@Entry
@Component
struct ParityBatch2to5 {
  @State readoutText: string = CYLLocalizedString('not read yet');
  @State countdownText: string = CYLLocalizedString('tick -');
  @State allowDrag: boolean = true;
  @State dragLog: string = CYLLocalizedString('no drag yet');
  private readoutController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private countdownController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private holdController: CYLAnimatedItemController = new CYLAnimatedItemController();

  aboutToAppear(): void {
    CYLAnimatedItemEngines.register('Lottie');
  }

  @Builder
  caption(text: string) {
    Text(text)
      .fontSize(13)
      .fontColor($r('app.color.cyl_inset_caption'))
      .margin({ top: 20, bottom: 8 })
  }

  private readCountdown(): string {
    const c: CYLAnimatedItemController = this.countdownController;
    return CYLLocalizedString('state %d, left %d', c.countdownState, c.countdownRemainingSeconds);
  }

  build() {
    Scroll() {
      Column() {
        Row() {
          Text('‹ ' + CYLLocalizedString('Back'))
            .fontSize(16)
            .fontColor($r('app.color.cyl_back_link'))
            .id('cyl-all-back')
            .accessibilityGroup(true)
            .accessibilityText(CYLLocalizedString('Back'))
            .onClick(() => this.getUIContext().getRouter().back())
          Text(CYLLocalizedString('HarmonyOS parity batches 2 to 5'))
            .fontSize(17)
            .fontWeight(FontWeight.Medium)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .margin({ right: 52 })
        }
        .height(44)
        .width('100%')
        .padding({ left: 12 })
        .backgroundColor($r('app.color.cyl_bar_background'))

        // [EN] Batch 2: the controller's readout. [CN] 批次 2：控制器读数。
        this.caption(CYLLocalizedString('batch 2: controller.animationReady / animationFailed / animationRestartCount'))
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('readout'),
          image: $r('app.media.home_highlight'),
          animationUrl: CYL_PARITY_LOTTIE,
          iconSize: 56,
          isItemSelected: true,
          controller: this.readoutController,
        })
          .id('cyl-all-p2-readout-item')
        Row({ space: 8 }) {
          Button(CYLLocalizedString('Read')).accessibilityText(CYLLocalizedString('Read')).id('cyl-all-p2-read').onClick(() => {
            const c: CYLAnimatedItemController = this.readoutController;
            this.readoutText = CYLLocalizedString('ready %@, failed %@, restarts %d', `${c.animationReady}`, `${c.animationFailed}`, c.animationRestartCount);
          })
          Button(CYLLocalizedString('Restart')).accessibilityText(CYLLocalizedString('Restart')).id('cyl-all-p2-restart').onClick(() => this.readoutController.restartAnimation())
          Text(this.readoutText).id('cyl-all-p2-readout').fontSize(13).accessibilityGroup(true).accessibilityText(this.readoutText)
        }

        this.caption(CYLLocalizedString('batch 2: controller.countdownState / countdownRemainingSeconds (0 idle, 1 running, 2 finished)'))
        CYLAnimatedItemView({
          itemTitle: '',
          itemStyle: CYLAnimatedItemStyle.Countdown,
          countdownDuration: 20,
          countdownIdleTitle: CYLLocalizedString('Get code'),
          countdownRunningTitleFormat: CYLLocalizedString('%d s left'),
          countdownFinishedTitle: CYLLocalizedString('Resend'),
          controller: this.countdownController,
          onCountdownTick: (_remaining: number) => {
            this.countdownText = this.readCountdown();
          },
          // [EN] The tick never delivers 0: read the state when the countdown finishes, so the label does not stay at "running". The readout already holds the finished state when this callback runs. [CN] tick 从不给出 0：倒计时结束时读取状态，使标签不停在“运行中”。此回调运行时，读数已是结束状态。
          onCountdownFinish: () => {
            this.countdownText = this.readCountdown();
          },
        })
          .id('cyl-all-p2-countdown')
        Row({ space: 8 }) {
          Button(CYLLocalizedString('Start 5 s')).accessibilityText(CYLLocalizedString('Start 5 s')).id('cyl-all-p2-cd-start').onClick(() => this.countdownController.startCountdown(5))
          Button(CYLLocalizedString('Read')).accessibilityText(CYLLocalizedString('Read the countdown')).id('cyl-all-p2-cd-read').onClick(() => {
            this.countdownText = this.readCountdown();
          })
          Button(CYLLocalizedString('Reset')).accessibilityText(CYLLocalizedString('Reset')).id('cyl-all-p2-cd-reset').onClick(() => {
            this.countdownController.resetCountdown();
            this.countdownText = this.readCountdown();
          })
          Text(this.countdownText).id('cyl-all-p2-cd-readout').fontSize(13).accessibilityGroup(true).accessibilityText(this.countdownText)
        }
        .margin({ top: 8 })

        // [EN] Batch 3: layout props. [CN] 批次 3：布局属性。
        this.caption(CYLLocalizedString('batch 3: alignment Center / Leading in a 300 vp wide container'))
        Column({ space: 8 }) {
          Column() {
            CYLAnimatedItemView({
              itemTitle: CYLLocalizedString('Centered'),
              image: $r('app.media.fishpond_normal'),
              iconSize: 28,
              itemBackgroundStyle: CYLAnimatedItemBackgroundStyle.flat,
              itemBackgroundColor: $r('app.color.cyl_inset_flat_item'),
              alignment: CYLAnimatedItemAlignment.Center,
            })
              .id('cyl-all-p3-align-center')
          }
          .width(300)
          Column() {
            CYLAnimatedItemView({
              itemTitle: CYLLocalizedString('Leading'),
              image: $r('app.media.fishpond_normal'),
              iconSize: 28,
              itemBackgroundStyle: CYLAnimatedItemBackgroundStyle.flat,
              itemBackgroundColor: $r('app.color.cyl_inset_flat_item'),
              alignment: CYLAnimatedItemAlignment.Leading,
            })
              .id('cyl-all-p3-align-leading')
          }
          .width(300)
        }

        this.caption(CYLLocalizedString('batch 3: contentInset 0 / top 8, left 16'))
        Row({ space: 12 }) {
          CYLAnimatedItemView({
            itemTitle: CYLLocalizedString('inset 0'),
            image: $r('app.media.fishpond_normal'),
            iconSize: 28,
            itemBackgroundStyle: CYLAnimatedItemBackgroundStyle.flat,
            itemBackgroundColor: $r('app.color.cyl_inset_flat_item'),
            sizesToContent: true,
            contentInsetTop: 0,
            contentInsetBottom: 0,
            contentInsetLeft: 0,
            contentInsetRight: 0,
          })
            .id('cyl-all-p3-inset-0')
          CYLAnimatedItemView({
            itemTitle: CYLLocalizedString('inset 8 / 16'),
            image: $r('app.media.fishpond_normal'),
            iconSize: 28,
            itemBackgroundStyle: CYLAnimatedItemBackgroundStyle.flat,
            itemBackgroundColor: $r('app.color.cyl_inset_flat_item'),
            sizesToContent: true,
            contentInsetTop: 8,
            contentInsetLeft: 16,
          })
            .id('cyl-all-p3-inset-8-16')
        }

        this.caption(CYLLocalizedString('batch 3: accessory 18 (default) / 28 x 28'))
        Row({ space: 12 }) {
          CYLAnimatedItemView({
            itemTitle: CYLLocalizedString('acc 18'),
            image: $r('app.media.fishpond_normal'),
            iconSize: 28,
            accessoryImage: $r('app.media.home_highlight'),
            sizesToContent: true,
          })
            .id('cyl-all-p3-accessory-18')
          CYLAnimatedItemView({
            itemTitle: CYLLocalizedString('acc 28'),
            image: $r('app.media.fishpond_normal'),
            iconSize: 28,
            accessoryImage: $r('app.media.home_highlight'),
            accessoryWidth: 28,
            accessoryHeight: 28,
            sizesToContent: true,
          })
            .id('cyl-all-p3-accessory-28')
        }

        this.caption(CYLLocalizedString('batch 3: iconHidden false / true (the title stays)'))
        Row({ space: 12 }) {
          CYLAnimatedItemView({
            itemTitle: CYLLocalizedString('icon'),
            image: $r('app.media.fishpond_normal'),
            iconSize: 28,
            sizesToContent: true,
          })
            .id('cyl-all-p3-icon-shown')
          CYLAnimatedItemView({
            itemTitle: CYLLocalizedString('hidden'),
            image: $r('app.media.fishpond_normal'),
            iconSize: 28,
            iconHidden: true,
            sizesToContent: true,
          })
            .id('cyl-all-p3-icon-hidden')
        }

        // [EN] Batches 3 and 4: dragMovesView and the drag callbacks. [CN] 批次 3 与 4：dragMovesView 与拖动回调。
        this.caption(CYLLocalizedString('batches 3 and 4: dragMovesView, shouldBeginDrag, onItemDragEndWithCancel'))
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('Drag me'),
          image: $r('app.media.fishpond_normal'),
          iconSize: 28,
          itemBackgroundStyle: CYLAnimatedItemBackgroundStyle.flat,
          itemBackgroundColor: $r('app.color.cyl_inset_flat_item'),
          sizesToContent: true,
          isDragEnabled: true,
          dragMovesView: true,
          shouldBeginDrag: () => this.allowDrag,
          onItemDragStart: () => {
            this.dragLog = CYLLocalizedString('start');
          },
          onItemDragMove: (dx: number, dy: number) => {
            this.dragLog = CYLLocalizedString('move %d, %d', Math.round(dx), Math.round(dy));
          },
          onItemDragEnd: (dx: number, dy: number) => {
            this.dragLog = CYLLocalizedString('end %d, %d', Math.round(dx), Math.round(dy));
          },
          onItemDragEndWithCancel: (dx: number, dy: number, cancelled: boolean) => {
            this.dragLog = CYLLocalizedString('%@; endWithCancel %d, %d, cancelled %@', this.dragLog, Math.round(dx), Math.round(dy), `${cancelled}`);
          },
        })
          .id('cyl-all-p4-drag-item')
        Row({ space: 8 }) {
          Button(this.allowDrag ? CYLLocalizedString('Veto: off') : CYLLocalizedString('Veto: on')).accessibilityText(this.allowDrag ? CYLLocalizedString('Veto: off') : CYLLocalizedString('Veto: on')).id('cyl-all-p4-veto').onClick(() => {
            this.allowDrag = !this.allowDrag;
            this.dragLog = CYLLocalizedString('no drag yet');
          })
          Text(this.dragLog).id('cyl-all-p4-drag-log').fontSize(13).accessibilityGroup(true).accessibilityText(this.dragLog)
        }
        .margin({ top: 8 })

        // [EN] Batch 5: stopAnimation and showAnimationLastFrame. [CN] 批次 5：stopAnimation 与 showAnimationLastFrame。
        this.caption(CYLLocalizedString('batch 5: stopAnimation (first frame) / showAnimationLastFrame / restartAnimation (plays)'))
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('hold'),
          image: $r('app.media.home_highlight'),
          animationUrl: CYL_PARITY_LOTTIE,
          iconSize: 56,
          isItemSelected: true,
          animationLoops: true,
          animationSpeed: 0.3,
          controller: this.holdController,
        })
          .id('cyl-all-p5-hold-item')
        Row({ space: 8 }) {
          Button(CYLLocalizedString('Stop')).accessibilityText(CYLLocalizedString('Stop')).id('cyl-all-p5-stop').onClick(() => this.holdController.stopAnimation())
          Button(CYLLocalizedString('Last frame')).accessibilityText(CYLLocalizedString('Last frame')).id('cyl-all-p5-last').onClick(() => this.holdController.showAnimationLastFrame())
          Button(CYLLocalizedString('Restart')).accessibilityText(CYLLocalizedString('Restart')).id('cyl-all-p5-restart').onClick(() => this.holdController.restartAnimation())
        }
        .margin({ top: 8 })
      }
      .width('100%')
      .padding({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.cyl_grouped_background'))
  }
}
