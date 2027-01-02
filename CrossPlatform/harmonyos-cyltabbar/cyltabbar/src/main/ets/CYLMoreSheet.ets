import { accessibility } from '@kit.AccessibilityKit';
import { CYLBadge } from 'cyl-badge';
import { CYLLocalizedString } from './CYLLocalization';
import { cylMoreSheetIsDefault, cylMoreSheetMoveNative, cylMoreSheetMoveStep, cylMoreSheetRows, cylSheetRowState,
  CYLMoreSheetRow } from './CYLMoreSheetOrder';

/** [EN] One tab as the sheet shows it. [CN] 面板中的一个 Tab。 */
export class CYLMoreSheetTab {
  /** [EN] The tab's index in the app's order. [CN] Tab 在 App 顺序中的下标。 */
  index: number = -1;
  identifier: string = '';
  title: string = '';
  /** [EN] What the reader says when there is no title. [CN] 无标题时的朗读名称。 */
  spokenName: string = '';
  image?: ResourceStr | PixelMap;
  showsDot: boolean = false;
  badgeText: string = '';
  enabled: boolean = true;
  /** [EN] The tab's badge, watched while the sheet is open. [CN] Tab 的角标，面板打开期间监听。 */
  badge?: CYLBadge;
  /** [EN] Changes with the image shown. [CN] 随显示的图片变化。 */
  imageKey: string = '';
}

/** [EN] One row's place and the key it is drawn under. [CN] 一行及其绘制 key。 */
class CYLMoreSheetKeyedRow {
  kind: string = '';
  identifier: string = '';
  key: string = '';
}

/** [EN] Nothing to see: reports each change of a badge, which its owner does not redraw for. [CN] 不可见：上报角标的每次变化（其持有者不会因此重绘）。 */
@Component
struct CYLMoreSheetBadgeWatch {
  @ObjectLink @Watch('cylChanged') badge: CYLBadge;
  changed: () => void = () => {};

  cylChanged(): void {
    this.changed();
  }

  build() {
    Column().width(0).height(0).accessibilityLevel('no')
  }
}

/**
 * [EN] The content of the More sheet (docs/More-Sheet.md): the pinned rows, the movable rows with the divider after the last bar
 *      slot, or, without reordering, only the folded tabs. A long press drags a movable row. It never touches the bar: moves
 *      and the chosen row are reported.
 * [CN] 「更多」面板内容（docs/More-Sheet.md）：固定行、可移动行（分隔行位于最后一个 TabBar 槽位之后），不可重排时只列出被折叠的 Tab。
 *      长按可拖动可移动行。它不直接修改 TabBar：移动与选中行通过回调上报。
 */
@Component
export struct CYLMoreSheet {
  /** [EN] Every tab, in the app's order, as they are now. [CN] 当前的所有 Tab，按 App 顺序。 */
  tabsNow: () => CYLMoreSheetTab[] = () => [];
  /** [EN] Changes when a row would look different: the tabs are read again. [CN] 行外观变化时改变：重新读取 Tab。 */
  @Prop @Watch('cylReload') revision: string = '';
  @State private tabs: CYLMoreSheetTab[] = [];
  /** [EN] The identifiers in the order shown. [CN] 当前显示顺序的标识。 */
  @State order: string[] = [];
  /** [EN] The tabs under "More", by index: the plain list. [CN] 「更多」下的 Tab 下标：普通列表。 */
  folded: number[] = [];
  slots: number = 0;
  locked: number = 0;
  reorderable: boolean = false;
  /** [EN] The selected tab's index. [CN] 选中 Tab 的下标。 */
  @Prop selected: number = -1;
  @Prop dark: boolean = false;
  @Prop tint: ResourceColor = '';
  onOrder: (next: string[]) => void = () => {};
  onRestore: () => void = () => {};
  onChoose: (index: number, identifier: string) => void = () => {};
  // [EN] The screen reader's touch guide: move buttons then stand in for the drag. [CN] 屏幕朗读触摸引导：开启时用移动按钮代替拖动。
  @State private touchGuide: boolean = false;
  private touchGuideListener: (on: boolean) => void = (on: boolean): void => {
    this.touchGuide = on;
  };
  onDone: () => void = () => {};
  iconFilter: (color: string) => ColorFilter = () => new ColorFilter([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0]);

  cylReload(): void {
    this.tabs = this.tabsNow();
  }

  aboutToAppear(): void {
    this.cylReload();
    try {
      this.touchGuide = accessibility.isOpenTouchGuideSync();
      accessibility.on('touchGuideStateChange', this.touchGuideListener);
    } catch (e) {
      // [EN] No accessibility service: the drag only. [CN] 没有无障碍服务：仅拖动。
    }
  }

  aboutToDisappear(): void {
    try {
      accessibility.off('touchGuideStateChange', this.touchGuideListener);
    } catch (e) {
      // [EN] Not observed. [CN] 未监听。
    }
  }

