/**
 * [EN] Lets one touch run the tap of a tab only once: on the Liquid Glass bar a finger that slides a little inside a tab ends as a drag of the lens and as a click of that
 *      tab. Unit tested with Node (test/CYLTouchOnce.test.mjs). Internal: not exported from Index.ets.
 * [CN] 使一次触摸只执行一次 Tab 的点击：在液态玻璃 TabBar 上，手指在某个 Tab 内稍微滑动后抬起，既是镜片拖动的结束，又是该 Tab 的点击。用 Node 做单元测试
 *      （test/CYLTouchOnce.test.mjs）。内部使用：不从 Index.ets 导出。
 */
export class CYLTouchOnce {
  private tab: number = -2;
  private timer: number = -1;

  /** [EN] A new touch starts. [CN] 新的触摸开始。 */
  start(): void {
    clearTimeout(this.timer);
    this.tab = -2;
  }

  /**
   * [EN] true for the first call with this tab in a touch, whichever comes first, the drag or the click. The drag and the click of one release come together, so it is
   *      forgotten 200 ms later: a click without a touch (a screen reader) is a tap of its own.
   * [CN] 一次触摸中第一次以该 Tab 调用时为 true，无论拖动与点击谁先到。同一次抬起的拖动结束与点击会一起到来，因此 200 毫秒后即忘记：没有触摸的点击（读屏）是单独的一次点击。
   */
  take(tab: number): boolean {
    if (this.tab === tab) {
      return false;
    }
    this.start();
    this.tab = tab;
    this.timer = setTimeout(() => this.start(), 200);
    return true;
  }
}
