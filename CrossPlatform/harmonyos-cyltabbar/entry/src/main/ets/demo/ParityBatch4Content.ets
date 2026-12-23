import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { CYLAnimatedItemView } from 'cyl-animated-item';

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
 *      `ParityBatch4.test` (ohosTest) drags each item with the UI driver. The `cancelled` true path (a system-cancelled drag) is not driven:
 *      no case presses HOME or another system key during a drag.
 *      The labels with the ids `cyl-p4-<name>` carry machine-readable English text on purpose (the ohosTest parses it). They are not marked `accessibilityLevel('no')`: on the emulator the UI driver reads a label marked that way as empty text.
 * [CN] 鸿蒙对等批次 4：`CYLAnimatedItemView` 的拖动否决 `shouldBeginDrag` 与带取消标志的结束 `onItemDragEndWithCancel`。四个可拖动条目：
 *      无否决（拖动开始）、否决返回 true、否决返回 false（拖动被阻止）、否决抛出异常（同样被阻止）；第五个条目的 `dragMovesView` 为 true、`isDragEnabled` 为 false，并统计到达它的按下事件（`touches`）。每个条目的标签（id `cyl-p4-<名称>`）统计否决被询问
 *      的次数、开始 / 移动 / 结束回调的次数，以及最后一次结束的取消标志。由 pages/ParityBatch4（`cylScreen parity-batch-4`）与 ohosTest 的夹具页面显示；ohosTest 的 `ParityBatch4.test` 用 UI 驱动
 *      拖动每个条目。`cancelled` 为 true 的路径（系统取消的拖动）未驱动：没有任何用例在拖动期间按 HOME 或其他系统按键。
 *      id 为 `cyl-p4-<名称>` 的标签有意携带可由机器解析的英文文字（ohosTest 会解析它）。它们没有标记 `accessibilityLevel('no')`：在模拟器上，UI 驱动把这样标记的标签读成空文字。
 */
@Component
export struct ParityBatch4Content {
  @State unsetText: string = '';
  @State allowText: string = '';
  @State denyText: string = '';
  @State throwText: string = '';
  @State nodragText: string = '';
  private unset: CYLP4Counts = new CYLP4Counts();
  private allow: CYLP4Counts = new CYLP4Counts();
  private deny: CYLP4Counts = new CYLP4Counts();
  private thrower: CYLP4Counts = new CYLP4Counts();
  private nodrag: CYLP4Counts = new CYLP4Counts();

  aboutToAppear(): void {
    this.refresh();
  }

  private refresh(): void {
    this.unsetText = this.unset.text();
    this.allowText = this.allow.text();
    this.denyText = this.deny.text();
    this.throwText = this.thrower.text();
    this.nodragText = this.nodrag.text();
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
          onItemDragStart: () => this.onStart(this.nodrag),
          onItemDragMove: () => this.onMove(this.nodrag),
          onItemDragEnd: () => this.onEnd(this.nodrag),
          onItemDragEndWithCancel: (dx: number, dy: number, cancelled: boolean) => this.onEndWithCancel(this.nodrag, dx, dy, cancelled),
        }).id('cyl-p4-nodrag-item').margin({ left: 16 })
          // [EN] Counts the touch-down events that reach this item (`touches` in its label), so a test can tell a swipe that reached the item from one that did not. [CN] 统计到达该条目的按下事件（标签中的 `touches`），测试据此区分到达条目的滑动与没有到达的滑动。
          .onTouch((event: TouchEvent) => {
            if (event.type === TouchType.Down) {
              this.nodrag.touches += 1;
              this.refresh();
            }
          })
        Row() {
          Text(this.nodragText).fontSize(12).fontColor($r('app.color.cyl_label')).id('cyl-p4-nodrag')
        }
        .padding({ left: 16 })
        .accessibilityGroup(true)
        .accessibilityText(`${CYLLocalizedString('Drag: not enabled')}: ${this.nodragText}`)

        // [EN] Makes the page longer than the screen, so the parent Scroll can scroll. It supports a manual check (does a vetoed vertical drag still scroll the page?) that no test covers. [CN] 让页面比屏幕长，使父 Scroll 可以滚动。它用于手动检查（被否决的纵向拖动是否仍能滚动页面？），没有任何测试覆盖这一点。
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
