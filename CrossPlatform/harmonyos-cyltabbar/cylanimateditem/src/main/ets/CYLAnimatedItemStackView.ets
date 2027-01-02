import {
  CYLAnimatedItemView, CYLAnimatedItemAxis, CYLAnimatedItemAnimationContext, CYLAnimatedItemController
} from './CYLAnimatedItemView';
import { CYLAnimatedItemBackgroundStyle, CYLAnimatedItemBackgroundModifier } from './CYLAnimatedItemBackground';
import { CYLAnimatedItemStackModel, CYLAnimatedItemStackItem, CYLAnimatedItemStackElement } from './CYLAnimatedItemStackModel';
import { deviceInfo } from '@kit.BasicServicesKit';
import { LifecycleController } from 'cyl-utils';
import { LengthMetrics } from '@kit.ArkUI';

/**
 * [EN] The screen reader role of a stack item: a button when it acts, text otherwise. `accessibilityRole` exists from API 18
 *      and this module supports API 12, so it is set only where the system has it.
 * [CN] 堆叠条目的读屏角色：可执行动作时为按钮，否则为文字。`accessibilityRole` 从 API 18 起提供，而本模块支持 API 12，因此只在系统提供时设置。
 */
class CYLStackItemRoleModifier implements AttributeModifier<ColumnAttribute> {
  isButton: boolean = false;

  constructor(isButton: boolean) {
    this.isButton = isButton;
  }

  applyNormalAttribute(instance: ColumnAttribute): void {
    if (deviceInfo.sdkApiVersion >= 18) {
      instance.accessibilityRole(this.isButton ? AccessibilityRoleType.BUTTON : AccessibilityRoleType.TEXT);
    }
  }
}

/**
 * [EN] A centered vertical stack whose every element is a `CYLAnimatedItemView` (an animated icon above a title): an empty
 *      state, a placeholder, an onboarding card. The HarmonyOS counterpart of iOS `CYLAnimatedItemStackView` (generic form
 *      of CYLTableViewPlaceHolder's `CYLPlaceholderStackView`). Its items, actions and handlers live in `model`
 *      (`CYLAnimatedItemStackModel`): a tap on an item with an action runs that action's handler; a tap anywhere else runs
 *      `backgroundAction` (an item without an action takes no taps, so the tap reaches the background). Titles wrap to the
 *      view's width minus `contentMargin` on each side. Screen reader: the items are read one by one, top to bottom; an item
 *      with an action is a button, decoration (no title, no accessibility text, no action) is hidden, and the first item
 *      reads as a button for the background action when it has no action of its own. `animationBuilder` is handed to every
 *      item, as `CYLAnimatedItemView.animationBuilder`; without one each item uses its built-in engine view.
 * [CN] 每个元素都是 `CYLAnimatedItemView`（动效图标在标题上方）的居中竖向堆叠：空状态、占位图、引导卡片。对应 iOS 的 `CYLAnimatedItemStackView`
 *      （CYLTableViewPlaceHolder `CYLPlaceholderStackView` 的通用形式）。条目、动作与处理保存在 `model`（`CYLAnimatedItemStackModel`）中：点击带动作的条目
 *      执行该动作的处理；点击其他位置执行 `backgroundAction`（没有动作的条目不接收点击，点击会到达背景）。标题按视图宽度减去两侧 `contentMargin` 换行。
 *      读屏：条目自上而下逐个朗读；带动作的条目是按钮，装饰条目（无标题、无无障碍文字、无动作）隐藏，第一个条目没有自己的动作时作为背景动作的按钮朗读。
 *      `animationBuilder` 传给每个条目，与 `CYLAnimatedItemView.animationBuilder` 相同；不传时每个条目使用自己的内置引擎视图。
 */
