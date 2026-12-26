// [EN] Layout rules of `CYLAnimatedItemView` that iOS has as `alignment`, `contentInsets` and `accessorySize`: where the
//      content group goes, whether the app's insets or the fixed padding are used, and which accessory size is used. Plain
//      TypeScript, unit-tested on Node. An earlier version was built with hvigor and checked on the x86_64 emulator by
//      `ParityBatch3.test`, left-to-right only. The inset and accessory size rules as they are now passed in `ohosTest` on `7dab8bf71`
//      yet, and neither is the right-to-left case. The padding stays left / right (not mirrored), as iOS, and negative, NaN or
//      infinite insets count as 0.
// [CN] `CYLAnimatedItemView` 中与 iOS 的 `alignment`、`contentInsets`、`accessorySize` 对应的布局规则：内容组的位置、使用 App 的内边距
//      还是固定内边距、使用哪个附件尺寸。纯 TypeScript，在 Node 上做单元测试。较早的版本已用 hvigor 编译，并由 `ParityBatch3.test` 在 x86_64
//      模拟器上验证，仅限从左到右。当前的内边距与附件尺寸规则已随 `7dab8bf71` 的 `ohosTest` 运行，从右到左的用例也是如此。内边距保持左 / 右（不镜像），与 iOS
//      一致；负数、NaN 或无穷大的内边距按 0。

/**
 * [EN] The values of the `alignment` prop: 0 (`CYLAnimatedItemAlignment.Center`) or 1 (`.Leading`). The prop has this type, so `alignment: 7`
 *      does not compile; the layout rules still treat any other number as centered (a value from a configuration file, not typed).
 * [CN] `alignment` prop 的取值：0（`CYLAnimatedItemAlignment.Center`）或 1（`.Leading`）。prop 使用该类型，所以 `alignment: 7` 无法编译；
 *      布局规则对其他数值仍按居中处理（来自配置文件、没有类型的值）。
 */
export type CYLAnimatedItemAlignmentValue = 0 | 1;

/** [EN] Where the content group goes (iOS `CYLAnimatedItemAlignment`). [CN] 内容组的位置（iOS 的 `CYLAnimatedItemAlignment`）。 */
export class CYLAnimatedItemAlignment {
  /** [EN] Centered (default). [CN] 居中（默认）。 */
  static readonly Center: CYLAnimatedItemAlignmentValue = 0;
  /** [EN] Against the leading edge. [CN] 靠前缘。 */
  static readonly Leading: CYLAnimatedItemAlignmentValue = 1;
}

/** [EN] The accessory image side in vp when no size is set (iOS `accessorySize` 18 x 18). [CN] 未设置尺寸时附件图片的边长（vp）（iOS 的 `accessorySize` 为 18 x 18）。 */
export const CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE: number = 18;

export interface CYLAnimatedItemPaddingValue {
  top: number;
  bottom: number;
  left: number;
  right: number;
}

/**
 * [EN] An accessory side: a finite number is used as it is (0 draws nothing, as iOS), a negative one counts as 0 and NaN or
 *      infinite, which cannot be drawn, give the default 18.
 * [CN] 附件边长：有限的数值原样使用（0 表示不绘制，与 iOS 一致），负数按 0，无法绘制的 NaN 或无穷大使用默认的 18。
 */
export function cylAnimatedItemAccessorySide(side: number): number {
  return Number.isFinite(side) ? Math.max(0, side) : CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE;
}

/** [EN] An inset that can be applied: a finite number above 0, else 0 (also when it is not set). [CN] 可应用的内边距：大于 0 的有限数值，否则为 0（未设置时也是 0）。 */
function cylAnimatedItemCleanInset(value: number | undefined): number {
  return value !== undefined && Number.isFinite(value) && value > 0 ? value : 0;
}

/** [EN] Whether the app set any of the four content insets; 0 counts as set. [CN] App 是否设置了四个内容内边距中的任一个；0 也算设置。 */
export function cylAnimatedItemHasInsets(top: number | undefined, bottom: number | undefined, left: number | undefined,
  right: number | undefined): boolean {
  return top !== undefined || bottom !== undefined || left !== undefined || right !== undefined;
}

/**
 * [EN] The padding: the app's insets when any of the four is set (0 included; unset sides are 0), as iOS, whose `contentInsets`
 *      is the whole margin; else the fixed padding of the style. Negative, NaN or infinite insets count as 0. The horizontal
 *      inset of the background style is added on the left and right in both cases. `left` and `right` are the physical left and
 *      right edges, not leading and trailing.
 * [CN] 内边距：四个内边距中任一个被设置时（包括 0；未设置的边为 0）使用 App 的内边距，与 iOS 一致（`contentInsets` 即全部边距）；否则使用
 *      样式的固定内边距。负数、NaN 或无穷大按 0。两种情况下左右都再加上背景样式的水平间距。`left` 与 `right` 是物理的左、右边，不是前缘与后缘。
 */
