'use strict';

// [EN] How long a touch must be held before WeChat answers it with its own native longpress and no tap (about 350 ms, taken 10 ms early), how long
//      the recovery waits for that tap, and how long a real tap that comes after the recovery stays a no-op. [CN] 触摸要按住多久，微信才会以自己的原生 longpress 回应且不再发出 tap（约 350 ms，提前 10 ms 取值）；
//      补回等待该 tap 的时长；补回之后才到来的真实 tap 保持空操作的时长。
const HOLD_MS = 340;
const WAIT_MS = 60;
const NOOP_MS = 500;

// [EN] Only a timer that is set is cleared (a detach must not call clearTimeout for nothing). [CN] 只清除已设置的计时器（detached 时不对空值调用 clearTimeout）。
const clear = (timer) => { if (timer) { clearTimeout(timer); } };

// [EN] The identifier of the finger a touch event is about (the first of `changedTouches`, else of `touches`), undefined when the event has none. [CN] 触摸事件所说的那根手指的标识（`changedTouches` 的第一项，否则 `touches` 的第一项），事件没有时为 undefined。
const touchId = (event) => {
  const touch = event && ((event.changedTouches && event.changedTouches[0]) || (event.touches && event.touches[0]));
  return touch ? touch.identifier : undefined;
};

