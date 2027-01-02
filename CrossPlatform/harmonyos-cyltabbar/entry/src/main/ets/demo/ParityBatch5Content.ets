import { LengthMetrics } from '@kit.ArkUI';
import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import {
  CYLAnimatedItemAnimationContext, CYLAnimatedItemController, CYLAnimatedItemEngines, CYLAnimatedItemGIF, CYLAnimatedItemPlayer,
  CYLAnimatedItemStackItem, CYLAnimatedItemStackModel, CYLAnimatedItemStackView, CYLAnimatedItemSVGA, CYLAnimatedItemView
} from 'cyl-animated-item';
import { LifecycleCenter } from 'cyl-utils';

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
 *      由 pages/ParityBatch5（`cylScreen parity-batch-5`）与 ohosTest 的夹具页面显示；`ParityBatch5.test`用 UI 驱动操作它。
 */
/**
 * [EN] One probe item of the playback cases added on 2026-12-24, with its own controller and engine player. The page shows one at a time,
 *      so every show is a new item. Its labels `cyl-p5-<kind>-progress` / `-playing` carry machine-readable English text for the ohosTest.
 *      The new titles and button labels are plain English test text, not localized.
 * [CN] 2026-12-24 新增播放用例的一个探测条目，带自己的控制器与引擎播放器。页面一次只显示一个，所以每次显示都是新条目。
 *      标签 `cyl-p5-<kind>-progress` / `-playing` 是供 ohosTest 读取的英文机器文本。新增的标题与按钮文字是未本地化的英文测试文字。
 */
@Component
struct CYLP5Probe {
  kind: string = '';
  url: string = 'lottie/green_lottie_tab_home.json';
  resting: number = 0;
  once: boolean = false;
  hostDriven: boolean = false;
  /** [EN] 'stop' or 'last': called from the item's own `.onAppear`, before its engine player exists. [CN] 'stop' 或 'last'：在条目自己的 `.onAppear` 中调用，此时引擎播放器尚不存在。 */
  early: string = '';
  /** [EN] `showsLastFrameWhenSelected` of a new item; its `Flag` button turns it over. [CN] 新条目的 `showsLastFrameWhenSelected`；它的 `Flag` 按钮将其反转。 */
  flagOn: boolean = false;
  unselected: boolean = false;
  /** [EN] Restarts the item from `onAnimationEnd` until it has ended three times. [CN] 在 `onAnimationEnd` 中重播条目，直到结束三次。 */
  restartsInEnd: boolean = false;
  /** [EN] The item's `animationSpeed`. [CN] 条目的 `animationSpeed`。 */
  speed: number = 1;
  /** [EN] The number of ends, then the ms between each two. [CN] 结束次数，其后是每两次结束之间的毫秒数。 */
  @State ends: string = '0';
  private endTimes: number[] = [];
  /** [EN] The resting progress the `rest` button sets; negative: no button. [CN] `rest` 按钮设置的静止进度；负数表示没有该按钮。 */
  movedResting: number = -1;
  controller: CYLAnimatedItemController = new CYLAnimatedItemController();
  @State restingNow: number = 0;
  @State driven: boolean = true;
  @State progress: string = 'no player';
  @State playing: string = '?';
  @State loops: boolean = false;
  @State lastFrameFlag: boolean = false;
  private player: CYLAnimatedItemPlayer | undefined = undefined;
  private timer: number = -1;

