/**
 * [EN] Why an animated item is paused, and which event a change posts (pure logic, unit tested with Node:
 *      test/CYLAnimatedItemPauseState.test.mjs). An item is paused by the user's scrolling (the scroll observer of
 *      `CYLAnimatedItemView`) or by its host (`CYLAnimatedItemController.pauseAnimation()`, as iOS `CYLAnimatedItemView.pauseAnimation()`);
 *      the two are kept apart, so the end of a scroll does not resume an item its host paused, and a host's resume does not
 *      play an item in a scroll that still runs. The engine holds its frame while `paused` is true (playback speed 0).
 *      Each call returns the event to post, or undefined when the item was already in that state: `cyl.animation.didPause`
 *      when the item becomes paused, `cyl.animation.didResume` when nothing pauses it any more.
 * [CN] 动效条目为何处于暂停，以及状态变化时发出哪个事件（纯逻辑，用 Node 做单元测试：test/CYLAnimatedItemPauseState.test.mjs）。条目可因用户滚动
 *      （`CYLAnimatedItemView` 的滚动观察者）或因宿主（`CYLAnimatedItemController.pauseAnimation()`，对应 iOS 的
 *      `CYLAnimatedItemView.pauseAnimation()`）而暂停；两者分开记录，因此滚动结束不会恢复被宿主暂停的条目，宿主的恢复也不会让仍在滚动中的条目播放。
 *      `paused` 为 true 时引擎保持当前帧（播放速度 0）。每次调用返回应发出的事件；条目已处于该状态时返回 undefined：条目变为暂停时为
 *      `cyl.animation.didPause`，不再有任何暂停原因时为 `cyl.animation.didResume`。
 */
export class CYLAnimatedItemPauseState {
  static readonly DidPause: string = 'cyl.animation.didPause';
  static readonly DidResume: string = 'cyl.animation.didResume';

  private scroll: boolean = false;
  private host: boolean = false;

  /** [EN] true while anything pauses the item. [CN] 有任一暂停原因时为 true。 */
  get paused(): boolean {
    return this.scroll || this.host;
  }

  /** [EN] true while the host's `pauseAnimation()` holds. [CN] 宿主的 `pauseAnimation()` 生效期间为 true。 */
  get pausedByHost(): boolean {
    return this.host;
  }

  /** [EN] true while the user's scrolling pauses the item. [CN] 用户滚动使条目暂停期间为 true。 */
  get pausedByScroll(): boolean {
    return this.scroll;
  }

  /** [EN] The user started to scroll. [CN] 用户开始滚动。 */
  pauseForScroll(): string | undefined {
    return this.change(true, this.host);
  }

  /** [EN] The scroll ended. [CN] 滚动结束。 */
  resumeAfterScroll(): string | undefined {
    return this.change(false, this.host);
  }

  /** [EN] The host's `pauseAnimation()`. [CN] 宿主的 `pauseAnimation()`。 */
  pauseByHost(): string | undefined {
    return this.change(this.scroll, true);
  }

  /** [EN] The host's `resumeAnimation()`. [CN] 宿主的 `resumeAnimation()`。 */
  resumeByHost(): string | undefined {
    return this.change(this.scroll, false);
  }

  /**
   * [EN] The item is played from the start (`restartAnimation()`, a new restart token): this ends the host's pause, as
   *      `playAnimation()` ends a pause on iOS, and posts nothing (the item posts `cyl.animation.didStart`). A scroll that
   *      still runs keeps the item paused, as before this class.
   * [CN] 条目从头播放（`restartAnimation()`、新的重播 token）：这会结束宿主的暂停（与 iOS 上 `playAnimation()` 结束暂停相同），不发出事件
   *      （条目会发出 `cyl.animation.didStart`）。仍在进行的滚动继续让条目保持暂停，与引入本类之前相同。
   */
  restart(): void {
    this.host = false;
  }

  private change(scroll: boolean, host: boolean): string | undefined {
    const before = this.paused;
    this.scroll = scroll;
    this.host = host;
    if (this.paused === before) {
      return undefined;
    }
    return this.paused ? CYLAnimatedItemPauseState.DidPause : CYLAnimatedItemPauseState.DidResume;
  }
}
