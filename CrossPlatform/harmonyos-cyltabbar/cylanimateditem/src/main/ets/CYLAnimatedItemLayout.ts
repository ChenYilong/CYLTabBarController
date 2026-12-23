// [EN] Layout rules of `CYLAnimatedItemView` that iOS has as `alignment`, `contentInsets` and `accessorySize`: where the
//      content group goes, how the insets add to the fixed padding, and which accessory size is used. Plain TypeScript,
//      unit-tested on Node. Built with hvigor and checked on the x86_64 emulator by `ParityBatch3.test` (alignment, the contentInset
//      edges and sum, accessory size, iconHidden, dragMovesView), left-to-right only: right-to-left is not handled (the padding is
//      left / right, not mirrored) and negative, NaN or infinite insets count as 0.
// [CN] `CYLAnimatedItemView` 中与 iOS 的 `alignment`、`contentInsets`、`accessorySize` 对应的布局规则：内容组的位置、内边距如何叠加到
//      固定内边距上、使用哪个附件尺寸。纯 TypeScript，在 Node 上做单元测试。已用 hvigor 编译，并由 `ParityBatch3.test` 在 x86_64 模拟器上验证
//      （对齐、各边内边距及其和、附件尺寸、iconHidden、dragMovesView），仅限从左到右：不处理从右到左（内边距为左 / 右，不镜像），负数、NaN 或无穷大的内边距按 0。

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
 * [EN] An accessory side: a number above 0 is used as it is, 0, a negative, NaN or infinite number falls back to the default 18.
 * [CN] 附件边长：大于 0 的数值原样使用，0、负数、NaN 或无穷大回到默认的 18。
 */
export function cylAnimatedItemAccessorySide(side: number): number {
  return Number.isFinite(side) && side > 0 ? side : CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE;
}

/**
 * [EN] The padding: the fixed padding of the style plus the app's insets (negative, NaN or infinite insets count as 0) plus the
 *      horizontal inset of the background style on the left and right (iOS `contentInsets` + the horizontal inset).
 *      `left` and `right` are the physical left and right edges, not leading and trailing.
 * [CN] 内边距：样式的固定内边距，加上 App 设置的内边距（负数、NaN 或无穷大按 0），再在左右加上背景样式的水平间距
 *      （iOS 的 `contentInsets` 加水平间距）。`left` 与 `right` 是物理的左、右边，不是前缘与后缘。
 */
export function cylAnimatedItemPadding(fixedVertical: number, fixedHorizontal: number, top: number, bottom: number,
  left: number, right: number, horizontalInset: number): CYLAnimatedItemPaddingValue {
  const clean = (value: number): number => (Number.isFinite(value) && value > 0 ? value : 0);
  return {
    top: fixedVertical + clean(top),
    bottom: fixedVertical + clean(bottom),
    left: fixedHorizontal + clean(horizontalInset) + clean(left),
    right: fixedHorizontal + clean(horizontalInset) + clean(right)
  };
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
 * [EN] Where a drag that moves the view leaves it (iOS `dragMovesView`): under the finger while it drags, back at 0 once
 *      the view springs back. `dragging` stays true when `dragMovesView` is switched off during a drag, so the view stays
 *      where it was, as on iOS.
 * [CN] 随拖动移动视图时（iOS 的 `dragMovesView`）视图所处的位置：拖动期间跟随手指，视图回弹后回到 0。拖动期间关闭 `dragMovesView` 时
 *      `dragging` 保持为 true，视图停在原处，与 iOS 一致。
 */
export function cylAnimatedItemDragOffset(dragging: boolean, offset: number): number {
  return dragging && Number.isFinite(offset) ? offset : 0;
}
