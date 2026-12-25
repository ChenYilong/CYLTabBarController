/**
 * [EN] The geometry of the Liquid Glass lens of `CYLTabBarController` in a row that runs left to right or right to left. The bar keeps
 *      everything in logical slot space (slot 0 is the leading slot; widths and offsets are counted from the leading edge) and mirrors
 *      only where it meets the screen: the lens' `position.x`, the minimized ball's `translate.x` and the finger's `localX`.
 *      Pure logic, unit tested with Node (test/CYLGlassLensGeometry.test.mjs). Internal: not exported from Index.ets.
 * [CN] `CYLTabBarController` 液态玻璃镜片在从左到右或从右到左的行中的几何。TabBar 的一切都放在逻辑槽位空间中（槽位 0 是起始槽位；宽度与偏移
 *      从起始边算起），只在与屏幕相接处做镜像：镜片的 `position.x`、缩小球的 `translate.x` 与手指的 `localX`。
 *      纯逻辑，用 Node 做单元测试（test/CYLGlassLensGeometry.test.mjs）。内部使用：不从 Index.ets 导出。
 */

/**
 * [EN] The physical left edge, inside a row `total` wide, of a box that starts `offset` from the leading edge and is `span` wide. Left to
 *      right it is `offset`; right to left the box is mirrored in the row. It is its own inverse: applied to a physical left edge it gives
 *      the offset from the leading edge, and with `span` 0 it maps a point.
 * [CN] 在宽度为 `total` 的行内，起点距起始边 `offset`、宽 `span` 的方框的物理左边缘。从左到右时为 `offset`；从右到左时方框在行内镜像。
 *      它是自身的逆运算：作用于物理左边缘得到距起始边的偏移；`span` 为 0 时映射一个点。
 */
export function cylMirrorSpan(offset: number, span: number, total: number, rtl: boolean): number {
  return rtl ? total - offset - span : offset;
}

/**
 * [EN] The slot position under a point `x` counted from the leading edge of the slots (fractional between two slot centers, so the lens
 *      follows a finger); `widths` are the slot widths in order. Before the first center it is 0, after the last one it is the last slot.
 * [CN] 距槽位起始边 `x` 处的点所在的槽位位置（在两个槽位中心之间为小数，镜片因此跟随手指）；`widths` 为按顺序的槽位宽度。
 *      第一个中心之前为 0，最后一个中心之后为最后一个槽位。
 */
export function cylGlassSlotAt(widths: number[], x: number): number {
  let center = (widths[0] ?? 0) / 2;
  for (let i = 0; i + 1 < widths.length; i++) {
    const next = center + (widths[i] + widths[i + 1]) / 2;
    if (x < next) {
      return Math.max(0, i + (x - center) / Math.max(1, next - center));
    }
    center = next;
  }
  return Math.max(0, widths.length - 1);
}

/**
 * [EN] The slot whose box a finger left the lens in, from the lens' position: `i` is the middle of slot i, so the edge between the slots i and i + 1 lies as far on the way to i + 1 as slot i has a share in
 *      the width of both. Halfway is right only between slots of the same width.
 * [CN] 手指离开镜片时所在的槽位，由镜片位置得出：`i` 为槽位 i 的中心，因此槽位 i 与 i + 1 的分界在通往 i + 1 的途中，所占比例等于槽位 i 在两者宽度之和中的比例。只有等宽槽位之间的分界才在正中。
 */
export function cylGlassReleaseSlot(widths: number[], position: number): number {
  const slot = Math.floor(position);
  if (slot + 1 >= widths.length) {
    return slot;
  }
  return position - slot < widths[slot] / (widths[slot] + widths[slot + 1]) ? slot : slot + 1;
}

/** [EN] The sum of the slot widths: the width of the row the slots fill. [CN] 槽位宽度之和：槽位占满的行宽。 */
export function cylSlotsTotal(widths: number[]): number {
  return widths.reduce((sum: number, width: number) => sum + width, 0);
}

/** [EN] The width at a slot position; between two slots (a dragged lens) in proportion. [CN] 槽位位置处的宽度；两槽位之间按比例插值。 */
export function cylSlotWidthAt(widths: number[], position: number): number {
  const at = Math.max(0, Math.min(widths.length - 1, position));
  const low = Math.floor(at);
  const high = Math.min(widths.length - 1, low + 1);
  return (widths[low] ?? 0) + ((widths[high] ?? 0) - (widths[low] ?? 0)) * (at - low);
}

