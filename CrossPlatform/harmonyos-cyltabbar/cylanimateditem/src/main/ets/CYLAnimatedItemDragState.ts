// [EN] The drag of an animated item as iOS `CYLAnimatedItemViewDelegate` has it: the app may veto a drag before it begins
//      (`animatedItemViewShouldBeginDrag:`), and the end says whether the drag was cancelled
//      (`animatedItemView:didEndDragWithTranslation:cancelled:`). Plain TypeScript, unit-tested on Node. Built with hvigor;
//      the veto and the counters are checked on the x86_64 emulator by `ParityBatch4.test` (no veto, true, false and throwing).
//      A vertical swipe that starts on an item and a parent Scroll was tried on the emulator and is not tested. The `cancelled` true
//      path is not covered by an ohosTest (the UI driver cannot inject a system cancel); the Windows session did it once by hand
//      on 2026-12-20 (HOME pressed 2 s into a drag on the combined demo page of the example app, x86_64 emulator: `endWithCancel -19,
//      0, cancelled true`) with an earlier handler body that did not call `end()`, so that run does not cover the current handler.
//      `end()` itself is tested on Node.
// [CN] 动效条目的拖动，与 iOS 的 `CYLAnimatedItemViewDelegate` 一致：App 可在拖动开始前否决
//      （`animatedItemViewShouldBeginDrag:`），结束时说明拖动是否被取消
//      （`animatedItemView:didEndDragWithTranslation:cancelled:`）。纯 TypeScript，在 Node 上做单元测试。已用 hvigor 编译；
//      否决与计数由 `ParityBatch4.test` 在 x86_64 模拟器上验证（无否决、返回 true、返回 false、抛出异常）。
//      在条目上开始的纵向滑动与父 Scroll 的关系在模拟器上试过，没有测试。`cancelled` 为 true 的路径没有 ohosTest 覆盖
//      （UI 驱动无法注入系统取消）；Windows 会话于 2026-12-20 手动做过一次（在示例应用的组合演示页拖动 2 秒时按 HOME，
//      x86_64 模拟器：`endWithCancel -19, 0, cancelled true`），当时的处理函数尚未调用 `end()`，因此该次运行不覆盖当前的处理函数。
//      `end()` 本身在 Node 上测试。

/**
 * [EN] What an ended drag reports: the translation (vp) and whether the system cancelled it.
 * [CN] 已结束的拖动上报的内容：位移（vp）以及是否被系统取消。
 */
export interface CYLAnimatedItemDragEnd {
  dx: number;
  dy: number;
  cancelled: boolean;
}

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
   * [EN] Whether a move is reported: only during an active drag while dragging is enabled. An active drag keeps the translation
   *      even when it is not reported, for a cancelled end (iOS reports the last translation with `cancelled` true).
   *      [CN] 是否上报移动：只在拖动进行中且拖动已启用时。进行中的拖动即使不上报也会记下位移，供被取消的结束使用（iOS 在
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

  /**
   * [EN] What the end of the drag reports, or undefined when no drag is active (a vetoed drag, a second end): a normal end reports the
   *      translation of the gesture event (`dx`, `dy`), a cancelled end the LAST translation seen by `reportsMove` (as iOS, whose cancelled
   *      gesture has no final event). Clears the drag, like `finish()`.
   * [CN] 拖动结束时上报的内容；没有进行中的拖动（被否决的拖动、第二次结束）时为 undefined：正常结束上报手势事件的位移（`dx`、`dy`），
   *      被取消的结束上报 `reportsMove` 记下的最后位移（与 iOS 一致，被取消的手势没有最终事件）。与 `finish()` 一样清除拖动。
   */
  end(cancelled: boolean, dx: number, dy: number): CYLAnimatedItemDragEnd | undefined {
    const lastX: number = this.lastX;
    const lastY: number = this.lastY;
    if (!this.finish()) {
      return undefined;
    }
    return cancelled ? { dx: lastX, dy: lastY, cancelled: true } : { dx: dx, dy: dy, cancelled: false };
  }
}
