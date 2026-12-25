import { CYLBadge, CYLBadgeAppearance } from 'cyl-badge';
import { CYLLocalizedString } from './CYLLocalization';

/**
 * [EN] The library's "More" of a symmetric bar (docs/PlusButton-Symmetry.md): three dots, its title, and a red dot while one of
 *      the two tabs under it has a badge. It is not a tab: a tap selects nothing. A component of its own, so that the dot follows
 *      the badges as they change.
 * [CN] 对称 TabBar 中库的「更多」（docs/PlusButton-Symmetry.md）：三个点、标题，其下两个 Tab 任一有角标时显示红点。它不是 Tab：点击
 *      不选中任何项。独立组件，使红点随角标变化刷新。
 */
@Component
export struct CYLMoreItem {
  @ObjectLink first: CYLBadge;
  @ObjectLink second: CYLBadge;
  /** [EN] A tab under "More" is selected. [CN] 「更多」下的某个 Tab 处于选中状态。 */
  @Prop selected: boolean = false;
  /** [EN] "Tab, k of m". [CN] 「第 k 个标签，共 m 个」。 */
  @Prop slotPosition: string = '';
  @Prop titleColor: ResourceColor = '';
  @Prop iconColor: ResourceColor = '';
  @Prop iconSize: number = 24;
  /** [EN] The top margin of the icon, as a tab's. [CN] 图标上边距，与 Tab 相同。 */
  @Prop iconTop: number = 0;
  @Prop topPadding: number = 0;
  /** [EN] The slot's width; 0 before the bar is measured. [CN] 槽位宽度；TabBar 测量前为 0。 */
  @Prop slotWidth: number = 0;
  @Prop translateX: number = 0;
  @Prop translateY: number = 0;
  @Prop shown: boolean = true;
  @Prop titleShown: boolean = true;
  /** [EN] The controller's titlePositionAdjustment. [CN] 控制器的 titlePositionAdjustment。 */
  @Prop titleOffsetX: number = 0;
  @Prop titleOffsetY: number = 0;
  onTap: () => void = () => {};
  onTouchDown: () => void = () => {};
  onTouchEnd: () => void = () => {};
  @Prop longPressDuration: number = 500;
  onLongPress: (event: GestureEvent) => void = () => {};

  private hasBadge(): boolean {
    return this.first.isShowBadge() || this.second.isShowBadge();
  }

  private label(): string {
    const title = CYLLocalizedString('更多');
    return this.hasBadge() ? CYLLocalizedString('%@, %@', title, CYLLocalizedString('有新内容')) : title;
  }

  private description(): string {
    return this.selected ? CYLLocalizedString('%@, %@', this.slotPosition, CYLLocalizedString('选中')) : this.slotPosition;
  }

  build() {
    Column() {
      // [EN] The dot sits where a tab's badge does, in right to left too: `position` does not mirror. [CN] 红点位置与 Tab 角标相同（从右到左时也一样）：`position` 不镜像。
      Stack({ alignContent: Alignment.TopStart }) {
        Row({ space: this.iconSize / 12 }) {
          Circle({ width: this.iconSize / 6, height: this.iconSize / 6 }).fill(this.iconColor)
          Circle({ width: this.iconSize / 6, height: this.iconSize / 6 }).fill(this.iconColor)
          Circle({ width: this.iconSize / 6, height: this.iconSize / 6 }).fill(this.iconColor)
        }
        .width(this.iconSize)
        .height(this.iconSize)
        .justifyContent(FlexAlign.Center)
        if (this.hasBadge()) {
          Circle({
            width: CYLBadgeAppearance.globalAppearance.radius * 2,
            height: CYLBadgeAppearance.globalAppearance.radius * 2
          })
            .fill(CYLBadgeAppearance.globalAppearance.backgroundColor)
            .markAnchor({ x: '50%', y: '50%' })
            .position({ x: this.iconSize + 2 + CYLBadgeAppearance.globalAppearance.centerOffset.horizontal,
              y: CYLBadgeAppearance.globalAppearance.centerOffset.vertical })
        }
      }
      .width(this.iconSize)
      .height(this.iconSize)
      .margin({ top: this.iconTop })

      Text(CYLLocalizedString('更多'))
        .fontSize(10)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 3 })
        .fontColor(this.titleColor)
        .opacity(this.titleShown ? 1 : 0)
        .offset({ x: this.titleOffsetX, y: this.titleOffsetY })
    }
    .layoutWeight(1)
    .padding({ top: this.topPadding })
    .constraintSize(this.slotWidth > 0 ? { minWidth: this.slotWidth, maxWidth: this.slotWidth } : { minWidth: 0, maxWidth: '100%' })
    .translate({ x: this.translateX, y: this.translateY })
    .visibility(this.shown ? Visibility.Visible : Visibility.Hidden)
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .accessibilityGroup(true)
    .accessibilityText(this.label())
    .accessibilityDescription(this.description())
    .id('cyl-tab-more')
    .onClick(() => this.onTap())
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.onTouchDown();
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.onTouchEnd();
      }
    })
    .parallelGesture(LongPressGesture({ duration: this.longPressDuration })
      .onAction((event: GestureEvent) => this.onLongPress(event)))
  }
}
