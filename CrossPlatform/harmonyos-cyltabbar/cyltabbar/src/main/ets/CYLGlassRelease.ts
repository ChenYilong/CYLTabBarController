/**
 * [EN] What the end of a touch on the Liquid Glass bar selects: the tab of the slot under the lens, or none. Pure logic, unit tested with Node
 *      (test/CYLGlassRelease.test.mjs). Internal: not exported from Index.ets.
 * [CN] 液态玻璃 TabBar 上一次触摸结束时选中什么：镜片所在槽位的 Tab，或不选中。纯逻辑，用 Node 做单元测试（test/CYLGlassRelease.test.mjs）。
 *      内部使用：不从 Index.ets 导出。
 */

/**
 * [EN] The tab to select when a touch ends over the slot of tab `slotTab` (-1 for the plus slot), or -1 for none. A finger that is lifted selects
 *      the tab when it is another tab than `selectedIndex` and enabled; a cancelled touch or pan (`cancelled` true) selects none, and neither does the
 *      tab whose long press was reported in this touch (`longPressed`, -2 for none): a finger that rests on it always drifts a little.
 * [CN] 触摸在 Tab `slotTab` 的槽位上结束时要选中的 Tab（加号槽位为 -1），不选中则为 -1。手指抬起时，若该 Tab 不是 `selectedIndex` 且可用则选中。
 *      系统取消触摸或拖动时 `cancelled` 为 true，不选中；本次触摸中已报告长按的 Tab（`longPressed`，没有时为 -2）同样不选中：停留在其上的手指总会稍有移动。
 */
export function cylGlassReleaseTab(cancelled: boolean, slotTab: number, selectedIndex: number, enabled: boolean, longPressed: number): number {
  if (cancelled || slotTab < 0 || slotTab === selectedIndex || slotTab === longPressed || !enabled) {
    return -1;
  }
  return slotTab;
}
