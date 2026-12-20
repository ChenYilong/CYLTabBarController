// [EN] What a parent can read about an animated item. ArkUI gives a parent no access to a child's @State, so the item
//      copies the values it already has into this plain object, which the `CYLAnimatedItemController` exposes read-only
//      (iOS `animationReady`, `countdownState`, `countdownRemainingSeconds`). Plain TypeScript, unit-tested on Node.
//      The values are a snapshot: they do not trigger a render, read them from a callback or an event.
//      Built with hvigor and checked on the x86_64 emulator by `ParityBatch2.test` (ready and failed files, the restart count, the countdown
//      running, finished and reset). The reset itself is unit-tested on Node; its call at attach is pinned only by a source-order test (not executed).
// [CN] 父组件可以读取的动效条目状态。ArkUI 不允许父组件访问子组件的 @State，所以条目把已有的值复制到这个普通对象中，
//      由 `CYLAnimatedItemController` 以只读方式提供（对应 iOS 的 `animationReady`、`countdownState`、`countdownRemainingSeconds`）。
//      纯 TypeScript，在 Node 上做单元测试。这些值是快照：不会触发渲染，请在回调或事件中读取。
//      已用 hvigor 编译，并由 `ParityBatch2.test` 在 x86_64 模拟器上验证（就绪与失败的文件、重播次数、倒计时运行、结束与重置）；
//      重置本身在 Node 上做了单元测试；它在关联时被调用这一点只由源码顺序测试固定（未执行）。

export class CYLAnimatedItemReadout {
  /** [EN] The animation file is loaded and ready (`onLoaded`). [CN] 动画文件已加载就绪（`onLoaded`）。 */
  animationReady: boolean = false;
  /** [EN] The animation file cannot play (`onFailed`). [CN] 动画文件无法播放（`onFailed`）。 */
  animationFailed: boolean = false;
  /** [EN] How often the animation was restarted since the file was set. [CN] 自设置文件以来动画重播的次数。 */
  restartCount: number = 0;
  /** [EN] 0 idle, 1 running, 2 finished (`CYLCountdownIdle`, `CYLCountdownRunning`, `CYLCountdownFinished`). [CN] 0 待机，1 运行中，2 已结束。 */
  countdownState: number = 0;
  /** [EN] Whole seconds left, 0 when not running. [CN] 剩余整秒数，未运行时为 0。 */
  countdownRemainingSeconds: number = 0;

  /** [EN] A new file starts over: not ready, not failed, no restarts. [CN] 新文件重新开始：未就绪、未失败、重播次数清零。 */
  resetAnimation(): void {
    this.animationReady = false;
    this.animationFailed = false;
    this.restartCount = 0;
  }

  /** [EN] The engine reported the file ready. [CN] 引擎报告文件就绪。 */
  noteLoaded(): void {
    this.animationReady = true;
    this.animationFailed = false;
  }

  /** [EN] The engine reported the file cannot play. [CN] 引擎报告文件无法播放。 */
  noteFailed(): void {
    this.animationReady = false;
    this.animationFailed = true;
  }

  /** [EN] The animation plays again from the start. [CN] 动画从头重新播放。 */
  noteAnimationRestart(): void {
    this.restartCount += 1;
  }

  /**
   * [EN] Copies the countdown: a negative, NaN or infinite number of seconds counts as 0, and a countdown that does not run has none left.
   * [CN] 复制倒计时：负数、NaN 或无穷大的秒数按 0 处理，未运行的倒计时没有剩余秒数。
   */
  noteCountdown(state: number, remainingSeconds: number): void {
    this.countdownState = state;
    const seconds: number = Number.isFinite(remainingSeconds) ? Math.max(0, Math.floor(remainingSeconds)) : 0;
    this.countdownRemainingSeconds = state === 1 ? seconds : 0;
  }
}