@Component
export struct CYLAnimatedItemStackView {
  /** [EN] The items, actions and handlers. [CN] 条目、动作与处理。 */
  model: CYLAnimatedItemStackModel = new CYLAnimatedItemStackModel();
  /** [EN] The title color of every item. [CN] 所有条目的标题颜色。 */
  /**
   * [EN] The background of the whole stack, the same rules as `CYLAnimatedItemView`: `flat` (default) fills it with `itemBackgroundColor`;
   *      `liquidGlass` draws the glass (a blur imitation) behind the items where `CYLLiquidGlass.isActive()`, flat elsewhere. Nothing
   *      is drawn until one of the `item…` background properties is set (the shared `CYLAnimatedItemBackgroundModifier`).
   * [CN] 整个堆叠的背景，规则与 `CYLAnimatedItemView` 相同：`flat`（默认）用 `itemBackgroundColor` 填充；`liquidGlass` 在 `CYLLiquidGlass.isActive()` 时于
   *      条目后面绘制玻璃（模糊仿制），否则为扁平。设置任一 `item…` 背景属性之前不绘制任何背景（共用 `CYLAnimatedItemBackgroundModifier`）。
   */
  @Prop itemBackgroundStyle: CYLAnimatedItemBackgroundStyle = CYLAnimatedItemBackgroundStyle.flat;
  /** [EN] The fill (flat) or the tint (glass); '' for none. [CN] 填充色（扁平）或着色（玻璃）；'' 表示无。 */
  @Prop itemBackgroundColor: ResourceColor = '';
  /**
   * [EN] The corner radius in vp: 0 is square, `CYLAnimatedItemCornerRadiusCapsule` a capsule, any other value vp (limited to half the
   *      height by the platform); -1 (the default) is a capsule for Liquid Glass and square for flat.
   * [CN] 圆角半径（vp）：0 为直角，`CYLAnimatedItemCornerRadiusCapsule` 为胶囊，其他值为 vp（平台会截断到半高）；-1（默认）时液态玻璃为胶囊、扁平为直角。
   */
  @Prop itemCornerRadius: number = -1;
  /**
   * [EN] The space between the stack's outer border and its items on the left and right, in vp, added to `contentMargin` horizontally only; -1 (the
   *      default) is `CYLAnimatedItemLiquidGlassContentInset` for the drawn Liquid Glass and 0 for flat, as `CYLAnimatedItemView.itemContentHorizontalInset`.
   * [CN] 堆叠外侧边框与条目之间左右的间距（vp），仅在水平方向叠加到 `contentMargin` 上；-1（默认）时绘制液态玻璃为 `CYLAnimatedItemLiquidGlassContentInset`、
   *      扁平为 0，与 `CYLAnimatedItemView.itemContentHorizontalInset` 相同。
   */
  @Prop itemContentHorizontalInset: number = -1;
  /** [EN] The border width in vp. [CN] 边框宽度（vp）。 */
  @Prop itemBorderWidth: number = 0;
  /** [EN] The border color. [CN] 边框颜色。 */
  @Prop itemBorderColor: ResourceColor = '';
  /** [EN] The share of the color's alpha that tints a Liquid Glass: -1 (the default) is 0.75, 1 the color as it is. [CN] 颜色透明度中用于给液态玻璃着色的比例：-1（默认）为 0.75，1 为原色。 */
  @Prop itemGlassTintAlpha: number = -1;
  @Prop titleColor: ResourceColor = '';
  /** [EN] The title font size of every item. [CN] 所有条目的标题字号。 */
  @Prop titleFontSize: number = 16;
  /**
   * [EN] The animation view of every item; without one (the default) each item uses its built-in engine view, as `CYLAnimatedItemView.animationBuilder`.
   * [CN] 每个条目的动画视图；不传（默认）时每个条目使用自己的内置引擎视图，与 `CYLAnimatedItemView.animationBuilder` 相同。
   */
  @BuilderParam animationBuilder?: (context: CYLAnimatedItemAnimationContext) => void;
  @State private revision: number = 0;
  @State private viewWidth: number = 0;
  private cylListener: () => void = () => {
    this.revision = this.model.revision;
  };

  private cylLifecycle: LifecycleController<CYLAnimatedItemStackView> | undefined = undefined;

  aboutToAppear(): void {
    this.cylLifecycle = new LifecycleController<CYLAnimatedItemStackView>(this);
    this.model.addListener(this.cylListener);
    // [EN] Paired with the listener above: the keyed teardown block removes it (CYLDeallocBlockExecutor). [CN] 与上面的监听配对：带 key 的销毁块移除它（CYLDeallocBlockExecutor）。
    const model = this.model;
    const listener = this.cylListener;
    this.cylLifecycle.registry.addDeallocCallback<CYLAnimatedItemStackView>(() => model.removeListener(listener), { key: 'cyl.stack.listener' });
    this.cylLifecycle.aboutToAppear();
    this.revision = this.model.revision;
  }

  aboutToDisappear(): void {
    this.cylLifecycle?.aboutToDisappear();
  }

  /** [EN] The items; reads `revision`, so every model change redraws the stack. [CN] 条目；读取 `revision`，模型每次变化都会重绘。 */
  private cylItems(): CYLAnimatedItemStackItem[] {
    return this.revision >= 0 ? this.model.items : [];
  }

  /** [EN] What is drawn: the visible items (a hidden item leaves no spacing) and the dividers between them. [CN] 绘制的内容：可见条目（隐藏的条目不留间距）及其间的分隔线。 */
  private cylElementList(): CYLAnimatedItemStackElement[] {
    return this.revision >= 0 ? this.model.elements : [];
  }

