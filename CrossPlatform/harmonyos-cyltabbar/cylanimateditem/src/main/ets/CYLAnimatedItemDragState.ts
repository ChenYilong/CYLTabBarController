// [EN] The drag of an animated item as iOS `CYLAnimatedItemViewDelegate` has it: the app may veto a drag before it begins
//      (`animatedItemViewShouldBeginDrag:`), and the end says whether the drag was cancelled
//      (`animatedItemView:didEndDragWithTranslation:cancelled:`). Plain TypeScript, unit-tested on Node. Written statically,
//      never built: UNVERIFIED on HarmonyOS.
// [CN] 动效条目的拖动，与 iOS 的 `CYLAnimatedItemViewDelegate` 一致：App 可在拖动开始前否决
//      （`animatedItemViewShouldBeginDrag:`），结束时说明拖动是否被取消
//      （`animatedItemView:didEndDragWithTranslation:cancelled:`）。纯 TypeScript，在 Node 上做单元测试。静态编写，未编译：在 HarmonyOS 上未验证。

export class CYLAnimatedItemDragState {
  /** [EN] A drag began and was not vetoed, and has not ended. [CN] 拖动已开始、未被否决且尚未结束。 */
  active: boolean = false;
  /** [EN] The last translation of the active drag, in vp. [CN] 进行中拖动的最后位移（vp）。 */
  lastX: number = 0;
  lastY: number = 0;

  /**
   * [EN] A drag starts: it begins when dragging is enabled and the veto (when set) answers true. A veto that throws or
   *      answers anything but true stops it. Returns whether it began.
   * [CN] 拖动开始：拖动已启用且否决回调（若设置）返回 true 时才开始。回调抛出异常或返回非 true 都会阻止。返回是否开始。
   */
  begin(enabled: boolean, shouldBegin?: () => boolean): boolean {
    this.active = false;
    this.lastX = 0;
    this.lastY = 0;
    if (!enabled) {
      return false;
    }
    if (shouldBegin !== undefined) {
      let answer: boolean = false;
      try {
        answer = shouldBegin() === true;
      } catch (_error) {
        answer = false;
      }
      if (!answer) {
        return false;
      }
    }
    this.active = true;
    return true;
  }

  /**
   * [EN] Whether a move is reported: only during an active drag, which keeps its translation for a cancelled end (iOS reports
   *      the last translation with `cancelled` true). [CN] 是否上报移动：只在拖动进行中，并记下位移，供被取消的结束使用（iOS 在
   *      `cancelled` 为 true 时上报最后的位移）。
   */
  reportsMove(enabled: boolean, dx: number, dy: number): boolean {
    if (this.active) {
      this.lastX = dx;
      this.lastY = dy;
    }
    return this.active && enabled;
  }

  /**
   * [EN] The drag ends or is cancelled: returns whether an end is reported (only for an active drag, once) and clears it.
   * [CN] 拖动结束或被取消：返回是否上报结束（仅对进行中的拖动，且只一次），并清除状态。
   */
  finish(): boolean {
    const wasActive: boolean = this.active;
    this.active = false;
    return wasActive;
  }
}
