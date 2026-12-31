/**
 * [EN] When scrolling may hide or minimize the bar, and what brings it back. Pure logic, unit tested with Node (test/CYLScrollHide.test.mjs). Internal: not
 *      exported from Index.ets.
 * [CN] 滚动何时可以隐藏或缩小 TabBar，以及什么会使它恢复。纯逻辑，用 Node 做单元测试（test/CYLScrollHide.test.mjs）。内部使用：不从 Index.ets 导出。
 */

/** [EN] In vp: how much a page can still scroll, at least, after the bar is hidden. [CN] 单位 vp：隐藏 TabBar 后页面至少还能滚动的距离。 */
const CYLScrollHideMargin: number = 16;
/** [EN] In vp: how far a finger moves back over the pages to bring the bar back. [CN] 单位 vp：手指在页面上往回移动多远会使 TabBar 恢复。 */
const CYLDragBackDistance: number = 24;
/** [EN] In vp: a finger that moved this far has a direction. [CN] 单位 vp：手指移动这么远之后才有方向。 */
const CYLFingerStep: number = 4;
/** [EN] In ms: reports this far apart belong to two scrolls. [CN] 单位 ms：相隔这么久的两次报告属于两次滚动。 */
const CYLScrollPause: number = 600;
/** [EN] In vp: farther than a page corrects its position by itself. [CN] 单位 vp：比页面自行修正位置的距离更远。 */
const CYLAgainstFinger: number = 300;

/**
 * [EN] The page can scroll back by at least this much; `delta` is positive the way that hides the bar (down, or up with `OnScrollUp`). The controller only gets the distance of each scroll
 *      (`cyl_reportScroll`), not the position, so it starts at 0 for a tab and at each restore of the bar (`cylRestoreFromScroll`), and never goes below 0. A finger that pulls a page past its end counts as scrolling; the way back of the rubber band does not (`CYLScrollFinger`).
 * [CN] 页面至少还能往回滚动这么多；`delta` 以隐藏 TabBar 的方向为正（向下；`OnScrollUp` 时为向上）。控制器只收到每次滚动的距离（`cyl_reportScroll`），收不到位置，因此每个 Tab 从 0 开始，每次恢复 TabBar（`cylRestoreFromScroll`）时也从 0 开始，且不小于 0。
 *      手指把页面拉过末尾也算作滚动，其回弹不算（`CYLScrollFinger`）。
 */
export function cylScrollLowerBound(bound: number, delta: number): number {
  return Math.max(0, bound + delta);
}

/**
 * [EN] Whether scrolling may hide the bar. Without it the page is `gain` vp higher, so it can scroll that much less: a page only a little longer than its visible area would
 *      have nothing left to scroll, and no scroll could bring the bar back.
 * [CN] 滚动是否可以隐藏 TabBar。TabBar 隐藏后页面会高出 `gain` vp，可滚动的距离也减少这么多：只比可见区域稍长的页面将没有内容可滚动，任何滚动都无法使 TabBar 恢复。
 */
export function cylScrollMayHide(bound: number, gain: number): boolean {
  return bound > gain + CYLScrollHideMargin;
}

/**
 * [EN] Whether a finger that moved by `x` and `y` vp over the pages (right and down are positive) brings the bar back: it moved more up or down than sideways, and the way that
 *      scrolls back, down where scrolling down hides the bar, up where scrolling up does. The page does not have to scroll.
 * [CN] 手指在页面上移动了 `x`、`y` vp（向右、向下为正）时是否使 TabBar 恢复：竖向移动多于横向，且朝往回滚动的方向，即向下滚动隐藏时为向下，向上滚动隐藏时为向上。
 *      页面不必发生滚动。
 */
export function cylDragShowsBar(x: number, y: number, hidesOnScrollDown: boolean): boolean {
  return Math.abs(y) > Math.abs(x) && (hidesOnScrollDown ? y : -y) > CYLDragBackDistance;
}

/**
 * [EN] Which scroll reports come from the user. A page also moves by itself: its rubber band springs back at both edges, and a page that is higher without the bar corrects its position at
 *      its end. Both run against the finger, or against its last movement while the page glides on, and would show and hide the bar in turn. Without a finger (a mouse wheel, a scroll by code)
 *      every report counts, and so does a page that goes far against a finger that is down: that finger is on a scroll bar or a letter index.
 * [CN] 哪些滚动报告来自用户。页面也会自行移动：两端的回弹，以及 TabBar 隐藏后页面变高时在末尾修正位置。两者都与手指的方向相反（页面惯性滑行时，与手指最后的移动方向相反），会使 TabBar 反复显示与隐藏。
 *      没有手指时（鼠标滚轮、代码滚动），所有报告都算数；手指按下时页面朝相反方向移动很远也算数：此时手指在滚动条或字母索引上。
 */
export class CYLScrollFinger {
  /** [EN] 1: the finger scrolls the page down, -1: up, 0: unknown. [CN] 1 表示手指使页面向下滚动，-1 表示向上，0 表示未知。 */
  private way: number = 0;
  private x: number = 0;
  private y: number = 0;
  private down: boolean = false;
  private held: boolean = false;
  private last: number = 0;
  /** [EN] How far (vp) the page went against the finger without a report that goes its way. [CN] 页面与手指方向相反、其间没有同向报告时移动的距离（vp）。 */
  private against: number = 0;

  /** [EN] A finger comes down on the pages (vp): a new scroll starts. [CN] 手指按在页面上（vp）：新的滚动开始。 */
  start(x: number, y: number): void {
    this.way = 0;
    this.x = x;
    this.y = y;
    this.down = true;
    this.held = false;
    this.against = 0;
  }

  /** [EN] The finger is now at this point (vp). [CN] 手指现在位于此点（vp）。 */
  move(x: number, y: number): void {
    const dx = x - this.x;
    const dy = y - this.y;
    if (Math.max(Math.abs(dx), Math.abs(dy)) < CYLFingerStep) {
      return;
    }
    this.way = Math.abs(dy) <= Math.abs(dx) ? 0 : (dy < 0 ? 1 : -1);
    this.x = x;
    this.y = y;
  }

  /** [EN] The finger lifts at the time `now` (ms); the page may glide on. [CN] 手指在时间 `now`（毫秒）抬起；页面可能继续惯性滑行。 */
  end(now: number): void {
    this.down = false;
    this.last = now;
  }

  /** [EN] The bar was brought back: the scroll that is running does not hide it again. [CN] TabBar 已恢复：正在进行的滚动不会再次隐藏它。 */
  hold(): void {
    this.held = true;
  }

  /** [EN] A report of `delta` vp at the time `now` (ms): whether it goes the way of the finger. [CN] 在时间 `now`（毫秒）报告滚动 `delta` vp：是否与手指方向一致。 */
  report(delta: number, now: number): boolean {
    if (!this.down && now - this.last >= CYLScrollPause) {
      this.way = 0;
      this.held = false;
    }
    this.last = now;
    const agrees = this.way === 0 || delta * this.way > 0;
    this.against = agrees ? 0 : this.against + Math.abs(delta);
    return agrees || (this.down && this.against > CYLAgainstFinger);
  }

  /** [EN] Whether the running scroll may hide the bar: not after `hold()`. [CN] 正在进行的滚动是否可以隐藏 TabBar：`hold()` 之后不可以。 */
  mayHide(): boolean {
    return !this.held;
  }
}
