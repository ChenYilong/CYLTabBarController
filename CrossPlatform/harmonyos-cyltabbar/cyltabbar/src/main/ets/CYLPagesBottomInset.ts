/**
 * [EN] The height (vp) at the bottom of every page that `CYLTabBarController` keeps free, so the last row of a page's content (a long Scroll,
 *      List, Grid or WaterFlow) can always be scrolled up to the top edge of the bar. `visible` is whether the bar is shown (false while it is
 *      hidden or hidden by scrolling, and while the keyboard resizes the pages). `overlays` is whether the bar lies over the pages (FlatDesign and
 *      Liquid Glass; Default and System pages already end above it): then the bar's measured height is kept free (for the minimized Liquid Glass
 *      ball, the ball's height). The raised plus button does not take part: as on iOS and Android it rises over the page content above the bar.
 *      Pure logic, unit tested with Node (test/CYLPagesBottomInset.test.mjs).
 * [CN] `CYLTabBarController` 在每个页面底部保留的高度（vp），使页面内容（很长的 Scroll、List、Grid 或 WaterFlow）的最后一行始终可以滚动到
 *      TabBar 的上边缘。`visible` 表示 TabBar 是否显示（隐藏、因滚动隐藏、键盘缩小页面时为 false）。`overlays` 表示 TabBar 是否覆盖在页面之上
 *      （FlatDesign 与液态玻璃；默认与系统样式的页面本来就止于 TabBar 之上）：此时保留 TabBar 的实测高度（液态玻璃缩小成球时为球的高度）。
 *      凸起的加号按钮不参与：与 iOS、Android 相同，它盖在 TabBar 上方的页面内容之上。纯逻辑，用 Node 做单元测试（test/CYLPagesBottomInset.test.mjs）。
 */
export function cylPagesBottomInset(visible: boolean, overlays: boolean, barHeight: number): number {
  if (!visible || !overlays) {
    return 0;
  }
  return Math.max(0, barHeight);
}

/**
 * [EN] How much of a page the bar covers, in vp: the number the controller reports through `CYLBottomOverlayInsetStorageKey` and
 *      `onBottomOverlayInsetChange`. With `drawsPagesUnderTabBar` the pages are full height under the bar (FlatDesign, Liquid Glass), so the bar covers
 *      its height while it is shown (for the minimized Liquid Glass ball, the ball's height), the same number the default mode keeps free; 0 while the bar
 *      is hidden, hidden by scrolling or the keyboard resizes the pages, for the Default and System styles, and 0 in the default mode, where the pages end
 *      above the bar and nothing is covered. The raised plus button does not take part.
 * [CN] TabBar 覆盖页面的高度（vp）：控制器通过 `CYLBottomOverlayInsetStorageKey` 与 `onBottomOverlayInsetChange` 报告的数值。开启
 *      `drawsPagesUnderTabBar` 时页面在 TabBar 下方占满全高（FlatDesign、液态玻璃），因此 TabBar 显示时覆盖其高度（液态玻璃缩小成球时为球的高度），
 *      与默认模式保留的数值相同；TabBar 隐藏、因滚动隐藏、键盘缩小页面时为 0，默认与系统样式为 0；默认模式下页面止于 TabBar 之上，不覆盖任何东西，也为 0。
 *      凸起的加号按钮不参与。
 */
export function cylCoveredBottomInset(drawsPagesUnder: boolean, visible: boolean, overlays: boolean, barHeight: number): number {
  if (!drawsPagesUnder) {
    return 0;
  }
  return cylPagesBottomInset(visible, overlays, barHeight);
}