  aboutToAppear(): void {
    this.loops = !this.once;
    this.lastFrameFlag = this.flagOn;
    this.restingNow = this.resting;
    this.driven = !this.hostDriven;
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
      return;
    }
    const value = player.progress;
    this.progress = value === undefined ? 'none' : value.toFixed(2);
    this.playing = `${player.isPlaying}`;
  }

  private noteEnd(): void {
    this.endTimes.push(Date.now());
    let text: string = `${this.endTimes.length}`;
    for (let index = 1; index < this.endTimes.length; index++) {
      text += ` ${this.endTimes[index] - this.endTimes[index - 1]}`;
    }
    this.ends = text;
    if (this.endTimes.length < 3) {
      this.controller.restartAnimation();
    }
  }

  @Builder
  press(part: string, label: string, action: () => void) {
    Button(label).fontSize(12).accessibilityText(`${this.kind}: ${label}`).id(`cyl-p5-${this.kind}-${part}`).onClick(action)
  }

  build() {
    Column({ space: 8 }) {
      CYLAnimatedItemView({
        itemId: `cyl-p5-${this.kind}`, itemTitle: this.kind, itemAccessibilityText: this.kind, image: $r('app.media.startIcon'),
        animationUrl: this.url, iconSize: 96, isItemSelected: !this.unselected, animationLoops: this.loops, animationRestingProgress: this.restingNow,
        showsImageWhenAnimationEnds: this.once, drivesAnimationPlayback: this.driven, controller: this.controller,
        showsLastFrameWhenSelected: this.lastFrameFlag,
        animationSpeed: this.speed,
        onAnimationEnd: () => {
          if (this.restartsInEnd) {
            this.noteEnd();
          }
        },
        onAnimationPlayer: (player: CYLAnimatedItemPlayer | undefined) => {
          this.player = player;
          if (this.hostDriven && player !== undefined) {
            player.loops = !this.once;
            player.play();
          }
        },
      })
        .id(`cyl-p5-${this.kind}-item`)
        .onAppear(() => {
          if (this.early === 'stop') {
            this.controller.stopAnimation();
          } else if (this.early === 'last') {
            this.controller.showAnimationLastFrame();
          }
        })
      Row({ space: 6 }) {
        this.press('stop', 'Stop', () => this.controller.stopAnimation())
        this.press('last', 'Last frame', () => this.controller.showAnimationLastFrame())
        this.press('restart', 'Restart', () => {
          this.controller.restartAnimation();
          if (this.hostDriven) {
            this.player?.play();
          }
        })
      }
      Row({ space: 6 }) {
        this.press('loop', 'Loop', () => {
          this.loops = true;
        })
        this.press('player-last', 'Player last', () => this.player?.stopAtProgress(1))
        this.press('player-stop', 'Player stop', () => this.player?.stopAtProgress(0))
        this.press('flag', 'Flag', () => {
          this.lastFrameFlag = !this.lastFrameFlag;
        })
      }
      Row({ space: 6 }) {
        if (this.movedResting >= 0) {
          this.press('rest', 'New resting', () => {
            this.restingNow = this.movedResting;
          })
        }
        if (this.hostDriven) {
          this.press('drive', 'Item drives', () => {
            this.driven = true;
          })
        }
      }
      Row({ space: 12 }) {
        Text(this.progress).fontSize(14).fontColor($r('app.color.cyl_label')).id(`cyl-p5-${this.kind}-progress`)
        Text(this.playing).fontSize(14).fontColor($r('app.color.cyl_label')).id(`cyl-p5-${this.kind}-playing`)
        if (this.restartsInEnd) {
          Text(this.ends).fontSize(14).fontColor($r('app.color.cyl_label')).id(`cyl-p5-${this.kind}-ends`)
        }
      }
    }
  }
}

/**
 * [EN] A play-once item with its own `animationBuilder` (kind `own`): it reports loaded, then ends its pass 1.5 s later, and 2.5 s after each restart.
 * [CN] 使用自定义 `animationBuilder` 的只播放一次条目（kind 为 `own`）：先报告已加载，1.5 秒后结束这一遍；每次重播后则在 2.5 秒后结束。
 */
@Component
struct CYLP5Own {
  private controller: CYLAnimatedItemController = new CYLAnimatedItemController();
  /** [EN] The progress the builder was last held at. [CN] builder 最近一次被停住的进度。 */
  @State held: string = 'none';
  private pass: number = -1;

  aboutToDisappear(): void {
    clearTimeout(this.pass);
  }

  private run(context: CYLAnimatedItemAnimationContext, millis: number): void {
    clearTimeout(this.pass);
    this.pass = setTimeout(() => context.onEnded(), millis);
  }

