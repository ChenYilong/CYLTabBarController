import { common } from '@kit.AbilityKit';
import { accessibility } from '@kit.AccessibilityKit';
import { KeyCode } from '@kit.InputKit';
import { CYLLocalizedString } from './CYLLocalization';
import { CYL_CARD_PADDING, CYLCardFrame, CYLCardRect, cylVeilRects } from './CYLTabCard';
import { CYLTabCardItem, CYLTabCardItemKind } from './CYLTabCardItem';

/**
 * [EN] An open card: where it goes and its rows. `currentRow` is the check-marked row ("More" only, -1 none).
 * [CN] 一张打开的卡片：位置与各行。`currentRow` 为带勾选的行（仅「更多」，-1 表示无）。
 */
export class CYLTabCardSession {
  items: CYLTabCardItem[] = [];
  frame: CYLCardFrame = { x: 0, y: 0, width: 0, height: 0, radius: 0, scrolls: false, fromRight: false };
  rowHeight: number = 0;
  currentRow: number = -1;
  onMore: boolean = false;
  /** [EN] What the reader says for a row without a title. [CN] 无标题行的朗读名称。 */
  names: string[] = [];
  /** [EN] cylBarShift and the bar's state when the card opened: the veil's hole follows the bar by them. [CN] 卡片打开时的 cylBarShift 与 TabBar 状态：蒙层挖空按它们跟随 TabBar。 */
  shift: number = 0;
  minimized: boolean = false;
  rowY: number = 0;
}

/**
 * [EN] The veil and the card of docs/Tab-Card.md, over its whole layer; every tap outside the card asks to close it, and so
 *      does Escape. The session's places are in window vp.
 * [CN] docs/Tab-Card.md 的蒙层与卡片，覆盖整个图层；点击卡片外部任意处或按 Escape 请求关闭。会话中的位置均为窗口 vp。
 */
@Component
export struct CYLTabCardView {
  /** [EN] Fixed while the card is up (not copied: an image may be a PixelMap). [CN] 卡片显示期间不变（不复制：图片可能是 PixelMap）。 */
  session: CYLTabCardSession = new CYLTabCardSession();
  /** [EN] What the veil leaves clear, in window vp; it follows the bar. [CN] 蒙层挖空的区域（窗口 vp），随 TabBar 变化。 */
  @Prop holes: CYLCardRect[] = [];
  @Prop dark: boolean = false;
  /** [EN] The app's tint: the unread dot. [CN] App 主题色：未读红点。 */
  @Prop tint: ResourceColor = '';
  /** [EN] The card is fading out: it still takes every touch. [CN] 卡片正在淡出：仍接收所有触摸。 */
  @Prop @Watch('cylOnClosing') closing: boolean = false;
  @State pressed: number = -1;
  // [EN] The layer's place and size in the window. [CN] 图层在窗口中的位置与尺寸。
  @State private originX: number = 0;
  @State private originY: number = 0;
  @State private layerWidth: number = 0;
  @State private layerHeight: number = 0;
  @State private opened: boolean = false;
  @State private gone: boolean = false;
  onClose: () => void = () => {};
  /** [EN] The row's place in the list. [CN] 行在列表中的下标。 */
  onChoose: (row: number) => void = () => {};
  /** [EN] The color filter of a row icon in the given color. [CN] 指定颜色的行图标滤镜。 */
  iconFilter: (color: string) => ColorFilter = () => new ColorFilter([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0]);

