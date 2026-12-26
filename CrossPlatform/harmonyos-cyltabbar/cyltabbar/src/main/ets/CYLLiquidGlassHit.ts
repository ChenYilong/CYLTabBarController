/**
 * [EN] The size of the layer that takes the touches on the raised part of the plus button of a Liquid Glass bar instead of the page under it. Pure logic, unit tested with Node
 *      (test/CYLLiquidGlassHit.test.mjs). Internal: not exported from Index.ets.
 * [CN] 液态玻璃 TabBar 上，代替其下方页面接收加号按钮凸起部分触摸的图层的尺寸。纯逻辑，用 Node 做单元测试（test/CYLLiquidGlassHit.test.mjs）。内部使用：不从 Index.ets 导出。
 */

/**
 * [EN] How much of the plus button's image (its top and height) rises above the top of the bar; 0 when nothing does. That part takes touches too.
 * [CN] 加号按钮的图片（其顶部与高度）高出 TabBar 顶部的部分；没有时为 0。这一部分同样接收触摸。
 */
export function cylRaisedHeight(barTop: number, imageTop: number, imageHeight: number): number {
  return Math.max(0, Math.min(barTop - imageTop, imageHeight));
}