  @Builder
  ownAnimation(context: CYLAnimatedItemAnimationContext) {
    Text('own').fontSize(12).onAppear(() => {
      context.setRestartHandler(() => this.run(context, 2500));
      context.setHoldHandler?.((progress: number) => {
        this.held = progress.toFixed(2);
      });
      context.onLoaded();
      this.run(context, 1500);
    })
  }

  build() {
    Column({ space: 8 }) {
      CYLAnimatedItemView({
        itemId: 'cyl-p5-own', itemTitle: 'own', itemAccessibilityText: 'own', image: $r('app.media.startIcon'),
        animationUrl: 'lottie/green_lottie_tab_home.json', iconSize: 96, isItemSelected: true, showsImageWhenAnimationEnds: true,
        controller: this.controller, animationRestingProgress: 0.5,
        animationBuilder: (context: CYLAnimatedItemAnimationContext) => {
          this.ownAnimation(context)
        },
      })
        .id('cyl-p5-own-item')
      Row({ space: 6 }) {
        Button('Stop').fontSize(12).accessibilityText('own: Stop').id('cyl-p5-own-stop').onClick(() => this.controller.stopAnimation())
        Button('Last frame').fontSize(12).accessibilityText('own: Last frame').id('cyl-p5-own-last').onClick(() => this.controller.showAnimationLastFrame())
        Button('Restart').fontSize(12).accessibilityText('own: Restart').id('cyl-p5-own-restart').onClick(() => this.controller.restartAnimation())
      }
      Text(this.held).fontSize(14).fontColor($r('app.color.cyl_label')).id('cyl-p5-own-hold')
    }
  }
}

/**
 * [EN] A stack with one Lottie item, its controller and no own `animationBuilder`: the built-in engine view plays it.
 * [CN] 只有一个 Lottie 条目及其控制器、且没有自定义 `animationBuilder` 的堆叠：由内置引擎视图播放。
 */
@Component
struct CYLP5EngineStack {
  @State ready: string = 'false';
  private model: CYLAnimatedItemStackModel = new CYLAnimatedItemStackModel();
  private controller: CYLAnimatedItemController = new CYLAnimatedItemController();
  private timer: number = -1;

  aboutToAppear(): void {
    const item = new CYLAnimatedItemStackItem('engine', $r('app.media.startIcon'), 'lottie/green_lottie_tab_home.json');
    item.id = 'cyl-p5-engine';
    item.controller = this.controller;
    this.model.hugsContent = true;
    this.model.append(item);
    this.timer = setInterval(() => {
      this.ready = `${this.controller.animationReady}`;
    }, 200);
  }

  aboutToDisappear(): void {
    clearInterval(this.timer);
  }

  build() {
    Column({ space: 8 }) {
      CYLAnimatedItemStackView({ model: this.model })
      Row({ space: 6 }) {
        Button('Restart').fontSize(12).accessibilityText('engine: Restart').id('cyl-p5-engine-restart')
          .onClick(() => this.controller.restartAnimation())
        // [EN] The stop comes 300 ms into the 1 s pass, so it does not depend on how fast a test can tap. [CN] 在 1 秒的一遍播放进行 300 ms 时停住，因此不取决于测试点击的速度。
        Button('Restart, stop').fontSize(12).accessibilityText('engine: Restart, stop').id('cyl-p5-engine-halt').onClick(() => {
          this.controller.restartAnimation();
          setTimeout(() => this.controller.stopAnimation(), 300);
        })
        Button('Stop').fontSize(12).accessibilityText('engine: Stop').id('cyl-p5-engine-stop')
          .onClick(() => this.controller.stopAnimation())
      }
      Text(this.ready).fontSize(14).fontColor($r('app.color.cyl_label')).id('cyl-p5-engine-ready')
    }
  }
}

/** [EN] Two stack items with a controller each and an own builder that reports its holds. [CN] 两个各有控制器的堆叠条目，以及报告停住的自定义 builder。 */
@Component
struct CYLP5Stack {
  @State first: string = 'none';
  @State second: string = 'none';
  private model: CYLAnimatedItemStackModel = new CYLAnimatedItemStackModel();
  private firstController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private other?: CYLAnimatedItemStackItem;

