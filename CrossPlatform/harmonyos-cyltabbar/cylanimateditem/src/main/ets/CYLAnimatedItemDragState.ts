// [EN] The drag of an animated item as iOS `CYLAnimatedItemViewDelegate` has it: the app may veto a drag before it begins
//      (`animatedItemViewShouldBeginDrag:`), and the end says whether the drag was cancelled
//      (`animatedItemView:didEndDragWithTranslation:cancelled:`). Plain TypeScript, unit-tested on Node. Built with hvigor;
//      the veto and the counters are checked on the x86_64 emulator by `ParityBatch4.test` (no veto, true, false and throwing).
//      The veto moved to the view's gesture judge (`allows`), before the pan is recognised: that and the `ParityBatch4.test` cases for a vertical swipe over a parent Scroll passed in `ohosTest` on `7dab8bf71` (with the veto at the start of the pan the two cases that expect the page to scroll failed on the x86_64 emulator at `7b49aae`). No ohosTest case presses
//      HOME or another system key during a drag, so no ohosTest drives a system cancel (the case that turns `isDragEnabled` false during a drag drives the other cancelled end; ran in `ohosTest` on `7dab8bf71`); the `onActionCancel` handler in `CYLAnimatedItemView.ets` ran
//      in hand runs made before the drag changes of 2026-12-24 (HOME pressed with the finger down): at `9807977fd` (moves 75), `98b2290ca` (moves 81, lastDx 24, lastDy 7) and `cf3713ebc` (moves 76, lastDx 23, lastDy 7), each with endsWithCancel 1; `end(true, ...)` is Node-tested; the spring-back is not shown.
// [CN] 动效条目的拖动，与 iOS 的 `CYLAnimatedItemViewDelegate` 一致：App 可在拖动开始前否决
//      （`animatedItemViewShouldBeginDrag:`），结束时说明拖动是否被取消
//      （`animatedItemView:didEndDragWithTranslation:cancelled:`）。纯 TypeScript，在 Node 上做单元测试。已用 hvigor 编译；
//      否决与计数由 `ParityBatch4.test` 在 x86_64 模拟器上验证（无否决、返回 true、返回 false、抛出异常）。
//      否决现在在视图的手势判定（`allows`）中、平移被识别之前询问：这一点与父 Scroll 上纵向滑动的 `ParityBatch4.test` 用例已随 `7dab8bf71` 的 `ohosTest` 运行（否决在平移开始时询问的版本上，期望页面滚动的两个用例在 `7b49aae` 的 x86_64 模拟器上失败）。没有 ohosTest 用例在拖动期间按 HOME 或其他系统键，
//      所以没有 ohosTest 驱动系统取消（在拖动期间把 `isDragEnabled` 变为 false 的用例驱动另一种取消的结束，已随 `7dab8bf71` 的 `ohosTest` 运行）；`CYLAnimatedItemView.ets` 中的 `onActionCancel` 处理函数在 `9807977fd`（moves 75）、`98b2290ca`（moves 81、lastDx 24、lastDy 7）与 `cf3713ebc`（moves 76、lastDx 23、lastDy 7）上的手动运行中运行过（均早于 2026-12-24 的拖动改动；手指按下时按 HOME，每次 endsWithCancel 1）；`end(true, ...)` 在 Node 上测试；回弹没有被展示。

/**
 * [EN] What an ended drag reports: the translation (vp) and whether it was cancelled (by the system, or because `isDragEnabled` turned false).
 * [CN] 已结束的拖动上报的内容：位移（vp）以及是否被取消（被系统取消，或因 `isDragEnabled` 变为 false）。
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
   * [EN] Whether a pan may become a drag: dragging is enabled and the veto (when set) answers true. A veto that throws or
   *      answers anything but true refuses it; a disabled drag does not ask the veto. The view asks this before the pan is
   *      recognised (its gesture judge), as iOS asks in `gestureRecognizerShouldBegin`, so a refused pan leaves the touch to a
   *      parent Scroll. It changes no drag state.
   * [CN] 平移能否成为拖动：拖动已启用且否决回调（若设置）返回 true。回调抛出异常或返回非 true 都会拒绝；拖动未启用时不询问否决回调。
   *      视图在平移被识别之前询问（手势判定），与 iOS 在 `gestureRecognizerShouldBegin` 中询问一致，因此被拒绝的平移把触摸留给父 Scroll。
   *      它不改变任何拖动状态。
   */
  allows(enabled: boolean, shouldBegin?: () => boolean): boolean {
    if (!enabled) {
      return false;
    }
    if (shouldBegin === undefined) {
      return true;
    }
    try {
      return shouldBegin() === true;
    } catch (error) {
      console.warn(`[CYLAnimatedItem] shouldBeginDrag threw, the drag is vetoed: ${error}`);
      return false;
    }
  }

  /** [EN] The recognised pan starts: it is a drag when `allows` answered true for it. Returns whether it began. [CN] 已识别的平移开始：`allows` 对它返回 true 时即为拖动。返回是否开始。 */
  begin(allowed: boolean): boolean {
    this.active = allowed;
    this.lastX = 0;
    this.lastY = 0;
    return allowed;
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
