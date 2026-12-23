// [EN] How an animated item installs its closures in a `CYLAnimatedItemController` and takes them out again. Plain TypeScript,
//      unit-tested on Node (`test/CYLAnimatedItemControllerLink.test.mjs`, with a stub controller). The link keeps the controller
//      the closures were installed on and the closures themselves; `detach` acts on that controller, gives a member the shared
//      empty closure only where the controller still holds this item's closure for it, and resets the readout only where the
//      controller still holds this item's restart closure.
// [CN] 动效条目如何把闭包安装到 `CYLAnimatedItemController` 并再取出。纯 TypeScript，在 Node 上用桩控制器做单元测试
//      （`test/CYLAnimatedItemControllerLink.test.mjs`）。关联对象保存闭包被安装到的控制器以及这些闭包本身；`detach` 作用于该控制器，
//      仅当控制器仍持有本条目对应成员的闭包时才把该成员设为共用的空闭包，并且仅当控制器仍持有本条目的重播闭包时才重置读数。
import { CYLAnimatedItemReadout } from './CYLAnimatedItemReadout';

/** [EN] The empty restart closure of a controller that is not attached. [CN] 未关联控制器的空重播闭包。 */
export function cylControllerNoRestart(): void {
  // [EN] Empty on purpose: a detached member stays callable and does nothing. [CN] 有意为空：分离后的成员仍可调用，且什么也不做。
}

/** [EN] The empty hold closure of a controller that is not attached. [CN] 未关联控制器的空停住闭包。 */
export function cylControllerNoHold(_lastFrame: boolean): void {
  // [EN] Empty on purpose: a detached member stays callable and does nothing. [CN] 有意为空：分离后的成员仍可调用，且什么也不做。
}

/** [EN] The empty pause closure of a controller that is not attached. [CN] 未关联控制器的空暂停闭包。 */
export function cylControllerNoPause(): void {
  // [EN] Empty on purpose: a detached member stays callable and does nothing. [CN] 有意为空：分离后的成员仍可调用，且什么也不做。
}

/** [EN] The empty resume closure of a controller that is not attached. [CN] 未关联控制器的空恢复闭包。 */
export function cylControllerNoResume(): void {
  // [EN] Empty on purpose: a detached member stays callable and does nothing. [CN] 有意为空：分离后的成员仍可调用，且什么也不做。
}

/** [EN] The empty start-countdown closure of a controller that is not attached. [CN] 未关联控制器的空开始倒计时闭包。 */
export function cylControllerNoStartCountdown(_seconds?: number): void {
  // [EN] Empty on purpose: a detached member stays callable and does nothing. [CN] 有意为空：分离后的成员仍可调用，且什么也不做。
}

/** [EN] The empty reset-countdown closure of a controller that is not attached. [CN] 未关联控制器的空重置倒计时闭包。 */
export function cylControllerNoResetCountdown(): void {
  // [EN] Empty on purpose: a detached member stays callable and does nothing. [CN] 有意为空：分离后的成员仍可调用，且什么也不做。
}

/** [EN] The empty refresh-countdown closure of a controller that is not attached. [CN] 未关联控制器的空刷新倒计时闭包。 */
export function cylControllerNoRefreshCountdown(): void {
  // [EN] Empty on purpose: a detached member stays callable and does nothing. [CN] 有意为空：分离后的成员仍可调用，且什么也不做。
}

/** [EN] The members of a controller that an item installs closures in, and its readout. [CN] 条目向其中安装闭包的控制器成员，以及它的读数。 */
export interface CYLAnimatedItemControllerTarget {
  cylRestart: () => void;
  cylHold: (lastFrame: boolean) => void;
  cylPause: () => void;
  cylResume: () => void;
  cylStartCountdown: (seconds?: number) => void;
  cylResetCountdown: () => void;
  cylRefreshCountdown: () => void;
  cylReadout: CYLAnimatedItemReadout;
}

export class CYLAnimatedItemControllerLink {
  private controller?: CYLAnimatedItemControllerTarget;
  private restart?: () => void;
  private hold?: (lastFrame: boolean) => void;
  private pause?: () => void;
  private resume?: () => void;
  private startCountdown?: (seconds?: number) => void;
  private resetCountdown?: () => void;
  private refreshCountdown?: () => void;