  /** [EN] One place earlier (-1) or later (1) in the order. [CN] 在顺序中前移（-1）或后移（1）一位。 */
  private step(identifier: string, delta: number): void {
    const next = cylMoreSheetMoveStep(this.order, this.order.indexOf(identifier), delta, this.locked);
    if (next !== null) {
      this.order = next;
      this.onOrder(next);
    }
  }

  private tab(identifier: string): CYLMoreSheetTab | undefined {
    return this.tabs.find((tab: CYLMoreSheetTab) => tab.identifier === identifier);
  }

  private appOrder(): string[] {
    return this.tabs.map((tab: CYLMoreSheetTab) => tab.identifier);
  }

  private rowKey(identifier: string): string {
    const tab = this.tab(identifier);
    return tab === undefined ? identifier : `${identifier} ${cylSheetRowState(tab.title, tab.spokenName, tab.imageKey, tab.showsDot,
      tab.badgeText, tab.enabled)}`;
  }

  private keyed(rows: CYLMoreSheetRow[]): CYLMoreSheetKeyedRow[] {
    return rows.map((row: CYLMoreSheetRow): CYLMoreSheetKeyedRow => {
      return { kind: row.kind, identifier: row.identifier, key: row.kind === 'split' ? 'split' : this.rowKey(row.identifier) };
    });
  }

  private rows(): CYLMoreSheetRow[] {
    return cylMoreSheetRows(this.order, this.slots, this.locked);
  }

  private pinned(): CYLMoreSheetRow[] {
    return this.rows().filter((row: CYLMoreSheetRow) => row.kind === 'locked');
  }

  /** [EN] The rows under the pinned ones; their places plus the pinned count are `rows()` places. [CN] 固定行之下的行。 */
  private movable(): CYLMoreSheetRow[] {
    return this.rows().filter((row: CYLMoreSheetRow) => row.kind !== 'locked');
  }

  private move(from: number, to: number): void {
    const pinned = this.pinned().length;
    const next = cylMoreSheetMoveNative(this.order, from + pinned, to + pinned, this.slots, this.locked);
    if (next !== null) {
      this.order = next;
      this.onOrder(next);
    } else {
      // [EN] A refused move (the divider): the list is drawn from the unchanged order again. [CN] 被拒绝的移动：按原顺序重绘列表。
      this.order = this.order.slice();
    }
  }

  private textColor(): string {
    return this.dark ? '#FFFFFF' : '#000000';
  }

  private secondaryColor(): string {
    return this.dark ? '#A9A9AA' : '#616161';
  }

  private label(tab: CYLMoreSheetTab, pinned: boolean): string {
    let label = tab.title.length > 0 ? tab.title : tab.spokenName;
    if (tab.badgeText.length > 0) {
      label = CYLLocalizedString('%@, %@', label, tab.badgeText);
    }
    if (pinned) {
      label = CYLLocalizedString('%@, %@', label, CYLLocalizedString('已固定'));
    }
    if (this.selected === tab.index) {
      label = CYLLocalizedString('%@, %@', label, CYLLocalizedString('选中'));
    }
    return tab.enabled ? label : CYLLocalizedString('%@, %@', label, CYLLocalizedString('Dimmed'));
  }

