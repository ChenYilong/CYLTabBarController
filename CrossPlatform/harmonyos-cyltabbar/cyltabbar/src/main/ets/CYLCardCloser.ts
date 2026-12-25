/**
 * [EN] The closing of the long-press card without ArkUI: the card fades for 150 ms and is removed, and the chosen row's action
 *      runs one task after its layer is gone (the cover's `onDisappear`), or after `fallback` ms when no layer reports that. The
 *      action runs once, and never after `dispose`.
 * [CN] 长按卡片的关闭流程（不依赖 ArkUI）：卡片淡出 150 ms 后移除，所选行的操作在图层消失（cover 的 `onDisappear`）后的下一个任务执行；
 *      没有图层上报时，`fallback` 毫秒后执行。操作只执行一次，`dispose` 之后不再执行。
 */
export const CYL_CARD_FADE_MS: number = 150;

export class CYLCardCloser {
  private readonly schedule: (task: () => void, delay: number) => number;
  private readonly cancel: (timer: number) => void;
  private fade: number = -1;
  private run: number = -1;
  private action: (() => void) | undefined = undefined;
  private disposed: boolean = false;

  constructor(schedule: (task: () => void, delay: number) => number, cancel: (timer: number) => void) {
    this.schedule = schedule;
    this.cancel = cancel;
  }

  /** [EN] The card is fading out. [CN] 卡片正在淡出。 */
  isFading(): boolean {
    return this.fade >= 0;
  }

  /** [EN] What runs once the card being closed is gone. [CN] 正在关闭的卡片消失后要执行的操作。 */
  setAction(action: () => void): void {
    this.action = action;
  }

  /** [EN] Starts the fade; `remove` takes the card away after it. False while one already runs. [CN] 开始淡出；结束后由 `remove` 移除卡片。淡出进行中时返回 false。 */
  close(remove: () => void, fallback: number): boolean {
    if (this.disposed || this.isFading()) {
      return false;
    }
    this.fade = this.schedule(() => {
      this.fade = -1;
      remove();
      if (this.action !== undefined) {
        this.run = this.schedule(() => this.runAction(), fallback);
      }
    }, CYL_CARD_FADE_MS);
    return true;
  }

  /** [EN] The layer is gone, after a close or because the page left. [CN] 图层已消失（关闭之后，或页面离开）。 */
  layerGone(): void {
    if (this.disposed || this.isFading() || this.action === undefined) {
      return;
    }
    this.cancel(this.run);
    this.run = this.schedule(() => this.runAction(), 0);
  }

  /** [EN] The controller disappears: nothing runs any more. [CN] 控制器消失：不再执行任何操作。 */
  dispose(): void {
    this.disposed = true;
    this.cancel(this.fade);
    this.cancel(this.run);
    this.fade = -1;
    this.action = undefined;
  }

  private runAction(): void {
    const action = this.action;
    this.action = undefined;
    if (!this.disposed) {
      action?.();
    }
  }
}