  /** [EN] The inset really applied (vp). [CN] 实际应用的间距（vp）。 */
  private cylContentInset(): number {
    return CYLAnimatedItemBackgroundModifier.resolvedContentInset(this.itemBackgroundStyle, this.itemContentHorizontalInset);
  }

  private cylMaxItemWidth(): number | undefined {
    return this.viewWidth > 0 && !this.model.hugsContent ? this.model.maxItemWidth(this.viewWidth - 2 * this.cylContentInset()) : undefined;
  }

  /** [EN] The space before an element: on its leading side in a row (so it follows right-to-left), above it in a column. [CN] 元素之前的间距：在一行中位于前侧（因此随从右到左布局而变），在一列中位于上方。 */
  private cylSpacingMargin(spacingBefore: number): LocalizedMargin {
    return this.model.isHorizontal ? { start: LengthMetrics.vp(spacingBefore) } : { top: LengthMetrics.vp(spacingBefore) };
  }

  /**
   * [EN] The space before an element now: a kept view must not use the one of the element it was created from.
   * [CN] 元素当前之前的间距：保留下来的视图不能使用创建它时那个元素的值。
   */
  private cylSpacingBefore(element: CYLAnimatedItemStackElement): number {
    const now = this.cylElementList().find((other: CYLAnimatedItemStackElement) => other.viewKey === element.viewKey);
    return now === undefined ? element.spacingBefore : now.spacingBefore;
  }

  // [EN] A kept element is not built again, so each component that shows the model reads `revision`: ArkUI then applies all of
  //      its arguments again. [CN] 保留下来的元素不会重新创建，因此每个显示模型的组件都读取 `revision`：ArkUI 随之重新应用其全部参数。
  @Builder
  cylItemView(item: CYLAnimatedItemStackItem) {
    CYLAnimatedItemView({
      itemTitle: this.revision >= 0 ? item.title : '',
      image: item.image as ResourceStr,
      animationUrl: item.animationUrl,
      axis: CYLAnimatedItemAxis.Vertical,
      iconSize: item.iconSize,
      titleLines: item.titleLines,
      titleColor: item.titleColor,
      selectedTitleColor: item.selectedTitleColor,
      stackTitleColor: this.titleColor !== '' ? this.titleColor : this.model.titleColor,
      stackSelectedTitleColor: this.model.selectedTitleColor,
      titleFontSize: this.titleFontSize,
      itemId: item.id,
      isItemEnabled: item.enabled,
      // [EN] The item's OWN explicit colors and the stack's explicit ones go separately: the item resolves item > stack > built-in with its own
      //      state and color mode. [CN] 条目自己的显式颜色与堆叠的显式颜色分开传入：条目按自己的状态与颜色模式解析 条目 > 堆叠 > 内置。
      iconColor: item.iconColor,
      selectedIconColor: item.selectedIconColor,
      disabledIconColor: item.disabledIconColor,
      stackIconColor: this.model.iconColor,
      stackSelectedIconColor: this.model.selectedIconColor,
      stackDisabledIconColor: this.model.disabledIconColor,
      animationRenderingMode: item.animationRenderingMode,
      stackAnimationRenderingMode: this.model.animationRenderingMode,
      animationTint: item.animationTint,
      animationDarkTint: item.animationDarkTint,
      stackAnimationTint: this.model.animationTint,
      stackAnimationDarkTint: this.model.animationDarkTint,
      isBare: true,
      sizesToContent: true,
      controller: item.controller as CYLAnimatedItemController | undefined,
      animationBuilder: this.animationBuilder,
    })
  }

  @Builder
  cylElements() {
        ForEach(this.cylElementList(), (element: CYLAnimatedItemStackElement) => {
          if (element.isDivider) {
            // [EN] The divider is an item view owned by the stack (internal divider mode), with the stack's effective icon color and
            //      tint inheritance, like every item. [CN] 分隔线是堆叠拥有的条目视图（内部分隔线模式），与所有条目一样使用堆叠生效的图标颜色与着色继承。
            CYLAnimatedItemView({
              cylInternalDivider: true,
              cylInternalDividerColor: this.revision >= 0 ? this.model.dividerColor : '',
              cylInternalDividerLength: this.model.dividerLength,
              cylInternalDividerVertical: this.model.isHorizontal,
              stackIconColor: this.model.iconColor,
              stackAnimationTint: this.model.animationTint,
              stackAnimationDarkTint: this.model.animationDarkTint,
              isBare: true,
              sizesToContent: true,
              itemId: element.key
            })
              .margin(this.cylSpacingMargin(this.cylSpacingBefore(element)))
          } else {
            this.cylItemElement(element)
          }
        }, (element: CYLAnimatedItemStackElement) => element.viewKey)
  }

