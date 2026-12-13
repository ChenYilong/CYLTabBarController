/**
 * [EN] What the Rive player does when its `paused` changes (pure logic, unit tested with Node:
 *      test/CYLRivePausePolicy.test.mjs). @ohos/rive has no playback speed, so a pause cannot be speed 0: the player pauses
 *      what plays and remembers that it did (`held`), and continues exactly that when the pause ends. A view that was not
 *      playing is left alone both times, so a pause never starts an icon that rested or had ended.
 * [CN] Rive 播放器在 `paused` 变化时的做法（纯逻辑，用 Node 做单元测试：test/CYLRivePausePolicy.test.mjs）。@ohos/rive 没有播放速度，暂停不能
 *      用速度 0 实现：播放器暂停正在播放的内容并记住这一点（`held`），暂停结束时恰好继续这些内容。原本没有在播放的视图两次都不处理，
 *      因此暂停不会让静止或已结束的图标开始播放。
 */
export class CYLRivePausePolicy {
  /** [EN] Pause what plays and remember it. [CN] 暂停正在播放的内容并记住。 */
  static readonly Hold: string = 'hold';
  /** [EN] Continue what was held. [CN] 继续被暂停的内容。 */
  static readonly Continue: string = 'continue';
  /** [EN] Leave the view as it is. [CN] 保持视图不变。 */
  static readonly None: string = 'none';

  /**
   * [EN] `paused`: the player's new state; `playing`: the view plays now; `held`: this player paused the view earlier and
   *      has not continued it.
   * [CN] `paused`：播放器的新状态；`playing`：视图此刻在播放；`held`：本播放器此前暂停了视图且尚未继续。
   */
  static action(paused: boolean, playing: boolean, held: boolean): string {
    if (paused) {
      return playing && !held ? CYLRivePausePolicy.Hold : CYLRivePausePolicy.None;
    }
    return held ? CYLRivePausePolicy.Continue : CYLRivePausePolicy.None;
  }

  /**
   * [EN] Whether the watcher of a play-once pass may read "not playing" as the end of the pass: not while the player
   *      holds the view paused (a held view is not playing, and its pass has not ended).
   * [CN] 只播放一次的监视器能否把「未在播放」视为这一遍结束：播放器使视图处于暂停期间不能（被暂停的视图不在播放，但这一遍并未结束）。
   */
  static mayReportEnd(held: boolean): boolean {
    return !held;
  }
}