  @Builder
  cylRow(tab: CYLMoreSheetTab, pinned: boolean) {
    Row({ space: 12 }) {
      Image(tab.image ?? '')
        .width(24)
        .height(24)
        .objectFit(ImageFit.Contain)
        .fillColor(this.secondaryColor())
        .colorFilter(this.iconFilter(this.secondaryColor()))
        .accessibilityLevel('no')
      Text(tab.title)
        .fontSize('17fp')
        .fontColor(this.textColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      if (this.selected === tab.index) {
        SymbolGlyph($r('sys.symbol.checkmark')).fontSize(17).fontColor([this.textColor()])
      }
      if (tab.showsDot) {
        Circle({ width: 9.6, height: 9.6 }).fill(this.tint)
      }
      if (pinned) {
        SymbolGlyph($r('sys.symbol.lock_fill')).fontSize(14).fontColor([this.secondaryColor()])
        Text(CYLLocalizedString('已固定')).fontSize('13fp').fontColor(this.secondaryColor())
      } else if (this.reorderable) {
        // [EN] A drawn grip: a long press on the row drags it. [CN] 绘制的手柄：长按该行拖动。
        SymbolGlyph($r('sys.symbol.line_3_horizontal')).fontSize(20).fontColor([this.secondaryColor()])
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 52 })
    .padding({ left: 16, right: 16 })
    .opacity(tab.enabled ? 1 : 0.4)
    .onClick(() => {
      if (tab.enabled) {
        this.onChoose(tab.index, tab.identifier);
      }
    })
    .accessibilityGroup(true)
    .accessibilityText(this.label(tab, pinned))
    .id(`cyl.moreSheet.row.${tab.identifier}`)
  }

  /** [EN] A movable row; while the touch guide is on, with the move buttons it can use. [CN] 可移动行；触摸引导开启时带可用的移动按钮。 */
  @Builder
  cylMovableRow(identifier: string) {
    Row() {
      Column() {
        this.cylRow(this.tab(identifier) ?? new CYLMoreSheetTab(), false)
      }
      .layoutWeight(1)
      if (this.touchGuide && cylMoreSheetMoveStep(this.order, this.order.indexOf(identifier), -1, this.locked) !== null) {
        Button(CYLLocalizedString('Move up'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .fontColor($r('sys.color.font_emphasize'))
          .onClick(() => this.step(identifier, -1))
          .id(`cyl.moreSheet.up.${identifier}`)
      }
      if (this.touchGuide && cylMoreSheetMoveStep(this.order, this.order.indexOf(identifier), 1, this.locked) !== null) {
        Button(CYLLocalizedString('Move down'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .fontColor($r('sys.color.font_emphasize'))
          .onClick(() => this.step(identifier, 1))
          .id(`cyl.moreSheet.down.${identifier}`)
      }
    }
    .width('100%')
  }

  build() {
    Column() {
      // [EN] The restore item is there only while the order differs from the app's own. [CN] 仅当顺序与 App 顺序不同时显示还原按钮。
      // [EN] Three columns, so that at large text the restore item and the title wrap and never cover each other.
      // [CN] 三列布局：大字号时还原按钮与标题换行，互不遮挡。
      Row({ space: 8 }) {
        Column() {
          if (this.reorderable && !cylMoreSheetIsDefault(this.order, this.appOrder())) {
            Button(CYLLocalizedString('还原顺序'), { buttonStyle: ButtonStyleMode.TEXTUAL })
              .fontColor($r('sys.color.font_emphasize'))
              .labelStyle({ maxLines: 2 })
              .height('auto')
              .constraintSize({ minHeight: 40 })
              .onClick(() => {
                this.order = this.appOrder();
                this.onRestore();
              })
              .id('cyl.moreSheet.restore')
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(CYLLocalizedString('更多'))
          .fontSize('18fp')
          .fontWeight(FontWeight.Medium)
          .fontColor(this.textColor())

        Column() {
          Button($r('sys.string.general_confirm'), { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontColor($r('sys.color.font_emphasize'))
            .defaultFocus(true)
            .onClick(() => this.onDone())
            .id('cyl.moreSheet.done')
        }
        .alignItems(HorizontalAlign.End)
        .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 8, right: 8, bottom: 8 })

      if (this.reorderable) {
        Text(CYLLocalizedString('拖动手柄调整顺序，线以上的行占用标签栏的位置。'))
          .fontSize('13fp')
          .fontColor(this.secondaryColor())
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 8 })
      }

      ForEach(this.tabs.filter((tab: CYLMoreSheetTab) => tab.badge !== undefined), (tab: CYLMoreSheetTab) => {
        CYLMoreSheetBadgeWatch({ badge: tab.badge!, changed: () => this.cylReload() })
      }, (tab: CYLMoreSheetTab) => `${tab.index} ${this.revision}`)

      List() {
        if (this.reorderable) {
          ForEach(this.keyed(this.pinned()), (row: CYLMoreSheetKeyedRow) => {
            ListItem() {
              this.cylRow(this.tab(row.identifier) ?? new CYLMoreSheetTab(), true)
            }
          }, (row: CYLMoreSheetKeyedRow) => `pinned-${row.key}`)
          ForEach(this.keyed(this.movable()), (row: CYLMoreSheetKeyedRow) => {
            ListItem() {
              if (row.kind === 'split') {
                Text(CYLLocalizedString('未显示在标签栏'))
                  .fontSize('13fp')
                  .fontColor(this.secondaryColor())
                  .width('100%')
                  .padding({ left: 16, right: 16, top: 6, bottom: 6 })
                  // [EN] The divider is a band with its text. [CN] 分隔行是带文字的色带。
                  .backgroundColor('rgba(120,120,128,0.16)')
              } else {
                this.cylMovableRow(row.identifier)
              }
            }
          }, (row: CYLMoreSheetKeyedRow) => row.kind === 'split' ? 'split' : `row-${row.key}`)
            .onMove((from: number, to: number) => this.move(from, to))
        } else {
          ForEach(this.tabs.filter((tab: CYLMoreSheetTab) => this.folded.indexOf(tab.index) >= 0), (tab: CYLMoreSheetTab) => {
            ListItem() {
              this.cylRow(tab, false)
            }
          }, (tab: CYLMoreSheetTab) => `plain-${tab.index} ${cylSheetRowState(tab.title, tab.spokenName, tab.imageKey,
            tab.showsDot, tab.badgeText, tab.enabled)}`)
        }
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({ top: 8 })
    .id('cyl.moreSheet')
  }
}