/**
 * [EN] The recovery of a tap WeChat swallowed, one mechanism for the bar's slots and the card's rows, veil and Close button. A host that binds
 *      `bind:longpress` on an ancestor makes WeChat fire its own longpress at about 350 ms and send no `tap` after it, for every view under it. When a
 *      touch ends unmoved after at least 340 ms, with no long press of its own past that point (`exceed`) and no tap since its start, the recovery waits 60 ms
 *      for the tap and, if none came, calls `onTap(key)` once; a real tap that comes later, within 500 ms, is a no-op (`tap()` answers true).
 *      `isActive()` says whether anything may act (not when the owner is gone). One recovery holds the state of one touch (the last one that began): a second
 *      finger on the same owner replaces the first, and only the last finger that landed counts, by its identifier: the lift of another finger acts for nothing
 *      (a caller without identifiers gets the old behaviour).
 * [CN] 被微信吞掉的 tap 的补回：TabBar 的槽位与卡片的行、遮罩与 Close 按钮共用的同一机制。宿主在祖先节点上绑定 `bind:longpress` 时，微信在约 350 ms 触发自己的 longpress 且之后不发出 `tap`，
 *      其下每个视图都是如此。触摸未移动、按住至少 340 ms 后结束，此后自身没有长按（`exceed`），且自开始以来没有 tap 时，补回等待 60 ms，
 *      仍没有 tap 就调用一次 `onTap(key)`；500 ms 内随后才到的真实 tap 是空操作（`tap()` 返回 true）。`isActive()` 说明现在是否允许动作（所有者已不存在时不允许）。
 *      一个补回对象只保存一次触摸（最近开始的那次）的状态：同一所有者上的第二根手指会取代第一根，只有最后落下的那根手指按其标识计数：其他手指的抬起不触发任何动作
 *      （调用者不提供标识时保持原有行为）。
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
    // [EN] The identifier of the finger that began the touch (undefined when the caller has none). [CN] 开始这次触摸的手指的标识（调用者没有标识时为 undefined）。
    this.id = undefined;
    this.moved = false;
    this.reached = false;
    this.exceeded = false;
    this.tapSeen = false;
    // [EN] The window after a recovery acted: `{ key }` of the control that was recovered, else null. [CN] 补回动作之后的窗口：被补回控件的 `{ key }`，否则为 null。
    this.noop = null;
    // [EN] The window was kept by the touch that is going on, for the late tap of the touch before. [CN] 窗口由正在进行的触摸保留，用于前一次触摸迟到的 tap。
    this.kept = false;
  }

  /**
   * [EN] A touch starts on `key`: a recovery still waiting acts first, and the window it opens stays (the real tap of the touch before may still come); the state of
   *      the new touch begins even when that handler throws. A window that no recovery opened just now ends: the new touch is another tap.
   * [CN] 触摸在 `key` 上开始：仍在等待的补回先执行，它开启的窗口保留（前一次触摸的真实 tap 仍可能到来）；即使该处理函数抛出异常，新触摸的状态也会开始。
   *      并非刚刚由补回开启的窗口则结束：新的触摸是另一次点击。
   */
  begin(key, id) {
    const acts = Boolean(this.pending) && this.isActive();
    try {
      this.run();
    } finally {
      this.start(key, acts, id);
    }
  }

  /** [EN] The state of a new touch on `key`; `keepWindow` keeps the no-op window. [CN] `key` 上新触摸的状态；`keepWindow` 保留空操作窗口。 */
  start(key, keepWindow, id) {
    clear(this.holdTimer);
    if (!keepWindow) {
      clear(this.noopTimer);
      this.noop = null;
    }
    this.kept = Boolean(keepWindow && this.noop);
    this.key = key;
    this.id = id;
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
    clear(this.holdTimer);
  }

  /** [EN] The touch was cancelled by the system. [CN] 触摸被系统取消。 */
  cancel() {
    clear(this.holdTimer);
    this.moved = true;
    this.cancelPending();
  }

  /** [EN] The touch ends on `key` (the control the finger lifted from); the lift of a finger other than the one that began the touch is ignored. [CN] 触摸在 `key`（手指抬起的控件）上结束；不是开始这次触摸的那根手指的抬起会被忽略。 */
  end(key, id) {
    if (id !== undefined && this.id !== undefined && id !== this.id) {
      return;
    }
    clear(this.holdTimer);
    // [EN] A kept window is for the late tap of the touch before, which comes while this touch goes on; a tap after this touch ended is its own. [CN] 保留的窗口只用于前一次触摸迟到的 tap，它在本次触摸进行期间到来；本次触摸结束之后的 tap 是它自己的。
    if (this.kept) {
      this.kept = false;
      clear(this.noopTimer);
      this.noop = null;
    }
    const target = key === undefined ? this.key : key;
    if (this.reached && !this.moved && !this.exceeded && !this.tapSeen && target !== undefined) {
      this.pending = { key: target };
      clear(this.waitTimer);
      this.waitTimer = setTimeout(() => this.run(), WAIT_MS);
    }
    this.reached = false;
  }

  /**
   * [EN] A real tap arrived on `key`: the touch needs no recovery. Returns true when the tap follows a recovery of the same control that already acted, once, and must
   *      do nothing; that tap belongs to the touch before, so it does not count as the tap of the touch that began since. A tap with no key (undefined) matches any control.
   * [CN] 在 `key` 上到了真实的 tap：这次触摸无需补回。若该 tap 紧跟在同一控件已执行的补回之后，则返回 true（只一次），此时它不做任何事；该 tap 属于之前的触摸，
   *      因此不算作其后开始的触摸的 tap。没有 key（undefined）的 tap 匹配任何控件。
   */
  tap(key) {
    const window = this.noop;
    if (window && (key === undefined || window.key === undefined || window.key === key)) {
      this.noop = null;
      clear(this.noopTimer);
      return true;
    }
    this.tapSeen = true;
    this.cancelPending();
    return false;
  }

  /** [EN] Acts as the tap, once; the no-op window is set before the handler runs, so a handler that throws leaves it. [CN] 补做这次 tap，只一次；空操作窗口在处理函数运行之前设置，因此处理函数抛出异常时窗口仍在。 */
  run() {
    const pending = this.pending;
    this.cancelPending();
    if (!pending || !this.isActive()) {
      return;
    }
    this.noop = { key: pending.key };
    clear(this.noopTimer);
    this.noopTimer = setTimeout(() => { this.noop = null; }, NOOP_MS);
    this.onTap(pending.key);
  }

  /** [EN] Drops the recovery that waits for its tap. [CN] 放弃正在等待 tap 的补回。 */
  cancelPending() {
    if (this.waitTimer) {
      clear(this.waitTimer);
    }
    this.pending = null;
  }

  /**
   * [EN] Ends the touch: its hold, the pending recovery. The no-op window stays: a recovered tap makes the app switch pages, and the route change that follows must not
   *      let the real tap that is still to come act a second time.
   * [CN] 结束这次触摸：其按住计时与等待中的补回。空操作窗口保留：补回的 tap 会让 App 切换页面，随后的路由变化不能让仍会到来的真实 tap 再动作一次。
   */
  abort() {
    clear(this.holdTimer);
    this.cancelPending();
    this.reached = false;
    this.moved = true;
  }

  /** [EN] The owner is gone: the touch, the pending recovery and the no-op window end, no timer is left. [CN] 所有者已消失：触摸、等待中的补回与空操作窗口都结束，不留任何计时器。 */
  dispose() {
    this.abort();
    clear(this.noopTimer);
    this.noop = null;
  }
}

module.exports = { CylTapRecovery, HOLD_MS, WAIT_MS, NOOP_MS, touchId };