  aboutToAppear(): void {
    const one = new CYLAnimatedItemStackItem('first', $r('app.media.startIcon'), 'lottie/green_lottie_tab_home.json');
    const two = new CYLAnimatedItemStackItem('second', $r('app.media.startIcon'), 'gif/cyl_tab_sample_animated.gif');
    one.controller = this.firstController;
    two.controller = new CYLAnimatedItemController();
    this.other = two;
    this.model.hugsContent = true;
    this.model.append(one);
    this.model.append(two);
  }

  @Builder
  ownAnimation(context: CYLAnimatedItemAnimationContext) {
    Text('stack').fontSize(12).onAppear(() => {
      context.setHoldHandler?.((progress: number) => {
        if (context.url.startsWith('gif/')) {
          this.second = progress.toFixed(2);
        } else {
          this.first = progress.toFixed(2);
        }
      });
      context.onLoaded();
    })
  }

  build() {
    Column({ space: 8 }) {
      CYLAnimatedItemStackView({
        model: this.model,
        animationBuilder: (context: CYLAnimatedItemAnimationContext) => {
          this.ownAnimation(context)
        },
      })
      Row({ space: 6 }) {
        Button('Stop first').fontSize(12).accessibilityText('stack: Stop first').id('cyl-p5-stack-stop')
          .onClick(() => this.firstController.stopAnimation())
        Button('Last first').fontSize(12).accessibilityText('stack: Last first').id('cyl-p5-stack-last')
          .onClick(() => this.firstController.showAnimationLastFrame())
      }
      Row({ space: 6 }) {
        Button('Change others').fontSize(12).accessibilityText('stack: Change others').id('cyl-p5-stack-change').onClick(() => {
          if (this.other !== undefined) {
            this.other.title = 'renamed-item';
            this.model.append(new CYLAnimatedItemStackItem('added-item', $r('app.media.startIcon')));
          }
        })
        Button('Remove second').fontSize(12).accessibilityText('stack: Remove second').id('cyl-p5-stack-remove').onClick(() => {
          if (this.other !== undefined) {
            this.model.remove(this.other);
          }
        })
      }
      Row({ space: 12 }) {
        Text(this.first).fontSize(14).fontColor($r('app.color.cyl_label')).id('cyl-p5-stack-first')
        Text(this.second).fontSize(14).fontColor($r('app.color.cyl_label')).id('cyl-p5-stack-second')
      }
    }
  }
}

@Component
export struct ParityBatch5Content {
  @State progress: string = 'no player';
  @State playing: string = '?';
  @State plainProgress: string = 'no player';
  @State plainPlaying: string = '?';
  @State onceEnds: number = 0;
  @State log: string = '';
  /** [EN] The probe on screen, '' for none. [CN] 屏幕上的探测条目，'' 表示没有。 */
  @State shown: string = '';
  /** [EN] `cyl.animation.didStop` posts counted since the page appeared. [CN] 页面出现以来统计到的 `cyl.animation.didStop` 次数。 */
  @State stops: number = 0;
  private before: CYLAnimatedItemController = new CYLAnimatedItemController();
  private controller: CYLAnimatedItemController = new CYLAnimatedItemController();
  private player: CYLAnimatedItemPlayer | undefined = undefined;
  private plainController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private plainPlayer: CYLAnimatedItemPlayer | undefined = undefined;
  private onceController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private timer: number = -1;
  private stopObserver: number = 0;

  aboutToAppear(): void {
    CYLAnimatedItemEngines.register('Lottie');
    CYLAnimatedItemGIF.register();
    CYLAnimatedItemSVGA.register();
    // [EN] No key: `replaceUrl` shows the new page before the old one disappears, so a shared key would cancel the new page's observer. [CN] 不使用 key：`replaceUrl` 先显示新页面，旧页面随后才消失，共用 key 会取消新页面的观察者。
    this.stopObserver = LifecycleCenter.addCustomCallback<Object>('cyl.animation.didStop', () => {
      this.stops += 1;
    });
    this.timer = setInterval(() => this.poll(), 200);
  }

