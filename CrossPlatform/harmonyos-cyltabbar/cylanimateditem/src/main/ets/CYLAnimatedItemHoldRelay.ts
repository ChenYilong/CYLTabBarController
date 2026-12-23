// [EN] What an app's own `animationBuilder` is told through `setHoldHandler`: the progress of a stop or last frame, and the
//      resting progress while the item is at rest. Kept by the item, so a request made before the handler exists is not lost.
//      Plain TypeScript, unit-tested on Node (`test/CYLAnimatedItemHoldRelay.test.mjs`). Not run on an emulator yet.
// [CN] 通过 `setHoldHandler` 告知 App 自定义 `animationBuilder` 的内容：停住或最后一帧的进度，以及条目静止时的静止进度。由条目持有，
//      因此在处理器注册之前发出的请求不会丢失。纯 TypeScript，在 Node 上做单元测试。尚未在模拟器上运行。

export class CYLAnimatedItemHoldRelay {
  private handler?: (progress: number) => void;
  /** [EN] The resting progress last seen. [CN] 最近一次见到的静止进度。 */
  private resting: number | undefined = undefined;

  /**
   * [EN] The own view registers: it gets the outstanding hold at once, else the resting progress when the item is at rest
   *      (`resting` undefined: it is not). [CN] 自定义视图注册：立即得到尚未结束的停住，否则在条目静止时得到静止进度（`resting` 为 undefined 表示并非静止）。
   */
  register(handler: (progress: number) => void, held: number | undefined, resting: number | undefined): void {
    this.handler = handler;
    this.resting = resting;
    const first: number | undefined = held ?? resting;
    if (first !== undefined) {
      handler(first);
    }
  }

  /** [EN] A stop or last frame. [CN] 停住或最后一帧。 */
  hold(progress: number): void {
    this.handler?.(progress);
  }

  /**
   * [EN] The item's playback changed: an item at rest sends a new resting progress, and on deselection also the same one.
   * [CN] 条目的播放设置发生变化：静止的条目发送新的静止进度，取消选中时相同的值也发送。
   */
  follow(resting: number | undefined, deselected: boolean): void {
    if (resting === undefined) {
      return;
    }
    if (deselected || resting !== this.resting) {
      this.handler?.(resting);
    }
    this.resting = resting;
  }
}
