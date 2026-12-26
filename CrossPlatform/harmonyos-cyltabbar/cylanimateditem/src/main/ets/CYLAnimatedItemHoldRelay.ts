// [EN] What an app's own `animationBuilder` is told through `setHoldHandler`: the progress of a stop or last frame, and the
//      resting progress while the item is at rest. Kept by the item, so a request made before the handler exists is not lost.
//      Plain TypeScript, unit-tested on Node (`test/CYLAnimatedItemHoldRelay.test.mjs`). Ran in `ohosTest` on `7dab8bf71`.
// [CN] 通过 `setHoldHandler` 告知 App 自定义 `animationBuilder` 的内容：停住或最后一帧的进度，以及条目静止时的静止进度。由条目持有，
//      因此在处理器注册之前发出的请求不会丢失。纯 TypeScript，在 Node 上做单元测试。已随 `7dab8bf71` 的 `ohosTest` 运行。

export class CYLAnimatedItemHoldRelay {
  private handler?: (progress: number) => void;
  /** [EN] The resting progress last seen, also while the item plays. [CN] 最近一次见到的静止进度，播放期间也会记录。 */
  private resting: number = 0;

  /**
   * [EN] The own view registers: it gets the outstanding hold at once, else the resting progress `value` when the item rests on it (`rests`).
   * [CN] 自定义视图注册：立即得到尚未结束的停住，否则在条目静止（`rests`）时得到静止进度 `value`。
   */
  register(handler: (progress: number) => void, held: number | undefined, value: number, rests: boolean): void {
    this.handler = handler;
    this.resting = value;
    const first: number | undefined = held ?? (rests ? value : undefined);
    if (first !== undefined) {
      handler(first);
    }
  }

  /** [EN] A stop or last frame. [CN] 停住或最后一帧。 */
  hold(progress: number): void {
    this.handler?.(progress);
  }

  /**
   * [EN] The item's playback changed: an item at rest sends a new resting progress, and the same one when `asked` (a deselection, or the
   *      item takes over its player). A value changed while the item plays is only remembered, as iOS.
   * [CN] 条目的播放设置发生变化：静止的条目发送新的静止进度；`asked`（取消选中，或条目接管播放器）时相同的值也发送。播放期间改变的值只被记录，与 iOS 一致。
   */
  follow(value: number, rests: boolean, asked: boolean): void {
    const changed: boolean = value !== this.resting;
    this.resting = value;
    if (rests && (asked || changed)) {
      this.handler?.(value);
    }
  }
}