  /**
   * [EN] Installs the four playback closures in the controller and keeps the controller and the closures.
   *      Pass the same controller to attachPlayback and attachCountdown: a later attach replaces the kept controller.
   * [CN] 把四个播放闭包安装到控制器，并保存该控制器与这些闭包。
   *      attachPlayback 与 attachCountdown 应传入同一个控制器：后一次 attach 会替换所保存的控制器。
   */
  attachPlayback(controller: CYLAnimatedItemControllerTarget, restart: () => void, hold: (lastFrame: boolean) => void,
    pause: () => void, resume: () => void): void {
    this.controller = controller;
    controller.cylReadout.attachedOnce = true;
    this.restart = restart;
    this.hold = hold;
    this.pause = pause;
    this.resume = resume;
    controller.cylRestart = restart;
    controller.cylHold = hold;
    controller.cylPause = pause;
    controller.cylResume = resume;
  }

  /**
   * [EN] Installs the three countdown closures in the controller and keeps the controller and the closures.
   *      Pass the same controller to attachPlayback and attachCountdown: a later attach replaces the kept controller.
   * [CN] 把三个倒计时闭包安装到控制器，并保存该控制器与这些闭包。
   *      attachPlayback 与 attachCountdown 应传入同一个控制器：后一次 attach 会替换所保存的控制器。
   */
  attachCountdown(controller: CYLAnimatedItemControllerTarget, start: (seconds?: number) => void, reset: () => void,
    refresh: () => void): void {
    this.controller = controller;
    this.startCountdown = start;
    this.resetCountdown = reset;
    this.refreshCountdown = refresh;
    controller.cylStartCountdown = start;
    controller.cylResetCountdown = reset;
    controller.cylRefreshCountdown = refresh;
  }

  /**
   * [EN] Gives each of the seven members of the controller the closures were installed on the empty closure, only where the controller
   *      still holds this item's closure for it; resets the readout only where it still holds this item's restart closure (the check
   *      is made before the restart member is replaced); then forgets the controller and the closures. Without an attach, and after
   *      a detach, it does nothing.
   * [CN] 仅当控制器仍持有本条目对应成员的闭包时，才把闭包所安装的那个控制器的七个成员各设为空闭包；仅当控制器仍持有本条目的重播闭包时才重置读数
   *      （在替换重播成员之前判断）；随后忘记该控制器与这些闭包。没有 attach 时以及 detach 之后，不做任何事。
   */
  detach(): void {
    const controller: CYLAnimatedItemControllerTarget | undefined = this.controller;
    if (!controller) {
      return;
    }
    const ownsReadout: boolean = this.restart !== undefined && controller.cylRestart === this.restart;
    if (ownsReadout) {
      controller.cylRestart = cylControllerNoRestart;
    }
    if (this.hold !== undefined && controller.cylHold === this.hold) {
      controller.cylHold = cylControllerNoHold;
    }
    if (this.pause !== undefined && controller.cylPause === this.pause) {
      controller.cylPause = cylControllerNoPause;
    }
    if (this.resume !== undefined && controller.cylResume === this.resume) {
      controller.cylResume = cylControllerNoResume;
    }
    this.detachCountdown(controller);
    if (ownsReadout) {
      controller.cylReadout.resetAnimation();
      controller.cylReadout.noteCountdown(0, 0);
    }
    this.controller = undefined;
    this.restart = undefined;
    this.hold = undefined;
    this.pause = undefined;
    this.resume = undefined;
    this.startCountdown = undefined;
    this.resetCountdown = undefined;
    this.refreshCountdown = undefined;
  }

  /** [EN] The three countdown members of `detach()`. [CN] `detach()` 中的三个倒计时成员。 */
  private detachCountdown(controller: CYLAnimatedItemControllerTarget): void {
    if (this.startCountdown !== undefined && controller.cylStartCountdown === this.startCountdown) {
      controller.cylStartCountdown = cylControllerNoStartCountdown;
    }
    if (this.resetCountdown !== undefined && controller.cylResetCountdown === this.resetCountdown) {
      controller.cylResetCountdown = cylControllerNoResetCountdown;
    }
    if (this.refreshCountdown !== undefined && controller.cylRefreshCountdown === this.refreshCountdown) {
      controller.cylRefreshCountdown = cylControllerNoRefreshCountdown;
    }
  }
}
