// [EN] The drag of an animated item as iOS `CYLAnimatedItemViewDelegate` has it: the app may veto a drag before it begins
//      (`animatedItemViewShouldBeginDrag:`), and the end says whether the drag was cancelled
//      (`animatedItemView:didEndDragWithTranslation:cancelled:`). Plain TypeScript, unit-tested on Node. Built with hvigor;
//      the veto and the counters are checked on the x86_64 emulator by `ParityBatch4.test` (no veto, true, false and throwing).
//      A vertical swipe that starts on an item and a parent Scroll was tried on the emulator and is not tested. No ohosTest case presses
//      HOME or another system key during a drag, so the `cancelled` true path is not covered by an ohosTest. The Windows session
//      cancelled a drag once by hand on 2026-12-20: HOME pressed 2 s into a drag on the `entry` app's page `pages/ParityBatch2to5`,
//      x86_64 emulator, which showed:
//      `endWithCancel -19, 0, cancelled true`. The `onActionCancel` handler of the build that run used read `lastX` / `lastY` itself and
//      did not call `end()`; the handler in this file, which calls `end()`, has not been run on a cancel. `end()` itself is tested on Node.
// [CN] 动效条目的拖动，与 iOS 的 `CYLAnimatedItemViewDelegate` 一致：App 可在拖动开始前否决
//      （`animatedItemViewShouldBeginDrag:`），结束时说明拖动是否被取消
//      （`animatedItemView:didEndDragWithTranslation:cancelled:`）。纯 TypeScript，在 Node 上做单元测试。已用 hvigor 编译；
//      否决与计数由 `ParityBatch4.test` 在 x86_64 模拟器上验证（无否决、返回 true、返回 false、抛出异常）。
//      在条目上开始的纵向滑动与父 Scroll 的关系在模拟器上试过，没有测试。没有 ohosTest 用例在拖动期间按 HOME 或其他系统键，
//      所以 `cancelled` 为 true 的路径没有 ohosTest 覆盖。Windows 会话于 2026-12-20 手动取消过一次拖动：在 `entry` 应用的页面
//      `pages/ParityBatch2to5` 上拖动 2 秒时按 HOME，x86_64 模拟器，显示：
//      `endWithCancel -19, 0, cancelled true`。该次运行所用构建的 `onActionCancel` 处理函数自己读取 `lastX` / `lastY`，没有调用 `end()`；
//      本文件中调用 `end()` 的处理函数没有在取消时运行过。`end()` 本身在 Node 上测试。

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
   *      even when it is not reported, because the `onActionCancel` handler of this port receives no event, so the last translation seen
   *      here is the one reported on a cancel (iOS passes `recognizer.translation(in:)` read in its `.cancelled` case).
   *      [CN] 是否上报移动：只在拖动进行中且拖动已启用时。进行中的拖动即使不上报也会记下位移：本移植的 `onActionCancel` 处理函数收不到事件，
   *      所以取消时上报的是这里记下的最后位移（iOS 上报在 `.cancelled` 时读取的 `recognizer.translation(in:)`）。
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
   *      `onActionCancel` handler takes no event; iOS reads `recognizer.translation(in:)` in its `.cancelled` case). Clears the drag, like `finish()`.
   * [CN] 拖动结束时上报的内容；没有进行中的拖动（被否决的拖动、第二次结束）时为 undefined：正常结束上报手势事件的位移（`dx`、`dy`），
   *      被取消的结束上报 `reportsMove` 记下的最后位移（`onActionCancel` 处理函数不带事件；iOS 在 `.cancelled` 时读取 `recognizer.translation(in:)`）。与 `finish()` 一样清除拖动。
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
