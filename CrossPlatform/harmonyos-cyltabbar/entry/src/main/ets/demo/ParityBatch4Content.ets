import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { CYLAnimatedItemStyle, CYLAnimatedItemView } from 'cyl-animated-item';
import { cylP3TextRect } from './ParityBatch3Content';

/** [EN] What one item reported. [CN] 一个条目上报的内容。 */
class CYLP4Counts {
  asked: number = 0;
  starts: number = 0;
  moves: number = 0;
  ends: number = 0;
  endsWithCancel: number = 0;
  touches: number = 0;
  lastCancelled: string = 'none';
  lastDx: number = 0;
  lastDy: number = 0;

  text(): string {
    return `asked ${this.asked}, starts ${this.starts}, moves ${this.moves}, ends ${this.ends}, endsWithCancel ${this.endsWithCancel}, touches ${this.touches}, cancelled ${this.lastCancelled}, lastDx ${Math.round(this.lastDx)}, lastDy ${Math.round(this.lastDy)}`;
  }
}

/**
 * [EN] HarmonyOS parity batch 4: the drag veto `shouldBeginDrag` and the end with a cancel flag `onItemDragEndWithCancel` of
 *      `CYLAnimatedItemView`. Four draggable items: no veto (the drag begins), a veto answering true, a veto answering false (the drag is
 *      stopped), a veto that throws (stopped too); a fifth item has `dragMovesView` true and `isDragEnabled` false and counts the touch-down events that reach it (`touches`). Each item's label (ids `cyl-p4-<name>`) counts how often the veto was asked and the
 *      start / move / end callbacks ran, and the cancel flag of the last end. Shown by pages/ParityBatch4 (`cylScreen parity-batch-4`) and by the ohosTest fixture page;
 *      `ParityBatch4.test` (ohosTest) drags each item with the UI driver. A drag cancelled by the system is not driven:
 *      no case presses HOME or another system key during a drag; `midoff` below ends with `cancelled` true.
 *      The labels with the ids `cyl-p4-<name>` carry machine-readable English text on purpose (the ohosTest parses it). They are not marked `accessibilityLevel('no')`: on the emulator the UI driver reads a label marked that way as empty text.
 *      Below them: an item with a tap, a long press, an accessory tap and a drag (`gestures`), a 3 s countdown button (`count`), an item whose
 *      `isDragEnabled` turns false at the 5th move (`midoff`) and two whose `dragMovesView` turns true (`switchon`) or false (`switchoff`) at the
 *      5th move; midoff is switched back when the finger lifts, the other two at the next touch-down. Their titles are localized.
 * [CN] 鸿蒙对等批次 4：`CYLAnimatedItemView` 的拖动否决 `shouldBeginDrag` 与带取消标志的结束 `onItemDragEndWithCancel`。四个可拖动条目：
 *      无否决（拖动开始）、否决返回 true、否决返回 false（拖动被阻止）、否决抛出异常（同样被阻止）；第五个条目的 `dragMovesView` 为 true、`isDragEnabled` 为 false，并统计到达它的按下事件（`touches`）。每个条目的标签（id `cyl-p4-<名称>`）统计否决被询问
 *      的次数、开始 / 移动 / 结束回调的次数，以及最后一次结束的取消标志。由 pages/ParityBatch4（`cylScreen parity-batch-4`）与 ohosTest 的夹具页面显示；ohosTest 的 `ParityBatch4.test` 用 UI 驱动
 *      拖动每个条目。由系统取消的拖动未驱动：没有任何用例在拖动期间按 HOME 或其他系统按键；下面的 `midoff` 以 `cancelled` 为 true 结束。
 *      id 为 `cyl-p4-<名称>` 的标签有意携带可由机器解析的英文文字（ohosTest 会解析它）。它们没有标记 `accessibilityLevel('no')`：在模拟器上，UI 驱动把这样标记的标签读成空文字。
 *      其下还有：带点击、长按、附件点击与拖动的条目（`gestures`），3 秒倒计时按钮（`count`），第 5 次移动时 `isDragEnabled` 变为 false 的条目
 *      （`midoff`），以及第 5 次移动时 `dragMovesView` 变为 true（`switchon`）或 false（`switchoff`）的两个条目；midoff 在手指抬起时恢复原值，另外两个在下一次按下时恢复。它们的标题已本地化。
 */
