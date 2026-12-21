// [EN] The drag of an animated item as iOS `CYLAnimatedItemViewDelegate` has it: the app may veto a drag before it begins
//      (`animatedItemViewShouldBeginDrag:`), and the end says whether the drag was cancelled
//      (`animatedItemView:didEndDragWithTranslation:cancelled:`). Plain TypeScript, unit-tested on Node. Built with hvigor;
//      the veto and the counters are checked on the x86_64 emulator by `ParityBatch4.test` (no veto, true, false and throwing).
//      No ohosTest case covers whether a vertical swipe that starts on an item still scrolls a parent Scroll. No ohosTest case presses
//      HOME or another system key during a drag, so no ohosTest drives a cancel; the `onActionCancel` handler in `CYLAnimatedItemView.ets` ran
//      once in a hand run at `9807977fd` (HOME pressed with the finger down: asked 1, starts 1, moves 75, ends 0, endsWithCancel 1); `end(true, ...)` is Node-tested; the spring-back is not shown.
// [CN] 动效条目的拖动，与 iOS 的 `CYLAnimatedItemViewDelegate` 一致：App 可在拖动开始前否决
//      （`animatedItemViewShouldBeginDrag:`），结束时说明拖动是否被取消
//      （`animatedItemView:didEndDragWithTranslation:cancelled:`）。纯 TypeScript，在 Node 上做单元测试。已用 hvigor 编译；
//      否决与计数由 `ParityBatch4.test` 在 x86_64 模拟器上验证（无否决、返回 true、返回 false、抛出异常）。
//      没有 ohosTest 用例覆盖“在条目上开始的纵向滑动是否仍会滚动父 Scroll”。没有 ohosTest 用例在拖动期间按 HOME 或其他系统键，
//      所以没有 ohosTest 驱动取消；`CYLAnimatedItemView.ets` 中的 `onActionCancel` 处理函数在 `9807977fd` 上的一次手动运行中运行过一次（手指按下时按 HOME：asked 1、starts 1、moves 75、ends 0、endsWithCancel 1）；`end(true, ...)` 在 Node 上测试；回弹没有被展示。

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
   *      answers anything but true stops it. The error of a throwing veto goes to `onVetoError` (a thrown value that is not an
   *      `Error` is wrapped in one; UNVERIFIED (static, 2026-12-21)). Returns whether it began.
   * [CN] 拖动开始：拖动已启用且否决回调（若设置）返回 true 时才开始。回调抛出异常或返回非 true 都会阻止。抛出异常时错误交给
   *      `onVetoError`（抛出的值不是 `Error` 时包装为 `Error`；未验证（静态编写，2026-12-21））。返回是否开始。
   */
  begin(enabled: boolean, shouldBegin?: () => boolean, onVetoError?: (error: Error) => void): boolean {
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
      } catch (error) {
        answer = false;
        if (error instanceof Error) {
          onVetoError?.(error);
        } else {
          let message: string = 'shouldBeginDrag threw a value that is not an Error';
          try {
            message = String(error);
          } catch (_e) {
            // [EN] `String` throws for some values (an object without a prototype): the fixed message stays, and the drag is still vetoed.
            // [CN] 对某些值（没有原型的对象）`String` 会抛出异常：保留固定消息，拖动仍被否决。
          }
          onVetoError?.(new Error(message));
        }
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
   *      even when it is not reported, because the `onActionCancel` handler of this port receives no event, so the last translation seen
   *      here is the one reported on a cancel (iOS reads `recognizer.translation(in:)` once before its state switch, and the `.ended, .cancelled, .failed` branch passes it on).
   *      [CN] 是否上报移动：只在拖动进行中且拖动已启用时。进行中的拖动即使不上报也会记下位移：本移植的 `onActionCancel` 处理函数收不到事件，
   *      所以取消时上报的是这里记下的最后位移（iOS 在 state 的 switch 之前读取一次 `recognizer.translation(in:)`，`.ended, .cancelled, .failed` 分支把它传出）。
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
   *      translation of the gesture event (`dx`, `dy`), a cancelled end the LAST translation seen by `reportsMove` (the
   *      `onActionCancel` handler takes no event; iOS reads `recognizer.translation(in:)` once before its state switch, and `.ended, .cancelled, .failed` pass it on with `cancelled = recognizer.state != .ended`). Clears the drag, like `finish()`.
   * [CN] 拖动结束时上报的内容；没有进行中的拖动（被否决的拖动、第二次结束）时为 undefined：正常结束上报手势事件的位移（`dx`、`dy`），
   *      被取消的结束上报 `reportsMove` 记下的最后位移（`onActionCancel` 处理函数不带事件；iOS 在 state 的 switch 之前读取一次 `recognizer.translation(in:)`，`.ended, .cancelled, .failed` 分支带着 `cancelled = recognizer.state != .ended` 把它传出）。与 `finish()` 一样清除拖动。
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
