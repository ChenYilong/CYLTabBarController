// [EN] What a parent can read about an animated item. ArkUI gives a parent no access to a child's @State, so the item
//      copies the values it already has into this plain object, which the `CYLAnimatedItemController` exposes read-only
//      (iOS `animationReady`, `countdownState`, `countdownRemainingSeconds`). Plain TypeScript, unit-tested on Node.
//      The values are a snapshot, except the countdown's seconds left, which are read from the clock on every read; none of
//      them triggers a render, read them from a callback or an event.
//      Built with hvigor and checked on the x86_64 emulator by `ParityBatch2.test` (ready and failed files, the restart count, the countdown
//      running, finished and reset). The reset itself is unit-tested on Node; its call at attach is pinned only by a source-order test (not executed). These runs are older than the changes of 2026-12-24 (animationReady true once in place, seconds left read from the clock), which passed in `ohosTest` on `7dab8bf71`.
// [CN] 父组件可以读取的动效条目状态。ArkUI 不允许父组件访问子组件的 @State，所以条目把已有的值复制到这个普通对象中，
//      由 `CYLAnimatedItemController` 以只读方式提供（对应 iOS 的 `animationReady`、`countdownState`、`countdownRemainingSeconds`）。
//      纯 TypeScript，在 Node 上做单元测试。这些值是快照，只有倒计时的剩余秒数在每次读取时按时钟计算；它们都不会触发渲染，请在回调或事件中读取。
//      已用 hvigor 编译，并由 `ParityBatch2.test` 在 x86_64 模拟器上验证（就绪与失败的文件、重播次数、倒计时运行、结束与重置）；
//      重置本身在 Node 上做了单元测试；它在关联时被调用这一点只由源码顺序测试固定（未执行）。这些运行早于 2026-12-24 的改动（animationReady 就位即为 true、剩余秒数按时钟读取），后者已随 `7dab8bf71` 的 `ohosTest` 运行。

/** [EN] The part of a resource manager that tells whether a rawfile exists. [CN] resourceManager 中用于判断 rawfile 是否存在的部分。 */
export interface CYLAnimatedItemRawFileProbe {
  getRawFdSync(path: string): object;
  closeRawFdSync(path: string): void;
}

/**
 * [EN] Whether it is known before any engine runs that the file is not there: not inline JSON, not http(s), and none of the rawfile
 *      `candidates` opens. Each opened descriptor is closed.
 * [CN] 在任何引擎运行之前就能确定文件不存在：不是内联 JSON、不是 http(s)，且 rawfile `candidates` 中没有一个能打开。打开的描述符随即关闭。
 */
export function cylAnimatedItemFileKnownMissing(path: string, inlineJSON: string | undefined, candidates: string[],
  reader: CYLAnimatedItemRawFileProbe): boolean {
  if (inlineJSON !== undefined || /^https?:\/\//i.test(path)) {
    return false;
  }
  for (const name of candidates) {
    try {
      reader.getRawFdSync(name);
      reader.closeRawFdSync(name);
      return false;
    } catch (e) {
      // [EN] Try the next name. [CN] 尝试下一个名称。
    }
  }
  return true;
}

export class CYLAnimatedItemReadout {
  /**
   * [EN] The animation is in place, as iOS `animationReady` (a view exists, also while its file still loads), or loaded (`onLoaded`).
   * [CN] 动画已就位（与 iOS 的 `animationReady` 一致：视图已存在，文件仍在加载时也是），或已加载（`onLoaded`）。
   */
  animationReady: boolean = false;
  /** [EN] The animation file cannot play (`onFailed`). [CN] 动画文件无法播放（`onFailed`）。 */
  animationFailed: boolean = false;
  /** [EN] How often the animation was restarted since the file was set. [CN] 自设置文件以来动画重播的次数。 */
  restartCount: number = 0;
  /** [EN] 0 idle, 1 running, 2 finished (`CYLCountdownIdle`, `CYLCountdownRunning`, `CYLCountdownFinished`). [CN] 0 待机，1 运行中，2 已结束。 */
  countdownState: number = 0;
  /** [EN] The seconds left as copied, and the reader of the item's clock while it has one. [CN] 复制时的剩余秒数，以及条目时钟的读取函数（如有）。 */
  private secondsLeft: number = 0;
  private readLeft?: () => number;

  /** [EN] Whole seconds left, 0 when not running; computed at the read, as iOS. [CN] 剩余整秒数，未运行时为 0；读取时计算，与 iOS 一致。 */
  get countdownRemainingSeconds(): number {
    if (this.countdownState !== 1) {
      return 0;
    }
    return this.wholeSeconds(this.readLeft ? this.readLeft() : this.secondsLeft);
  }
  /** [EN] An item was attached to the controller at least once. [CN] 控制器至少关联过一次条目。 */
  attachedOnce: boolean = false;
  /** [EN] A stop (false) or last-frame (true) asked before any item was attached. [CN] 在关联任何条目之前请求的停住（false）或最后一帧（true）。 */
  pendingHold?: boolean;

  /** [EN] Remembers the call for the first item; after an attach it is the item's job. [CN] 为第一个条目记住该调用；关联之后由条目处理。 */
  noteHoldRequest(lastFrame: boolean): void {
    if (!this.attachedOnce) {
      this.pendingHold = lastFrame;
    }
  }

  /** [EN] A restart asked later replaces a remembered stop. [CN] 之后请求的重播取代记住的停住。 */
  clearHoldRequest(): void {
    this.pendingHold = undefined;
  }

  /** [EN] The remembered call, delivered once. [CN] 记住的调用，只交付一次。 */
  takeHoldRequest(): boolean | undefined {
    const lastFrame: boolean | undefined = this.pendingHold;
    this.pendingHold = undefined;
    return lastFrame;
  }

  /** [EN] A new file starts over: not ready, not failed, no restarts. [CN] 新文件重新开始：未就绪、未失败、重播次数清零。 */
  resetAnimation(): void {
    this.animationReady = false;
    this.animationFailed = false;
    this.restartCount = 0;
  }

  /** [EN] The animation is in place and its file may still be loading (iOS: the view exists). [CN] 动画已就位，文件可能仍在加载（iOS：视图已存在）。 */
  noteInPlace(): void {
    this.animationReady = true;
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
   * [EN] Copies the countdown, and `left`, which reads the seconds left from its clock: a negative, NaN or infinite number of
   *      seconds counts as 0, and a countdown that does not run has none left. A call without `left` drops an earlier one.
   * [CN] 复制倒计时，以及按其时钟读取剩余秒数的 `left`：负数、NaN 或无穷大的秒数按 0 处理，未运行的倒计时没有剩余秒数。不带 `left` 的调用会丢弃之前的。
   */
  noteCountdown(state: number, remainingSeconds: number, left?: () => number): void {
    this.countdownState = state;
    this.secondsLeft = remainingSeconds;
    this.readLeft = left;
  }

  private wholeSeconds(value: number): number {
    return Number.isFinite(value) ? Math.max(0, Math.floor(value)) : 0;
  }
}
