'use strict';

// [EN] How long a touch must be held before WeChat answers it with its own native longpress and no tap (about 350 ms, taken 10 ms early), how long
//      the recovery waits for that tap, and how long a real tap that comes after the recovery stays a no-op. [CN] 触摸要按住多久，微信才会以自己的原生 longpress 回应且不再发出 tap（约 350 ms，提前 10 ms 取值）；
//      补回等待该 tap 的时长；补回之后才到来的真实 tap 保持空操作的时长。
const HOLD_MS = 340;
const WAIT_MS = 60;
const NOOP_MS = 500;

/**
 * [EN] The recovery of a tap WeChat swallowed, one mechanism for the bar's slots and the card's rows, veil and Close button. A host that binds
 *      `bind:longpress` on an ancestor makes WeChat fire its own longpress at about 350 ms and send no `tap` after it, for every view under it. When a
 *      touch ends unmoved after at least 340 ms, with no long press of its own past that point (`exceed`) and no tap since its start, the recovery waits 60 ms
 *      for the tap and, if none came, calls `onTap(key)` once; a real tap that comes later, within 500 ms, is a no-op (`tap()` answers true).
 *      `isActive()` says whether anything may act (not when the owner is gone).
 * [CN] 被微信吞掉的 tap 的补回：TabBar 的槽位与卡片的行、遮罩与 Close 按钮共用的同一机制。宿主在祖先节点上绑定 `bind:longpress` 时，微信在约 350 ms 触发自己的 longpress 且之后不发出 `tap`，
 *      其下每个视图都是如此。触摸未移动、按住至少 340 ms 后结束，此后自身没有长按（`exceed`），且自开始以来没有 tap 时，补回等待 60 ms，
 *      仍没有 tap 就调用一次 `onTap(key)`；500 ms 内随后才到的真实 tap 是空操作（`tap()` 返回 true）。`isActive()` 说明现在是否允许动作（所有者已不存在时不允许）。
 */
class CylTapRecovery {
  constructor(onTap, isActive) {
    this.onTap = onTap;
    this.isActive = isActive || (() => true);
    this.holdTimer = null;
    this.waitTimer = null;
    this.noopTimer = null;
    this.pending = null;
    this.key = undefined;
    this.moved = false;
    this.reached = false;
    this.exceeded = false;
    this.tapSeen = false;
    this.noop = false;
  }

  /** [EN] A touch starts on `key`: a recovery still waiting acts first; the state of the new touch begins. [CN] 触摸在 `key` 上开始：仍在等待的补回先执行；新触摸的状态开始。 */
  begin(key) {
    this.run();
    clearTimeout(this.holdTimer);
    clearTimeout(this.noopTimer);
    this.noop = false;
    this.key = key;
    this.moved = false;
    this.reached = false;
    this.exceeded = false;
    this.tapSeen = false;
    this.holdTimer = setTimeout(() => { this.reached = true; }, HOLD_MS);
  }

  /** [EN] The touch passed its owner's own long press: it is no tap any more. [CN] 触摸已超过所有者自己的长按：它不再是点击。 */
  exceed() {
    this.exceeded = true;
  }

  /** [EN] The finger moved: no tap, no recovery. [CN] 手指移动：没有 tap，也没有补回。 */
  move() {
    this.moved = true;
    this.cancelPending();
    clearTimeout(this.holdTimer);
  }

  /** [EN] The touch was cancelled by the system. [CN] 触摸被系统取消。 */
  cancel() {
    clearTimeout(this.holdTimer);
    this.moved = true;
    this.cancelPending();
  }

  /** [EN] The touch ends on `key` (the control the finger lifted from). [CN] 触摸在 `key`（手指抬起的控件）上结束。 */
  end(key) {
    clearTimeout(this.holdTimer);
    const target = key === undefined ? this.key : key;
    if (this.reached && !this.moved && !this.exceeded && !this.tapSeen && target !== undefined) {
      this.pending = { key: target };
      clearTimeout(this.waitTimer);
      this.waitTimer = setTimeout(() => this.run(), WAIT_MS);
    }
    this.reached = false;
  }

  /**
   * [EN] A real tap arrived: the touch needs no recovery. Returns true when the tap follows a recovery that already acted and must do nothing.
   * [CN] 真实的 tap 到了：这次触摸无需补回。若该 tap 紧跟在已执行的补回之后、不应再做任何事，则返回 true。
   */
  tap() {
    this.tapSeen = true;
    this.cancelPending();
    if (this.noop) {
      this.noop = false;
      return true;
    }
    return false;
  }

  /** [EN] Acts as the tap, once. [CN] 补做这次 tap，只一次。 */
  run() {
    const pending = this.pending;
    this.cancelPending();
    if (!pending || !this.isActive()) {
      return;
    }
    this.onTap(pending.key);
    this.noop = true;
    clearTimeout(this.noopTimer);
    this.noopTimer = setTimeout(() => { this.noop = false; }, NOOP_MS);
  }

  /** [EN] Drops the recovery that waits for its tap. [CN] 放弃正在等待 tap 的补回。 */
  cancelPending() {
    if (this.waitTimer) {
      clearTimeout(this.waitTimer);
    }
    this.pending = null;
  }

  /** [EN] Ends everything: timers, the pending recovery, the no-op window. [CN] 结束一切：计时器、等待中的补回、空操作窗口。 */
  abort() {
    [this.holdTimer, this.noopTimer].forEach((timer) => timer && clearTimeout(timer));
    this.cancelPending();
    this.reached = false;
    this.moved = true;
    this.noop = false;
  }
}

module.exports = { CylTapRecovery, HOLD_MS, WAIT_MS, NOOP_MS };
