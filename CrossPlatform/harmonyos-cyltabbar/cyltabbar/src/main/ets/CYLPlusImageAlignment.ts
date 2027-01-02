/**
 * [EN] Where a titled plus image sits in the Stack that holds it, as a pure function without ArkUI. The image is aligned to the top only
 *      when it is taller than the row it sits in (the Liquid Glass capsule's height, 42 vp when minimized, or the bar's height); an image
 *      that fits keeps the centred layout. Node tests: test/CYLPlusImageAlignment.test.mjs.
 * [CN] 带标题的加号图片在所在 Stack 中的位置，不依赖 ArkUI 的纯函数。只有当图片高于所在行（液态玻璃胶囊高度，缩小时为 42 vp，否则为 TabBar 高度）时
 *      才靠顶对齐；能放进去的图片保持居中。Node 测试：test/CYLPlusImageAlignment.test.mjs。
 */

/** [EN] True when the image is aligned to the top of its Stack. [CN] 为真时，图片在其 Stack 中靠顶对齐。 */
export function cylPlusImageAlignsTop(alignsTitle: boolean, imageSize: number, rowHeight: number): boolean {
  return alignsTitle && imageSize > rowHeight;
}