/** [EN] The leading edge of a slot position, counted from the row's leading edge. [CN] 槽位位置的起始边，从行起始边算起。 */
export function cylSlotLeadingAt(widths: number[], position: number): number {
  const at = Math.max(0, Math.min(widths.length - 1, position));
  const low = Math.floor(at);
  let left = 0;
  for (let i = 0; i < low; i++) {
    left += widths[i];
  }
  return left + (widths[low] ?? 0) * (at - low);
}

/**
 * [EN] The slot box (physical `left` from the row's content box, and `width`) of a slot position: where the lens' slot is on the screen.
 * [CN] 槽位位置的槽位方框（相对行内容区的物理 `left` 与 `width`）：镜片所在槽位在屏幕上的位置。
 */
export function cylGlassSlotBox(widths: number[], position: number, rtl: boolean): { left: number, width: number } {
  const width = cylSlotWidthAt(widths, position);
  return { left: cylMirrorSpan(cylSlotLeadingAt(widths, position), width, cylSlotsTotal(widths), rtl), width };
}

/**
 * [EN] The slot position under a finger at `localX` (physical, from the row's left edge; `padLeft` is the row's left padding), in either
 *      direction: the point is first mirrored to the leading edge.
 * [CN] 手指在 `localX`（物理坐标，从行左边缘算起；`padLeft` 为行的左内边距）下的槽位位置，两个方向都适用：先把该点镜像到起始边一侧。
 */
export function cylGlassFingerSlot(widths: number[], localX: number, padLeft: number, rtl: boolean): number {
  return cylGlassSlotAt(widths, cylMirrorSpan(localX - padLeft, 0, cylSlotsTotal(widths), rtl));
}

/**
 * [EN] The physical `translate.x` that moves the selected slot to the middle of the ball when the Liquid Glass bar is minimized. The slots keep their width, so together they are wider than the ball, and
 *      ArkUI lays a row that overflows out from its leading edge, also with `FlexAlign.Center`: a slot stays as far from that edge as in the full bar. `center` is the middle of the ball, counted from where
 *      the first slot starts. In a right to left bar the leading edge is the right one, so the slot moves the other way.
 * [CN] 液态玻璃 TabBar 缩小时，把选中槽位移到球中央的物理 `translate.x`。槽位保持宽度，合起来比球宽，而 ArkUI 对溢出的 Row 从起始边开始排列，`FlexAlign.Center` 时也是如此：
 *      槽位到起始边的距离与完整 TabBar 中相同。`center` 为球的中点，从第一个槽位的起点算起。从右到左的 TabBar 中起始边在右侧，因此槽位向相反方向移动。
 */
export function cylGlassBallShift(widths: number[], position: number, center: number, rtl: boolean): number {
  const shift = center - cylSlotLeadingAt(widths, position) - cylSlotWidthAt(widths, position) / 2;
  return rtl ? -shift : shift;
}

/**
 * [EN] The place of what the selected slot shows, an icon, a cover or the plus button's image `height` high, in the ball the bar is minimized to (`ball` across, and the slot is as high then): `top`, counted from
 *      the top of the slot, puts its middle in the middle of the ball, whatever the height of the full bar. `scale`, around that middle, brings what is higher than `largest` down to it; the rest keeps its size.
 * [CN] 选中槽位所显示的内容（高 `height` 的图标、封面图或加号按钮图片）在 TabBar 缩小成的球（直径 `ball`，此时槽位与之同高）中的位置：`top` 从槽位顶部算起，使内容的中点位于球心，与完整 TabBar 的高度无关。
 *      `scale` 以该中点为中心，把高于 `largest` 的内容缩小到该高度；其余保持原尺寸。
 */
export function cylGlassBallContent(height: number, ball: number, largest: number): { top: number, scale: number } {
  return { top: (ball - height) / 2, scale: Math.min(1, largest / height) };
}

/**
 * [EN] Whether a row runs right to left, from where its first and last slots were laid out (`x` and `width`, any common frame): the first
 *      slot's center is right of the last slot's. `undefined` when it cannot be told: a slot without a width (not laid out, hidden) or
 *      both centers at the same place.
 * [CN] 行是否从右到左排列，依据其第一个与最后一个槽位的布局结果（`x` 与 `width`，同一坐标系）：第一个槽位的中心在最后一个槽位的右边。
 *      无法判断时为 `undefined`：槽位没有宽度（尚未布局、隐藏），或两个中心位置相同。
 */
export function cylIsRtlRow(firstX: number, firstWidth: number, lastX: number, lastWidth: number): boolean | undefined {
  if (!(firstWidth > 0) || !(lastWidth > 0)) {
    return undefined;
  }
  const first = firstX + firstWidth / 2;
  const last = lastX + lastWidth / 2;
  return first === last ? undefined : first > last;
}