export function cylAnimatedItemPadding(fixedVertical: number, fixedHorizontal: number, top: number | undefined,
  bottom: number | undefined, left: number | undefined, right: number | undefined, horizontalInset: number): CYLAnimatedItemPaddingValue {
  const replaced: boolean = cylAnimatedItemHasInsets(top, bottom, left, right);
  const vertical: number = replaced ? 0 : fixedVertical;
  const horizontal: number = (replaced ? 0 : fixedHorizontal) + cylAnimatedItemCleanInset(horizontalInset);
  return {
    top: vertical + cylAnimatedItemCleanInset(top),
    bottom: vertical + cylAnimatedItemCleanInset(bottom),
    left: horizontal + cylAnimatedItemCleanInset(left),
    right: horizontal + cylAnimatedItemCleanInset(right)
  };
}

/**
 * [EN] One side of a bare icon item: the icon plus the content insets before and after it on that axis (iOS: size = content +
 *      insets), so the insets add to the item instead of taking room from the icon.
 * [CN] 纯图标条目的一条边长：图标加上该轴上图标前后的内容内边距（iOS：尺寸 = 内容 + 内边距），内边距使条目变大，而不是从图标中扣除空间。
 */
export function cylAnimatedItemBareSide(iconSize: number, before: number | undefined, after: number | undefined): number {
  return iconSize + cylAnimatedItemCleanInset(before) + cylAnimatedItemCleanInset(after);
}

/**
 * [EN] Whether the content group sits against the leading edge: only `CYLAnimatedItemAlignment.Leading` does, any other
 *      number is centered.
 * [CN] 内容组是否靠前缘：只有 `CYLAnimatedItemAlignment.Leading` 靠前缘，其他数值都居中。
 */
export function cylAnimatedItemIsLeading(alignment: number): boolean {
  return alignment === CYLAnimatedItemAlignment.Leading;
}

/** [EN] Where the content group sits in the item's Flex: on its main axis and on its cross axis (true: at the start). [CN] 内容组在条目 Flex 中的位置：主轴与交叉轴（true：靠起点）。 */
export interface CYLAnimatedItemPlacementValue {
  mainAtStart: boolean;
  crossAtStart: boolean;
}

/**
 * [EN] The placement of the content group (iOS `alignment`, which is about the horizontal edge): horizontal axis, the main axis is horizontal, so
 *      Leading puts the group at the start of it; vertical axis, the main axis is vertical, so the group stays centered there and Leading
 *      moves it to the start of the CROSS axis (the leading edge), as every element of a stack is leading-aligned on iOS.
 * [CN] 内容组的位置（iOS 的 `alignment` 指水平方向的边）：水平排列时主轴为水平，靠前缘即靠主轴起点；垂直排列时主轴为垂直，内容组在其上保持居中，
 *      靠前缘使其靠交叉轴起点（前缘），与 iOS 上堆叠的每个元素都靠前缘对齐一致。
 */
export function cylAnimatedItemPlacement(vertical: boolean, alignment: number): CYLAnimatedItemPlacementValue {
  const leading: boolean = cylAnimatedItemIsLeading(alignment);
  return vertical ? { mainAtStart: false, crossAtStart: leading } : { mainAtStart: leading, crossAtStart: false };
}

/**
 * [EN] Whether the item's own layout is a row: a horizontal item, and a vertical one with an accessory beside its icon and title,
 *      which iOS places at the left or right edge on both axes.
 * [CN] 条目自身的布局是否为横向：横排条目，以及在图标与标题旁带附件的竖排条目（iOS 在两个轴向上都把附件放在左或右边缘）。
 */
export function cylAnimatedItemRootIsRow(vertical: boolean, inline: boolean): boolean {
  return !vertical || inline;
}

/**
 * [EN] How far a TopTrailing accessory is moved down from the icon's top edge, so that its top stays inside the item, as iOS
 *      (`max(0, iconTop - height / 2)`). The icon's top follows from the item's height, its paddings and, on the vertical axis, the
 *      title and the gap under the icon; an item without an icon has an icon size and a gap of 0. 0 while the height is not known.
 * [CN] TopTrailing 附件相对图标顶边下移的距离，使附件顶部留在条目内，与 iOS 一致（`max(0, iconTop - height / 2)`）。图标顶边由条目高度、内边距以及
 *      （竖排时）标题与图标下方间距得出；没有图标的条目图标尺寸与间距按 0。高度未知时为 0。
 */
export function cylAnimatedItemCornerShift(vertical: boolean, itemHeight: number, padding: CYLAnimatedItemPaddingValue,
  iconSize: number, gap: number, titleHeight: number, accessoryHeight: number): number {
  if (Number.isNaN(itemHeight) || itemHeight <= 0) {
    return 0;
  }
  const under: number = vertical ? gap + titleHeight : 0;
  const iconTop: number = padding.top + (itemHeight - padding.top - padding.bottom - iconSize - under) / 2;
  return Math.max(0, accessoryHeight / 2 - iconTop);
}

/**
 * [EN] Where a drag that moves the view leaves it (iOS `dragMovesView`): under the finger while it drags, back at 0 once
 *      the view springs back. `dragging` stays true when `dragMovesView` is switched off during a drag, so the view stays
 *      where it was, as on iOS.
 * [CN] 随拖动移动视图时（iOS 的 `dragMovesView`）视图所处的位置：拖动期间跟随手指，视图回弹后回到 0。拖动期间关闭 `dragMovesView` 时
 *      `dragging` 保持为 true，视图停在原处，与 iOS 一致。
 */
export function cylAnimatedItemDragOffset(dragging: boolean, offset: number): number {
  return dragging && Number.isFinite(offset) ? offset : 0;
}
