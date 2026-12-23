/**
 * [EN] Where a step to the next or previous tab starts. Pure logic, unit tested with Node (test/CYLSwipeNeighbor.test.mjs). Internal: not exported
 *      from Index.ets.
 * [CN] 切换到下一个或上一个 Tab 时从哪里开始计算。纯逻辑，用 Node 做单元测试（test/CYLSwipeNeighbor.test.mjs）。内部使用：不从 Index.ets 导出。
 */

/**
 * [EN] The tab index the step is counted from: the neighbour is `from + step` (the caller wraps around and skips disabled tabs). On a tab it is
 *      `selectedIndex`. On the plus page (`selectedIndex` < 0) the neighbours are those of the plus button's slot `plusSlot` (its position
 *      among the slots), as iOS does: the tab at `plusSlot` follows it, the tab at `plusSlot - 1` precedes it. Without a plus slot (-1) it is 0.
 *      UNVERIFIED (static, 2026-12-21).
 * [CN] 计算步进的起点 Tab 序号：相邻 Tab 为 `from + step`（循环与跳过不可用 Tab 由调用方处理）。在 Tab 上时为 `selectedIndex`。在加号页面
 *      （`selectedIndex` < 0）时按加号按钮槽位 `plusSlot`（它在各槽位中的位置）取相邻 Tab，与 iOS 相同：序号 `plusSlot` 的 Tab 在其后，
 *      `plusSlot - 1` 的 Tab 在其前。没有加号槽位（-1）时为 0。未验证（静态编写，2026-12-21）。
 */
export function cylSwipeFrom(selectedIndex: number, step: number, plusSlot: number): number {
  if (selectedIndex >= 0) {
    return selectedIndex;
  }
  if (plusSlot < 0) {
    return 0;
  }
  return step > 0 ? plusSlot - 1 : plusSlot;
}
