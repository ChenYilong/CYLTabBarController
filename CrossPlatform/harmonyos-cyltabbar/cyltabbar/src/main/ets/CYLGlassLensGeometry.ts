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
 * [EN] The physical `translate.x` that moves the selected slot to the capsule's center when the Liquid Glass bar is minimized into a ball:
 *      the center of the row (`total / 2`) less the physical center of the slot. The slot's physical place is the mirrored one in a right
 *      to left bar, so the ball slides the other way there.
 * [CN] 液态玻璃缩小成球时，把选中槽位移到胶囊中心的物理 `translate.x`：行中心（`total / 2`）减去槽位的物理中心。从右到左的 TabBar 中槽位的
 *      物理位置是镜像后的位置，因此球向相反方向滑动。
 */
export function cylGlassBallShift(widths: number[], position: number, rtl: boolean): number {
  const box = cylGlassSlotBox(widths, position, rtl);
  return cylSlotsTotal(widths) / 2 - (box.left + box.width / 2);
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