@Component
export struct ParityBatch4Content {
  @State unsetText: string = '';
  @State allowText: string = '';
  @State denyText: string = '';
  @State throwText: string = '';
  @State nodragText: string = '';
  @State gesturesText: string = '';
  @State countText: string = '';
  @State midoffText: string = '';
  @State switchonText: string = '';
  @State switchoffText: string = '';
  @State midoffEnabled: boolean = true;
  @State switchonMoves: boolean = false;
  @State switchoffMoves: boolean = true;
  private unset: CYLP4Counts = new CYLP4Counts();
  private allow: CYLP4Counts = new CYLP4Counts();
  private deny: CYLP4Counts = new CYLP4Counts();
  private thrower: CYLP4Counts = new CYLP4Counts();
  private nodrag: CYLP4Counts = new CYLP4Counts();
  private gestures: CYLP4Counts = new CYLP4Counts();
  private midoff: CYLP4Counts = new CYLP4Counts();
  private switchon: CYLP4Counts = new CYLP4Counts();
  private switchoff: CYLP4Counts = new CYLP4Counts();
  private unsetTaps: number = 0;
  private taps: number = 0;
  private longs: number = 0;
  private accessoryTaps: number = 0;
  private countdownStarts: number = 0;
  private countdownTicks: number = 0;
  private countdownFinishes: number = 0;
  // [EN] The title's left edge (px): at the touch-down, and its shift since then (largest, at the last move or up, 700 ms after the end). [CN] 标题左边缘（px）：按下时的位置，以及此后的偏移（最大值、最后一次移动或抬起时、结束 700 ms 后）。
  private nodragBase: number = 0;
  private nodragShift: number = 0;
  private dragBase: number = 0;
  private dragShift: number = 0;
  private dragMaxShift: number = 0;
  private dragShiftAfter: number = 0;
  private dragMoves: number = 0;
  private afterTimer: number = -1;

  aboutToAppear(): void {
    this.refresh();
  }

  private refresh(): void {
    this.unsetText = `${this.unset.text()}, taps ${this.unsetTaps}`;
    this.allowText = this.allow.text();
    this.denyText = this.deny.text();
    this.throwText = this.thrower.text();
    this.nodragText = `${this.nodrag.text()}, maxShift ${Math.round(this.nodragShift)}`;
    this.gesturesText = `${this.gestures.text()}, taps ${this.taps}, longs ${this.longs}, accessory ${this.accessoryTaps}`;
    this.countText = `cdStarts ${this.countdownStarts}, cdTicks ${this.countdownTicks}, cdFinishes ${this.countdownFinishes}`;
    this.midoffText = `${this.midoff.text()}, ${this.shiftText()}`;
    this.switchonText = `${this.switchon.text()}, ${this.shiftText()}`;
    this.switchoffText = `${this.switchoff.text()}, ${this.shiftText()}`;
  }

  private shiftText(): string {
    return `shift ${Math.round(this.dragShift)}, maxShift ${Math.round(this.dragMaxShift)}, after ${Math.round(this.dragShiftAfter)}`;
  }

  aboutToDisappear(): void {
    clearTimeout(this.afterTimer);
  }

  /**
   * [EN] The left edge (px) of the title `content` in the component tree, which includes the item's translate; NaN when the title is
   *      not in the tree, so a failed lookup shows as NaN in a label and fails the case instead of reading as "did not move".
   * [CN] 组件树中标题 `content` 的左边缘（px），包含条目的位移；标题不在树中时为 NaN，查找失败在标签中显示为 NaN 并使用例失败，而不会被当作“没有移动”。
   */
  private titleLeft(content: string): number {
    const title = cylP3TextRect(JSON.parse(this.getUIContext().getFilteredInspectorTree(['content'])) as Object, content);
    return title === undefined ? Number.NaN : title.left;
  }

  /** [EN] Samples the title of a drag item at every touch event: the touch-down is its base. [CN] 在每个触摸事件上采样拖动条目的标题：按下时的位置为基准。 */
  private sampleTitle(event: TouchEvent, content: string): void {
    if (event.type === TouchType.Down) {
      clearTimeout(this.afterTimer);
      this.dragBase = this.titleLeft(content);
      this.dragShift = 0;
      this.dragMaxShift = 0;
      this.dragShiftAfter = 0;
      this.dragMoves = 0;
    } else {
      this.dragShift = this.titleLeft(content) - this.dragBase;
      this.dragMaxShift = Math.max(this.dragMaxShift, this.dragShift);
    }
    this.refresh();
  }