  aboutToAppear(): void {
    setTimeout(() => {
      this.getUIContext().animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
        this.opened = true;
      });
    }, 0);
  }

  cylOnClosing(): void {
    this.getUIContext().animateTo({ duration: 150, curve: Curve.EaseInOut }, () => {
      this.gone = this.closing;
    });
  }

  private veil(): CYLCardRect[] {
    return cylVeilRects(this.layerWidth, this.layerHeight, this.holes.map((hole: CYLCardRect): CYLCardRect => {
      return { x: hole.x - this.originX, y: hole.y - this.originY, width: hole.width, height: hole.height };
    }));
  }

  /** [EN] The screen reader's focus moves to the first row; `requestFocus` moves only the keyboard's. [CN] 将屏幕朗读焦点移到第一行；`requestFocus` 只移动键盘焦点。 */
  private cylFocusForReader(id: string): void {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const event: accessibility.EventInfo = new accessibility.EventInfo('requestFocusForAccessibility', context.applicationInfo.name, 'common');
      event.customId = id;
      accessibility.sendAccessibilityEvent(event).catch(() => {});
    } catch (e) {
      // [EN] No accessibility service. [CN] 没有无障碍服务。
    }
  }

  private titleColor(): string {
    return this.dark ? '#FFFFFF' : '#000000';
  }

  private iconColor(): string {
    return this.dark ? '#A9A9AA' : '#616161';
  }

  @Builder
  cylRowIcon(item: CYLTabCardItem) {
    if (item.kind === CYLTabCardItemKind.Create) {
      Stack() {
        Circle({ width: 24, height: 24 }).fill(this.titleColor())
        Column().width(12).height(2).backgroundColor(this.dark ? '#1C1C1E' : '#FFFFFF')
        Column().width(2).height(12).backgroundColor(this.dark ? '#1C1C1E' : '#FFFFFF')
      }
      .width(24)
      .height(24)
    } else {
      Image(item.image ?? '')
        .width(24)
        .height(24)
        .objectFit(ImageFit.Contain)
        .fillColor(this.iconColor())
        .colorFilter(this.iconFilter(this.iconColor()))
        .accessibilityLevel('no')
    }
  }

  @Builder
  cylRow(item: CYLTabCardItem, row: number) {
    Row() {
      if (item.kind === CYLTabCardItemKind.Create || item.image !== undefined) {
        Column().width(23)
        this.cylRowIcon(item)
        Column().width(14.5)
      } else {
        Column().width(23.6)
      }
      Text(item.title)
        .fontSize('22fp')
        .fontColor(this.titleColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      if (item.kind !== CYLTabCardItemKind.Create && (this.session.currentRow === row || item.showsUnreadDot)) {
        // [EN] 58 vp before the end, the mark's center 32.3 vp before it. [CN] 标题距行尾 58 vp，标记中心距行尾 32.3 vp。
        Column().width(17.2)
        Stack() {
          if (this.session.currentRow === row) {
            SymbolGlyph($r('sys.symbol.checkmark')).fontSize(17).fontColor([this.titleColor()])
          } else {
            Circle({ width: 9.6, height: 9.6 }).fill(this.tint)
          }
        }
        .width(17)
        .height(17)
        Column().width(23.8)
      } else {
        Column().width(24.5)
      }
    }
    .width('100%')
    .height(this.session.rowHeight)
    .backgroundColor(this.pressed === row ? (this.dark ? 'rgba(120,120,128,0.36)' : 'rgba(120,120,128,0.2)') : Color.Transparent)
    .opacity(item.enabled ? 1 : 0.4)
    .onTouch((event: TouchEvent) => {
      this.pressed = event.type === TouchType.Down && item.enabled ? row
        : (event.type === TouchType.Up || event.type === TouchType.Cancel ? -1 : this.pressed);
    })
    // [EN] A disabled row does nothing: its tap is taken here, so it does not close the card. [CN] 不可用的行什么也不做：点击在此被接收，不关闭卡片。
    .onClick(() => {
      if (item.enabled) {
        this.onChoose(row);
      }
    })
    .accessibilityGroup(true)
    .accessibilityText(this.rowLabel(item, row))
    .focusable(true)
    // [EN] The card appears after the page, so the first row asks for the focus. [CN] 卡片晚于页面出现，因此第一行主动请求焦点。
    .onAppear(() => {
      if (row === 0) {
        try {
          this.getUIContext().getFocusController().requestFocus(`cyl.tabCard.row.${item.identifier}`);
        } catch (e) {
          // [EN] Not focusable yet. [CN] 暂不可获得焦点。
        }
        this.cylFocusForReader(`cyl.tabCard.row.${item.identifier}`);
      }
    })
    .id(`cyl.tabCard.row.${item.identifier}`)
  }

  private rowLabel(item: CYLTabCardItem, row: number): string {
    let label = item.title.length > 0 ? item.title : (this.session.names[row] ?? '');
    if (this.session.currentRow === row) {
      label = CYLLocalizedString('%@, %@', label, CYLLocalizedString('选中'));
    } else if (item.showsUnreadDot && item.kind !== CYLTabCardItemKind.Create) {
      label = CYLLocalizedString('%@, %@', label, CYLLocalizedString('有新内容'));
    }
    return item.enabled ? label : CYLLocalizedString('%@, %@', label, CYLLocalizedString('Dimmed'));
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column()
        .width('100%')
        .height('100%')
        .accessibilityLevel('no')
        // [EN] The layer is laid out above the bottom inset: the catcher takes the inset's taps too. [CN] 图层布局在底部安全区之上：接收层同样覆盖安全区。
        .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.CUTOUT], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM, SafeAreaEdge.START, SafeAreaEdge.END])
        .onClick(() => this.onClose())

      // [EN] The veil only paints: its taps reach the catcher under it. [CN] 蒙层只绘制：点击传给下面的接收层。
      ForEach(this.veil(), (rect: CYLCardRect) => {
        Column()
          .width(rect.width)
          .height(rect.height)
          .position({ x: rect.x, y: rect.y })
          .backgroundColor(this.dark ? '#C2000000' : '#C2FFFFFF')
          .opacity(this.opened && !this.gone ? 1 : 0)
          .hitTestBehavior(HitTestMode.None)
          .id('cyl.tabCard.veil')
      }, (rect: CYLCardRect) => `${rect.x}-${rect.y}-${rect.width}-${rect.height}`)

      Column() {
        // [EN] A screen reader's way out without choosing, first in its order. [CN] 屏幕朗读用户无需选择即可关闭，朗读顺序第一。
        Column()
          .width(1)
          .height(1)
          .accessibilityLevel('yes')
          .accessibilityText(CYLLocalizedString('关闭'))
          .onClick(() => this.onClose())
          .id('cyl.tabCard.close')
        Scroll() {
          Column() {
            ForEach(this.session.items, (item: CYLTabCardItem, row: number) => {
              this.cylRow(item, row)
            }, (item: CYLTabCardItem, row: number) => `${row}-${item.identifier}`)
          }
          .padding({ top: CYL_CARD_PADDING - 1, bottom: CYL_CARD_PADDING })
        }
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.None)
        .align(Alignment.Top)
        .width('100%')
        .layoutWeight(1)
      }
      .width(this.session.frame.width)
      .height(this.session.frame.height)
      .position({ x: this.session.frame.x - this.originX, y: this.session.frame.y - this.originY })
      .backgroundColor(this.dark ? '#1C1C1E' : '#FFFFFF')
      .borderRadius(this.session.frame.radius)
      .border({ width: 0.5, color: this.dark ? '#38383A' : '#C6C6C8' })
      .shadow({ radius: 20, color: '#2E000000', offsetX: 0, offsetY: 4 })
      .clip(true)
      // [EN] The padding of the card takes its taps. [CN] 卡片内边距接收点击。
      .onClick(() => {})
      // [EN] Opens fading and scaling from a bottom corner; closes fading only. [CN] 打开时从底部一角缩放淡入；关闭时只淡出。
      .opacity(this.opened && !this.gone ? 1 : 0)
      .scale({ x: this.opened ? 1 : 0.96, y: this.opened ? 1 : 0.96, centerX: this.session.frame.fromRight ? '100%' : '0%', centerY: '100%' })
    }
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.CUTOUT], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM, SafeAreaEdge.START, SafeAreaEdge.END])
    .onAreaChange((_old: Area, area: Area) => {
      this.originX = Number(area.globalPosition.x);
      this.originY = Number(area.globalPosition.y);
      this.layerWidth = Number(area.width);
      this.layerHeight = Number(area.height);
    })
    .onKeyEvent((event: KeyEvent) => {
      if (event.type === KeyType.Down && event.keyCode === KeyCode.KEYCODE_ESCAPE) {
        this.onClose();
        event.stopPropagation();
      }
    })
    .id('cyl.tabCard')
  }
}