  aboutToDisappear(): void {
    clearInterval(this.timer);
    LifecycleCenter.cancelCallback({ identifier: this.stopObserver });
  }

  /** [EN] A new probe of `kind`; `before` gets its call before the item exists. [CN] 显示 `kind` 的新探测条目；`before` 在条目存在之前先收到调用。 */
  private show(kind: string): void {
    this.shown = '';
    setTimeout(() => {
      if (kind === 'before') {
        this.before = new CYLAnimatedItemController();
        this.before.showAnimationLastFrame();
      } else if (kind === 'beforestop') {
        this.before = new CYLAnimatedItemController();
        this.before.stopAnimation();
      }
      this.shown = kind;
    }, 100);
  }

  @Builder
  choose(kind: string) {
    Button(kind).fontSize(12).accessibilityText(`show ${kind}`).id(`cyl-p5-show-${kind}`).onClick(() => this.show(kind))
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
        Text('playback probes, one at a time').fontSize(13).fontColor($r('app.color.cyl_inset_caption')).margin({ top: 16, bottom: 8 })
        Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(6), cross: LengthMetrics.vp(6) } }) {
          this.choose('post')
          this.choose('host')
          this.choose('hostonce')
          this.choose('loop')
          this.choose('thrice')
          this.choose('earlystop')
          this.choose('earlylast')
          this.choose('before')
          this.choose('beforestop')
          this.choose('flag')
          this.choose('none')
          this.choose('own')
          this.choose('gif')
          this.choose('svga')
          this.choose('rest')
          this.choose('moved')
          this.choose('adopt')
          this.choose('stack')
          this.choose('engine')
        }
        .width('100%').padding({ left: 16, right: 16 })
        Row() {
          Text('didStop posts').fontSize(14).width(170).fontColor($r('app.color.cyl_label'))
          Text(`${this.stops}`).fontSize(14).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id('cyl-p5-didstop')
        }
        .width('100%').padding({ left: 16 }).margin({ top: 12 })
        if (this.shown === 'post') {
          CYLP5Probe({ kind: 'post' })
        } else if (this.shown === 'host') {
          CYLP5Probe({ kind: 'host', hostDriven: true, resting: 0.5 })
        } else if (this.shown === 'hostonce') {
          CYLP5Probe({ kind: 'hostonce', hostDriven: true, once: true })
        } else if (this.shown === 'loop') {
          CYLP5Probe({ kind: 'loop', once: true })
        } else if (this.shown === 'thrice') {
          CYLP5Probe({ kind: 'thrice', once: true, restartsInEnd: true, speed: 3 })
        } else if (this.shown === 'earlystop') {
          CYLP5Probe({ kind: 'earlystop', early: 'stop', resting: 0.5 })
        } else if (this.shown === 'earlylast') {
          CYLP5Probe({ kind: 'earlylast', early: 'last' })
        } else if (this.shown === 'before') {
          CYLP5Probe({ kind: 'before', controller: this.before })
        } else if (this.shown === 'beforestop') {
          CYLP5Probe({ kind: 'beforestop', controller: this.before })
        } else if (this.shown === 'flag') {
          CYLP5Probe({ kind: 'flag', flagOn: true })
        } else if (this.shown === 'own') {
          CYLP5Own()
        } else if (this.shown === 'gif') {
          CYLP5Probe({ kind: 'gif', url: 'gif/cyl_tab_sample_animated.gif', resting: 0.5 })
        } else if (this.shown === 'svga') {
          CYLP5Probe({ kind: 'svga', url: 'svga/tab_home.svga', resting: 0.5 })
        } else if (this.shown === 'rest') {
          CYLP5Probe({ kind: 'rest', unselected: true, resting: 0.5, movedResting: 0.8 })
        } else if (this.shown === 'moved') {
          CYLP5Probe({ kind: 'moved', resting: 0.5, movedResting: 0.2 })
        } else if (this.shown === 'adopt') {
          CYLP5Probe({ kind: 'adopt', hostDriven: true, resting: 0.5 })
        } else if (this.shown === 'stack') {
          CYLP5Stack()
        } else if (this.shown === 'engine') {
          CYLP5EngineStack()
        }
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