  private readAfterEnd(content: string): void {
    this.afterTimer = setTimeout(() => {
      this.dragShiftAfter = this.titleLeft(content) - this.dragBase;
      this.refresh();
    }, 700);
  }

  /** [EN] Wires the callbacks of one item to its counters. [CN] 把一个条目的回调接到其计数。 */
  private onStart(counts: CYLP4Counts): void {
    counts.starts += 1;
    this.refresh();
  }

  private onMove(counts: CYLP4Counts): void {
    counts.moves += 1;
    this.refresh();
  }

  private onEnd(counts: CYLP4Counts): void {
    counts.ends += 1;
    this.refresh();
  }

  private onEndWithCancel(counts: CYLP4Counts, dx: number, dy: number, cancelled: boolean): void {
    counts.endsWithCancel += 1;
    counts.lastDx = dx;
    counts.lastDy = dy;
    counts.lastCancelled = `${cancelled}`;
    this.refresh();
  }

  @Builder
  caption(text: string) {
    Text(text).fontSize(13).fontColor($r('app.color.cyl_inset_caption')).margin({ top: 16, bottom: 4 })
  }

  build() {
    Scroll() {
      Column() {
        this.caption(CYLLocalizedString('no shouldBeginDrag: the drag begins'))
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('Drag: no veto'), sizesToContent: true, isDragEnabled: true,
          onItemTap: () => {
            this.unsetTaps += 1;
            this.refresh();
          },
          onItemDragStart: () => this.onStart(this.unset),
          onItemDragMove: () => this.onMove(this.unset),
          onItemDragEnd: () => this.onEnd(this.unset),
          onItemDragEndWithCancel: (dx: number, dy: number, cancelled: boolean) => this.onEndWithCancel(this.unset, dx, dy, cancelled),
        }).id('cyl-p4-unset-item').margin({ left: 16 })
        Row() {
          Text(this.unsetText).fontSize(12).fontColor($r('app.color.cyl_label')).id('cyl-p4-unset')
        }
        .padding({ left: 16 })
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('Drag: no veto')}: ${this.unsetText}`)

        this.caption(CYLLocalizedString('shouldBeginDrag returns true: the drag begins'))
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('Drag: shouldBeginDrag true'), sizesToContent: true, isDragEnabled: true,
          shouldBeginDrag: () => {
            this.allow.asked += 1;
            this.refresh();
            return true;
          },
          onItemDragStart: () => this.onStart(this.allow),
          onItemDragMove: () => this.onMove(this.allow),
          onItemDragEnd: () => this.onEnd(this.allow),
          onItemDragEndWithCancel: (dx: number, dy: number, cancelled: boolean) => this.onEndWithCancel(this.allow, dx, dy, cancelled),
        }).id('cyl-p4-allow-item').margin({ left: 16 })
        Row() {
          Text(this.allowText).fontSize(12).fontColor($r('app.color.cyl_label')).id('cyl-p4-allow')
        }
        .padding({ left: 16 })
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('Drag: shouldBeginDrag true')}: ${this.allowText}`)

        this.caption(CYLLocalizedString('shouldBeginDrag returns false: the drag is stopped'))
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('Drag: shouldBeginDrag false'), sizesToContent: true, isDragEnabled: true,
          shouldBeginDrag: () => {
            this.deny.asked += 1;
            this.refresh();
            return false;
          },
          onItemDragStart: () => this.onStart(this.deny),
          onItemDragMove: () => this.onMove(this.deny),
          onItemDragEnd: () => this.onEnd(this.deny),
          onItemDragEndWithCancel: (dx: number, dy: number, cancelled: boolean) => this.onEndWithCancel(this.deny, dx, dy, cancelled),
        }).id('cyl-p4-deny-item').margin({ left: 16 })
        Row() {
          Text(this.denyText).fontSize(12).fontColor($r('app.color.cyl_label')).id('cyl-p4-deny')
        }
        .padding({ left: 16 })
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('Drag: shouldBeginDrag false')}: ${this.denyText}`)

        this.caption(CYLLocalizedString('shouldBeginDrag throws: the drag is stopped'))
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('Drag: shouldBeginDrag throws'), sizesToContent: true, isDragEnabled: true,
          shouldBeginDrag: () => {
            this.thrower.asked += 1;
            this.refresh();
            throw new Error('veto failed');
          },
          onItemDragStart: () => this.onStart(this.thrower),
          onItemDragMove: () => this.onMove(this.thrower),
          onItemDragEnd: () => this.onEnd(this.thrower),
          onItemDragEndWithCancel: (dx: number, dy: number, cancelled: boolean) => this.onEndWithCancel(this.thrower, dx, dy, cancelled),
        }).id('cyl-p4-throw-item').margin({ left: 16 })
        Row() {
          Text(this.throwText).fontSize(12).fontColor($r('app.color.cyl_label')).id('cyl-p4-throw')
        }
        .padding({ left: 16 })
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('Drag: shouldBeginDrag throws')}: ${this.throwText}`)

        this.caption(CYLLocalizedString('dragMovesView true without isDragEnabled: no drag begins'))
        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('Drag: not enabled'), sizesToContent: true, isDragEnabled: false, dragMovesView: true,
          // [EN] To see by hand whether the pressed color stays while the page scrolls. [CN] 用于手工查看页面滚动时按下颜色是否保留。
          itemHighlightedBackgroundColor: '#66FF9500',
          onItemDragStart: () => this.onStart(this.nodrag),
          onItemDragMove: () => this.onMove(this.nodrag),
          onItemDragEnd: () => this.onEnd(this.nodrag),
          onItemDragEndWithCancel: (dx: number, dy: number, cancelled: boolean) => this.onEndWithCancel(this.nodrag, dx, dy, cancelled),
        }).id('cyl-p4-nodrag-item').margin({ left: 16 })
          // [EN] Counts the touch-down events that reach this item (`touches` in its label), so a test can tell a swipe that reached the item from one that did not. [CN] 统计到达该条目的按下事件（标签中的 `touches`），测试据此区分到达条目的滑动与没有到达的滑动。
          // [EN] It also records the largest shift of the title during the swipe, from the component tree (the item's bounds leave out its translate). [CN] 同时从组件树记录滑动期间标题的最大偏移（条目的边界不包含其位移）。
          .onTouch((event: TouchEvent) => {
            const left = this.titleLeft(CYLLocalizedString('Drag: not enabled'));
            if (event.type === TouchType.Down) {
              this.nodrag.touches += 1;
              this.nodragBase = left;
              this.nodragShift = 0;
            } else {
              this.nodragShift = Math.max(this.nodragShift, Math.abs(left - this.nodragBase));
            }
            this.refresh();
          })
        Row() {
          Text(this.nodragText).fontSize(12).fontColor($r('app.color.cyl_label')).id('cyl-p4-nodrag')
        }
        .padding({ left: 16 })
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('Drag: not enabled')}: ${this.nodragText}`)

        CYLAnimatedItemView({
          itemId: 'cyl-p4-gestures-item', itemTitle: CYLLocalizedString('P4 Gestures'), sizesToContent: true, isDragEnabled: true, accessoryText: 'X',
          // [EN] A pressed colour, so a picture shows that the look ends when the long press is reported. [CN] 按下颜色，使画面能显示长按上报时按下外观结束。
          itemHighlightedBackgroundColor: '#66FF9500',
          shouldBeginDrag: () => {
            this.gestures.asked += 1;
            this.refresh();
            return true;
          },
          onItemTap: () => {
            this.taps += 1;
            this.refresh();
          },
          onItemLongPress: () => {
            this.longs += 1;
            this.refresh();
          },
          onAccessoryTap: () => {
            this.accessoryTaps += 1;
            this.refresh();
          },
          onItemDragStart: () => this.onStart(this.gestures),
        }).margin({ left: 16, top: 16 })
        Text(this.gesturesText).fontSize(12).fontColor($r('app.color.cyl_label')).padding({ left: 16 }).id('cyl-p4-gestures')

        CYLAnimatedItemView({
          itemId: 'cyl-p4-count-item', itemStyle: CYLAnimatedItemStyle.Countdown, sizesToContent: true,
          countdownDuration: 3, startsCountdownOnTap: true,
          onCountdownStart: () => {
            this.countdownStarts += 1;
            this.refresh();
          },
          onCountdownTick: () => {
            this.countdownTicks += 1;
            this.refresh();
          },
          onCountdownFinish: () => {
            this.countdownFinishes += 1;
            this.refresh();
          },
        }).margin({ left: 16, top: 16 })
        Text(this.countText).fontSize(12).fontColor($r('app.color.cyl_label')).padding({ left: 16 }).id('cyl-p4-count')

        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('P4 Midoff'), sizesToContent: true, isDragEnabled: this.midoffEnabled, dragMovesView: true,
          onItemDragStart: () => this.onStart(this.midoff),
          onItemDragMove: () => {
            this.onMove(this.midoff);
            this.dragMoves += 1;
            if (this.dragMoves === 5) {
              this.midoffEnabled = false;
            }
          },
          onItemDragEnd: () => this.onEnd(this.midoff),
          onItemDragEndWithCancel: (dx: number, dy: number, cancelled: boolean) => this.onEndWithCancel(this.midoff, dx, dy, cancelled),
        }).id('cyl-p4-midoff-item').margin({ left: 16, top: 16 })
          .onTouch((event: TouchEvent) => {
            this.sampleTitle(event, CYLLocalizedString('P4 Midoff'));
            // [EN] Back on after the touch, so the next touch-down finds the pan enabled. [CN] 触摸结束后恢复启用，下一次按下时拖动已可用。
            if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
              this.midoffEnabled = true;
            }
          })
        Text(this.midoffText).fontSize(12).fontColor($r('app.color.cyl_label')).padding({ left: 16 }).id('cyl-p4-midoff')

        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('P4 SwitchOn'), sizesToContent: true, isDragEnabled: true, dragMovesView: this.switchonMoves,
          onItemDragStart: () => this.onStart(this.switchon),
          onItemDragMove: (dx: number, dy: number) => {
            this.onMove(this.switchon);
            this.switchon.lastDx = dx;
            this.dragMoves += 1;
            if (this.dragMoves === 5) {
              this.switchonMoves = true;
            }
            this.refresh();
          },
          onItemDragEnd: () => this.onEnd(this.switchon),
        }).id('cyl-p4-switchon-item').margin({ left: 16, top: 16 })
          .onTouch((event: TouchEvent) => {
            if (event.type === TouchType.Down) {
              this.switchonMoves = false;
            }
            // [EN] The last move, not the touch-up, after which the item springs back. [CN] 取最后一次移动，而不是抬起（之后条目回弹）。
            if (event.type === TouchType.Down || event.type === TouchType.Move) {
              this.sampleTitle(event, CYLLocalizedString('P4 SwitchOn'));
            }
          })
        Text(this.switchonText).fontSize(12).fontColor($r('app.color.cyl_label')).padding({ left: 16 }).id('cyl-p4-switchon')

        CYLAnimatedItemView({
          itemTitle: CYLLocalizedString('P4 SwitchOff'), sizesToContent: true, isDragEnabled: true, dragMovesView: this.switchoffMoves,
          onItemDragStart: () => this.onStart(this.switchoff),
          onItemDragMove: () => {
            this.onMove(this.switchoff);
            this.dragMoves += 1;
            if (this.dragMoves === 5) {
              this.switchoffMoves = false;
            }
          },
          onItemDragEnd: () => {
            this.onEnd(this.switchoff);
            this.readAfterEnd(CYLLocalizedString('P4 SwitchOff'));
          },
        }).id('cyl-p4-switchoff-item').margin({ left: 16, top: 16 })
          .onTouch((event: TouchEvent) => {
            if (event.type === TouchType.Down) {
              this.switchoffMoves = true;
            }
            this.sampleTitle(event, CYLLocalizedString('P4 SwitchOff'));
          })
        Text(this.switchoffText).fontSize(12).fontColor($r('app.color.cyl_label')).padding({ left: 16 }).id('cyl-p4-switchoff')

        // [EN] Makes the page longer than the screen, so the parent Scroll can scroll: `ParityBatch4.test` swipes up on items and reads whether it did. [CN] 让页面比屏幕长，使父 Scroll 可以滚动：`ParityBatch4.test` 在条目上向上滑动并读取页面是否滚动。
        Row().width(1).height(1400).accessibilityLevel('no')
      }
      .width('100%')
      .padding({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.cyl_grouped_background'))
  }
}