  @Builder
  cylItemElement(element: CYLAnimatedItemStackElement) {
          // [EN] Each element is a wrapper around a bare item view: the wrapper takes the tap and is what the screen reader
          //      reads; the item view only draws (`isBare`), sized by its content (B29). Only an element that acts gets a
          //      click, so the others are not announced as actionable and let a tap through to the background.
          // [CN] 每个元素是包裹纯绘制条目视图（`isBare`）的容器：容器接收点击并由读屏朗读，条目视图按内容决定尺寸（B29）。只有可执行动作的元素才有点击，
          //      其他元素不会被读作可操作，并让点击穿透到背景。
          if (this.revision >= 0 && this.model.takesTaps(element.item)) {
            Column() {
              this.cylItemView(element.item)
            }
            .margin(this.cylSpacingMargin(this.cylSpacingBefore(element)))
            .constraintSize({ maxWidth: this.cylMaxItemWidth() })
            .opacity(element.item.alpha)
            .id(`${element.item.id}-element`)
            .onClick(() => {
              this.model.tapItem(element.item);
            })
            .attributeModifier(new CYLStackItemRoleModifier(true))
            .accessibilityGroup(true)
            .accessibilityText(this.model.accessibilityTextOf(element.item))
            .accessibilityLevel('yes')
          } else {
            Column() {
              this.cylItemView(element.item)
            }
            .margin(this.cylSpacingMargin(this.cylSpacingBefore(element)))
            .constraintSize({ maxWidth: this.cylMaxItemWidth() })
            .opacity(element.item.alpha)
            .id(`${element.item.id}-element`)
            .hitTestBehavior(HitTestMode.None)
            .attributeModifier(new CYLStackItemRoleModifier(false))
            .accessibilityGroup(true)
            .accessibilityText(this.model.accessibilityTextOf(element.item))
            .accessibilityLevel(this.model.isAccessibilityHidden(element.item) ? 'no-hide-descendants' : 'yes')
          }
  }

  build() {
    Column() {
      // [EN] One column (default) or one row (`axis` 'horizontal', iOS `axis`). [CN] 一列（默认）或一行（`axis` 为 'horizontal'，iOS `axis`）。
      // [EN] `revision` is read first, so a vertical stack also becomes a row when `axis` changes. [CN] 先读取 `revision`，使竖向堆叠在 `axis` 改变时也能变为一行。
      if (this.revision >= 0 && this.model.isHorizontal) {
        Row() {
          this.cylElements()
        }
        .alignItems(VerticalAlign.Center)
      } else {
        Column() {
          this.cylElements()
        }
        .alignItems(HorizontalAlign.Center)
      }
    }
    // [EN] Reading `revision` here runs the root's attributes again after every model change. [CN] 在此读取 `revision`，使模型每次变化后根节点的属性重新应用。
    .width(this.revision >= 0 && this.model.hugsContent ? undefined : '100%')
    .height(this.model.hugsContent ? undefined : '100%')
    // [EN] The stack blocks what lies behind it, as an iOS view does. Without a background action its own click is refused, so the host row that
    //      contains it gets the tap (iOS adds its tap recognizer only with one); items with an action still take theirs.
    // [CN] 堆叠会挡住其后面的内容，与 iOS 视图一致。没有背景动作时拒绝其自身的点击，由包含它的宿主行接收（iOS 仅在有背景动作时添加点击识别器）；带动作的
    //      条目仍接收自己的点击。
    .hitTestBehavior(HitTestMode.Default)
    .onGestureJudgeBegin((info: GestureInfo, event: BaseGestureEvent) =>
      info.type === GestureControl.GestureType.CLICK && this.model.backgroundAction === undefined ?
        GestureJudgeResult.REJECT : GestureJudgeResult.CONTINUE)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .padding({ top: this.model.contentMargin, bottom: this.model.contentMargin,
      left: this.model.contentMargin + this.cylContentInset(), right: this.model.contentMargin + this.cylContentInset() })
    .attributeModifier(new CYLAnimatedItemBackgroundModifier(this.itemBackgroundStyle, this.itemBackgroundColor !== '' ? this.itemBackgroundColor : Color.Transparent,
      this.itemCornerRadius, this.itemBorderWidth, this.itemBorderColor !== '' ? this.itemBorderColor : Color.Transparent, this.itemGlassTintAlpha))
    .onAreaChange((oldValue: Area, newValue: Area) => {
      this.viewWidth = Number(newValue.width);
    })
    .onClick(() => {
      this.model.tapBackground();
    })
  }
}
