/**
 * [EN] Whether a ball-sized layer takes the touches that start on the minimized ball (Liquid Glass bar minimized into a ball and the pages under the bar,
 *      `drawsPagesUnderTabBar` true). As iOS, the ball takes the touch that starts on it, so a click on the ball no longer taps the page row under it; a swipe that
 *      starts on the ball does not scroll the page. Everything outside the ball (the expanded capsule, the default mode, the rest of the bar's band) keeps passing
 *      touches through to the pages. Pure logic, unit tested with Node (test/CYLLiquidGlassHit.test.mjs); internal, not exported from Index.ets.
 * [CN] 缩小成球的 TabBar（液态玻璃缩小成球且页面在 TabBar 下方，`drawsPagesUnderTabBar` 为 true）上，是否由一个球大小的图层接收从球上开始的触摸。与 iOS 相同，球接收从它上面开始的触摸，
 *      因此点击球不再点到其下的页面行；从球上开始的滑动不会滚动页面。球之外的一切（展开的胶囊、默认模式、TabBar 带状区域的其余部分）仍把触摸传给页面。
 *      纯逻辑，用 Node 做单元测试（test/CYLLiquidGlassHit.test.mjs）；内部使用，不从 Index.ets 导出。
 */
export function cylBallTakesTouch(minimized: boolean, drawsPagesUnder: boolean): boolean {
  return minimized && drawsPagesUnder;
}
