/**
 * [EN] Which touches a Liquid Glass bar takes instead of the page under it. Pure logic, unit tested with Node (test/CYLLiquidGlassHit.test.mjs). Internal:
 *      not exported from Index.ets.
 * [CN] 液态玻璃 TabBar 代替其下方的页面接收哪些触摸。纯逻辑，用 Node 做单元测试（test/CYLLiquidGlassHit.test.mjs）。内部使用：不从 Index.ets 导出。
 */

/**
 * [EN] Whether the bar takes the touches that start on it: a Liquid Glass bar with the pages under it (`drawsPagesUnderTabBar` true), as the capsule and as the
 *      ball. As on iOS, a click on it does not reach the page row under it, and a swipe that starts on it does not scroll the page. Everything beside, above
 *      and below it still reaches the pages. In the default mode no page lies under the bar.
 * [CN] TabBar 是否接收从它上面开始的触摸：页面在其下方的液态玻璃 TabBar（`drawsPagesUnderTabBar` 为 true），胶囊与球都是如此。与 iOS 相同，点击它不会点到其下的页面行，
 *      从它上面开始的滑动不会滚动页面。它的两侧、上方与下方的触摸仍传给页面。默认模式下 TabBar 下方没有页面。
 */
export function cylBarTakesTouch(liquidGlass: boolean, drawsPagesUnder: boolean): boolean {
  return liquidGlass && drawsPagesUnder;
}

/**
 * [EN] How much of the plus button's image (its top and height) rises above the top of the bar; 0 when nothing does. That part takes touches too.
 * [CN] 加号按钮的图片（其顶部与高度）高出 TabBar 顶部的部分；没有时为 0。这一部分同样接收触摸。
 */
export function cylRaisedHeight(barTop: number, imageTop: number, imageHeight: number): number {
  return Math.max(0, Math.min(barTop - imageTop, imageHeight));
}
