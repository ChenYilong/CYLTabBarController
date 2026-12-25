/**
 * [EN] Geometry of the Liquid Glass lens over tab slots of different widths. Pure logic, unit tested with Node (test/CYLGlassLensGeometry.test.mjs). Internal: not exported from Index.ets.
 * [CN] 液态玻璃镜片在不同宽度 Tab 槽位上的几何。纯逻辑，用 Node 做单元测试（test/CYLGlassLensGeometry.test.mjs）。内部使用：不从 Index.ets 导出。
 */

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
