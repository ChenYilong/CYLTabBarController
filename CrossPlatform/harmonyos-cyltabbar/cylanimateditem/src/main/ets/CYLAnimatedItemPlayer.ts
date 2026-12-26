/**
 * [EN] The engine-free side of an animation (pure, unit tested with Node: test/CYLAnimatedItemPlayer.test.mjs):
 *      - `CYLAnimatedItemPlayer`: the live handle of one engine view (play from the start, stop at a progress, speed,
 *        loop, the end of a pass). Each engine (GIF and SVGA here; Lottie, PAG and Rive in the modules
 *        cylanimateditem_lottie, cylanimateditem_pag and cylanimateditem_rive) subclasses it; an engine that cannot do
 *        something says so (`supportsSpeed`, `supportsLoops`, `supportsProgress`) and treats the call as a no-op.
 *      - `CYLAnimatedItemTimedPlayer`: a player that drives its own progress on a timer, for engines with no speed or
 *        no player of their own (PAG on HarmonyOS, GIF frames, SVGA frames).
 *      - `CYLAnimatedItemPlaybackDriver`: how an item plays by default, the same on every engine (iOS and Android
 *        `CYLAnimatedItemView`): selected, it plays once from the start; unselected, it rests at progress 0; a restart
 *        plays again; speed and loop apply at once. A host that drives the player itself (CollectionViewClassifyMenu's
 *        tags: resting progress, Play all) turns it off (`drivesPlayback` false) and gets the player.
 *      Moved from CollectionViewClassifyMenu's example (`CYLAnimationPlayer`, `CYLTimedPlayer`) and the play rules of
 *      cyltabbar's `CYLLottieIcon` / `CYLSVGAView`.
 * [CN] 动画中与引擎无关的部分（纯逻辑，用 Node 做单元测试：test/CYLAnimatedItemPlayer.test.mjs）：
 *      - `CYLAnimatedItemPlayer`：一个引擎视图的实时句柄（从头播放、停在某进度、速度、循环、一遍播放结束）。每个引擎（这里的 GIF 与
 *        SVGA；模块 cylanimateditem_lottie、cylanimateditem_pag、cylanimateditem_rive 中的 Lottie、PAG、Rive）继承它；引擎做不到的事
 *        通过 `supportsSpeed`、`supportsLoops`、`supportsProgress` 说明，并把调用当作空操作。
 *      - `CYLAnimatedItemTimedPlayer`：用定时器自行推进进度的播放器，供没有速度或没有自己播放器的引擎使用（鸿蒙上的 PAG、GIF 帧、SVGA 帧）。
 *      - `CYLAnimatedItemPlaybackDriver`：条目默认的播放方式，所有引擎相同（与 iOS、Android 的 `CYLAnimatedItemView` 一致）：选中时从头播放
 *        一次；未选中时停在进度 0；重播时再次播放；速度与循环立即生效。自行驱动播放器的宿主（CollectionViewClassifyMenu 的标签：静止进度、
 *        全部播放）关闭它（`drivesPlayback` 为 false）并获得播放器。
 *      从 CollectionViewClassifyMenu 示例（`CYLAnimationPlayer`、`CYLTimedPlayer`）以及 cyltabbar 的 `CYLLottieIcon` / `CYLSVGAView` 的
 *      播放规则迁移而来。
 */
import { CYLAnimatedItemSource } from './CYLAnimatedItemSource';

/**
 * [EN] The live player of one engine view. The base class plays nothing.
 * [CN] 一个引擎视图的实时播放器。基类不播放任何内容。
 */
export class CYLAnimatedItemPlayer {
  /** [EN] "Lottie", "PAG", "Rive", "SVGA", "GIF" or an app's type. [CN] 类型。 */
  readonly type: string;
  readonly source: CYLAnimatedItemSource;
  /**
   * [EN] Called when a play-once pass (`loops` off) reaches its end; an engine that cannot tell never calls it.
   * [CN] 只播放一次（`loops` 关闭）的一遍播放到结尾时调用；无法判断结束的引擎从不调用。
   */
  onEnded?: () => void;
  protected speedValue: number = 1;
  protected loopsValue: boolean = false;
  private pausedValue: boolean = false;

  constructor(type: string, source: CYLAnimatedItemSource) {
    this.type = type;
    this.source = source;
  }

  get supportsSpeed(): boolean {
    return true;
  }

  get supportsLoops(): boolean {
    return true;
  }

  get supportsProgress(): boolean {
    return true;
  }

  get speed(): number {
    return this.speedValue;
  }

  /** [EN] Applied at once, also while playing (0 or less: 1). [CN] 立即生效，播放中也一样（0 或更小为 1）。 */
  set speed(value: number) {
    this.speedValue = value > 0 ? value : 1;
    this.applySpeed();
  }

  /**
   * [EN] Holds the current frame without changing `speed` (an item paused by scrolling).
   * [CN] 保持当前帧且不改变 `speed`（条目因滚动而暂停）。
   */
  get paused(): boolean {
    return this.pausedValue;
  }

  set paused(value: boolean) {
    if (value !== this.pausedValue) {
      this.pausedValue = value;
      this.applySpeed();
    }
  }

  /** [EN] The rate an engine plays at now: 0 while paused, else `speed`. [CN] 引擎当前的播放速率：暂停时为 0，否则为 `speed`。 */
  protected get playbackRate(): number {
    return this.pausedValue ? 0 : this.speedValue;
  }

  get loops(): boolean {
    return this.loopsValue;
  }

  /** [EN] Applied at once: turning it off lets the pass in progress finish. [CN] 立即生效：关闭时当前这一遍播放完。 */
  set loops(value: boolean) {
    this.loopsValue = value;
    this.applyLoops();
  }

  get isPlaying(): boolean {
    return false;
  }

  /** [EN] The progress (0...1), or undefined when the engine has none. [CN] 进度（0...1），引擎没有进度时为 undefined。 */
  get progress(): number | undefined {
    return undefined;
  }

  /**
   * [EN] Whether `applyColors` recolors the animation (false here; Lottie and Rive implement it).
   * [CN] `applyColors` 能否为动画改色（此处为 false；Lottie 与 Rive 实现了它）。
   */
  get supportsColors(): boolean {
    return false;
  }

  /**
   * [EN] Recolors the animation: keypath (Lottie, lottie-ios names) or view model property (Rive) → color ("#RRGGBB" or
   *      "#AARRGGBB"), for example a dark-mode color set; undefined restores the file's own colors. A no-op where
   *      `supportsColors` is false.
   * [CN] 为动画改色：keypath（Lottie，lottie-ios 名称）或视图模型属性（Rive）→ 颜色（"#RRGGBB" 或 "#AARRGGBB"），例如深色模式的颜色表；
   *      undefined 恢复文件自身的颜色。`supportsColors` 为 false 时为空操作。
   */
  applyColors(colors: Map<string, string> | undefined): void {
    // Intentionally empty: the base player has no colors to change; engine players that support colors override it.
  }

  /** [EN] Plays from progress 0. [CN] 从进度 0 播放。 */
  play(): void {
    // Intentionally empty: the base player has nothing to play; engine players override it.
  }

  /** [EN] Stops at `progress` (0...1; 1 is the last frame). [CN] 停在 `progress`（0...1；1 为最后一帧）。 */
  stopAtProgress(progress: number): void {
    // Intentionally empty: the base player has no frames to stop at; engine players override it.
  }

  /** [EN] Releases the engine's resources. [CN] 释放引擎资源。 */
  destroy(): void {
    this.onEnded = undefined;
  }

  /** [EN] For subclasses: a play-once pass ended. [CN] 供子类调用：只播放一次的一遍播放结束。 */
  protected didEnd(): void {
    if (!this.loopsValue) {
      this.onEnded?.();
    }
  }

  protected applySpeed(): void {
    // Intentionally empty: the base player has no engine to forward the speed to; engine players override it.
  }

  protected applyLoops(): void {
    // Intentionally empty: the base player has no engine to forward the loop setting to; engine players override it.
  }
}

/**
 * [EN] The clock of a timed player (`setInterval` and `Date.now` by default; tests pass their own).
 * [CN] 定时播放器的时钟（默认 `setInterval` 与 `Date.now`；测试传入自己的时钟）。
 */
export interface CYLAnimatedItemClock {
  now(): number;
  start(tick: () => void, intervalMs: number): number;
  stop(timer: number): void;
}

export const CYL_ANIMATED_ITEM_SYSTEM_CLOCK: CYLAnimatedItemClock = {
  now: (): number => Date.now(),
  start: (tick: () => void, intervalMs: number): number => setInterval(tick, intervalMs),
  stop: (timer: number): void => clearInterval(timer)
};

/** [EN] About 60 frames per second. [CN] 约每秒 60 帧。 */
const CYL_TICK_MS: number = 16;

/**
 * [EN] A player that advances its own progress on a timer: speed, loop and progress for any engine. Subclasses give
 *      `durationMs` (one pass at speed 1) and draw `progressValue` in `render()`.
 * [CN] 用定时器自行推进进度的播放器：为任何引擎提供速度、循环与进度。子类提供 `durationMs`（速度 1 时一遍的时长）并在 `render()` 中
 *      绘制 `progressValue`。
 */
export class CYLAnimatedItemTimedPlayer extends CYLAnimatedItemPlayer {
  clock: CYLAnimatedItemClock = CYL_ANIMATED_ITEM_SYSTEM_CLOCK;
  protected progressValue: number = 0;
  private timer: number = -1;
  private lastTick: number = 0;

  get isPlaying(): boolean {
    return this.timer >= 0;
  }

  get progress(): number | undefined {
    return this.progressValue;
  }

  /** [EN] One pass at speed 1, in milliseconds (0: nothing to play). [CN] 速度 1 时一遍的毫秒数（0 表示无可播放）。 */
  protected get durationMs(): number {
    return 0;
  }

  /** [EN] Shows `progressValue`. [CN] 显示 `progressValue`。 */
  protected render(): void {
    // Intentionally empty: the base player draws nothing; timed players override it to show `progressValue`.
  }

  play(): void {
    this.stopTimer();
    this.progressValue = 0;
    this.render();
    if (this.durationMs <= 0) {
      return;
    }
    this.lastTick = this.clock.now();
    this.timer = this.clock.start(() => this.tick(), CYL_TICK_MS);
  }

  stopAtProgress(progress: number): void {
    this.stopTimer();
    this.progressValue = Math.min(1, Math.max(0, progress));
    this.render();
  }

  destroy(): void {
    this.stopTimer();
    super.destroy();
  }

  /** [EN] One timer tick (public for tests). [CN] 一次定时器回调（为测试而公开）。 */
  tick(): void {
    const now = this.clock.now();
    const elapsed = now - this.lastTick;
    this.lastTick = now;
    if (this.playbackRate === 0) {
      // [EN] Paused is not stopped: the timer stays (`isPlaying` is true) and the frame is held, so there is nothing to draw;
      //      `lastTick` moves on, so the pass continues from this frame when the pause ends.
      // [CN] 暂停不是停止：定时器保留（`isPlaying` 为 true），画面保持不变，因此无需绘制；`lastTick` 继续前进，暂停结束后从当前帧继续。
      return;
    }
    let p = this.progressValue + elapsed * this.playbackRate / this.durationMs;
    let ended = false;
    if (p >= 1) {
      if (this.loopsValue) {
        p = p % 1;
      } else {
        p = 1;
        this.stopTimer();
        ended = true;
      }
    }
    this.progressValue = p;
    this.render();
    if (ended) {
      this.didEnd();
    }
  }

  private stopTimer(): void {
    if (this.timer >= 0) {
      this.clock.stop(this.timer);
      this.timer = -1;
    }
  }
}

/**
 * [EN] What the driver reads: the item's selection and playback. [CN] 驱动读取的内容：条目的选中状态与播放设置。
 */
export interface CYLAnimatedItemPlayback {
  selected: boolean;
  speed: number;
  loops: boolean;
  restartToken: number;
  /**
   * [EN] true: a selected item rests on the last frame (progress 1) instead of playing (iOS showsLastFrameWhenSelected); a restart still plays. Absent = false.
   * [CN] true：选中的条目停在最后一帧（进度 1）而不是播放（iOS showsLastFrameWhenSelected）；重播仍会播放。缺省为 false。
   */
  showsLastFrameWhenSelected?: boolean;
  /**
   * [EN] Checked on the Mate 70 Pro emulator (2026-12-19, entry ParityBatch1 page). Where an unselected item rests (0...1, iOS / Android `animationRestingProgress`). Absent = 0.
   * [CN] 已在 Mate 70 Pro 模拟器验证（2026-12-19，entry 的 ParityBatch1 页面）。未选中条目停留的进度（0...1，对应 iOS / Android `animationRestingProgress`）。缺省为 0。
   */
  restingProgress?: number;
  /**
   * [EN] Built and checked on the x86_64 emulator (`ParityBatch5.test`, a Lottie item; the clamp of NaN and Infinity is checked by the Node test only). A change of `holdToken` stops the player at
   *      `holdProgress` (the driver passes it through `cylAnimatedItemClampProgress`: 0...1, NaN gives 0): `cylAnimatedItemHoldProgress` gives the raw
   *      value (the resting progress for `stopAnimation()`, 1 for `showAnimationLastFrame()`). Absent or 0: no stop or last-frame is outstanding. A restart in the same update wins.
   * [CN] 已编译并在 x86_64 模拟器上验证（`ParityBatch5.test`，Lottie 条目；NaN 与 Infinity 的限制只由 Node 测试验证）。`holdToken` 变化时播放器停在 `holdProgress`（驱动用 `cylAnimatedItemClampProgress` 处理：0...1，NaN 得 0）：
   *      `cylAnimatedItemHoldProgress` 给出原始值（`stopAnimation()` 为静止进度，`showAnimationLastFrame()` 为 1）。缺省或 0 表示没有未结束的停住或最后一帧。同一次更新中的重播优先。
   */
  holdToken?: number;
  holdProgress?: number;
}

/**
 * [EN] Where a hold stops the player, as iOS: `showAnimationLastFrame()` on progress 1, `stopAnimation()` on the resting
 *      progress (`animationRestingProgress`). The value is RAW: the playback driver passes it through `cylAnimatedItemClampProgress`
 *      (0...1, NaN gives 0) on the hold path and on the resting path. Built and checked on the x86_64 emulator (`ParityBatch5.test`): the
 *      resting progress 0 and 0.5; the clamp of NaN and Infinity is checked by the Node test only.
 * [CN] 停住时播放器停在哪里，与 iOS 一致：`showAnimationLastFrame()` 停在进度 1，`stopAnimation()` 停在静止进度
 *      （`animationRestingProgress`）。返回值是原始值：播放驱动用 `cylAnimatedItemClampProgress`（0...1，NaN 得 0）处理它，停住路径与静止路径都用它。
 *      已编译并在 x86_64 模拟器上验证（`ParityBatch5.test`）：静止进度 0 和 0.5；NaN 与 Infinity 的限制只由 Node 测试验证。
 */
export function cylAnimatedItemHoldProgress(lastFrame: boolean, restingProgress: number): number {
  return lastFrame ? 1 : restingProgress;
}

/**
 * [EN] The NaN-safe clamp the playback driver applies to a progress that stops a player, on the hold path and on the resting path (the item view
 *      uses this helper; the timed player's `stopAtProgress` in this file and the Lottie player (`CYLAnimatedItemLottie.ets`) clamp to 0..1 themselves without handling NaN; the Rive player has no progress: every value rests the icon): NaN gives 0, otherwise `min(1, max(0, value))` (+Infinity gives 1,
 *      -Infinity gives 0, as iOS `min(1, max(0, newValue))`). Not exported by the package index.
 * [CN] 播放驱动对停住播放器的进度使用的、能处理 NaN 的限制，用于停住路径与静止路径（条目视图使用这个辅助函数；本文件中定时播放器的 `stopAtProgress` 与 Lottie 播放器（`CYLAnimatedItemLottie.ets`）各自限制到 0..1，但不处理 NaN；Rive 播放器没有进度：任何值都让图标回到静止状态）：NaN 得 0，
 *      其余为 `min(1, max(0, value))`（+Infinity 得 1，-Infinity 得 0，与 iOS 的 `min(1, max(0, newValue))` 一致）。不由包的 index 导出。
 */
export function cylAnimatedItemClampProgress(value: number): number {
  return Number.isNaN(value) ? 0 : Math.min(1, Math.max(0, value));
}

/**
 * [EN] Plays a player the way an item plays by default (see the file comment). An engine view calls `attach` once its
 *      player is ready and `update` whenever the item's playback changes.
 * [CN] 以条目的默认方式播放播放器（见文件注释）。引擎视图在播放器就绪时调用 `attach`，条目播放设置变化时调用 `update`。
 */
/**
 * [EN] The progress a built-in engine view rests on: the app's `animationRestingProgress`, clamped, and 0 for a GIF, which rests on
 *      its first frame as on iOS, whose GIF view has no progress. Not exported by `Index.ets`.
 * [CN] 内置引擎视图静止时停留的进度：限制后的 `animationRestingProgress`；GIF 为 0（停在第一帧），与 iOS 一致（其 GIF 视图没有进度）。`Index.ets` 不导出。
 */
export function cylAnimatedItemRestingProgress(type: string, resting: number): number {
  return type === 'GIF' ? 0 : cylAnimatedItemClampProgress(resting);
}

/** [EN] A playback handed to `attach` when `drivesAnimationPlayback` turns on for a player already there. [CN] 当已有播放器的条目开启 `drivesAnimationPlayback` 时交给 `attach` 的播放设置。 */
interface CYLAnimatedItemAdoption extends CYLAnimatedItemPlayback {
  keepsPosition?: boolean;
}

export class CYLAnimatedItemPlaybackDriver {
  private player?: CYLAnimatedItemPlayer;
  private last?: CYLAnimatedItemPlayback;

  attach(player: CYLAnimatedItemPlayer, playback: CYLAnimatedItemPlayback): void {
    this.player = player;
    CYLAnimatedItemPlaybackDriver.applySpeed(player, playback.speed);
    player.loops = playback.loops;
    // [EN] Taken over at run time: speed and loops, and the resting progress when nothing plays; nothing starts, as iOS.
    // [CN] 运行时接管：应用速度与循环，没有在播放时移到静止进度；不开始播放，与 iOS 一致。
    if ((playback as CYLAnimatedItemAdoption).keepsPosition === true) {
      if (!player.isPlaying && player.supportsProgress) {
        player.stopAtProgress(cylAnimatedItemClampProgress(playback.restingProgress ?? 0));
      }
      this.last = CYLAnimatedItemPlaybackDriver.copy(playback);
      return;
    }
    // [EN] A stop or last-frame asked before the player existed is still outstanding (`holdToken` 0: none).
    // [CN] 播放器就绪之前请求的停住或最后一帧仍然有效（`holdToken` 为 0 表示没有）。
    if ((playback.holdToken ?? 0) !== 0) {
      CYLAnimatedItemPlaybackDriver.applyHold(player, playback);
    } else if (playback.selected) {
      CYLAnimatedItemPlaybackDriver.playSelected(player, playback);
    } else {
      player.stopAtProgress(cylAnimatedItemClampProgress(playback.restingProgress ?? 0));
    }
    this.last = CYLAnimatedItemPlaybackDriver.copy(playback);
  }

  update(playback: CYLAnimatedItemPlayback): void {
    const player = this.player;
    const last = this.last;
    if (player === undefined || last === undefined) {
      return;
    }
    this.last = CYLAnimatedItemPlaybackDriver.copy(playback);
    CYLAnimatedItemPlaybackDriver.applyRate(player, playback, last);
    CYLAnimatedItemPlaybackDriver.applyPosition(player, playback, last);
  }

  /** [EN] The speed and the loop flag changed. [CN] 速度与循环标志的变化。 */
  private static applyRate(player: CYLAnimatedItemPlayer, playback: CYLAnimatedItemPlayback, last: CYLAnimatedItemPlayback): void {
    if (playback.speed !== last.speed) {
      CYLAnimatedItemPlaybackDriver.applySpeed(player, playback.speed);
    }
    if (playback.loops !== last.loops) {
      player.loops = playback.loops;
      // [EN] Turning loop on replays a finished pass of a selected item (cyltabbar's CYLLottieIcon).
      // [CN] 开启循环时重新播放选中条目已结束的一遍（cyltabbar 的 CYLLottieIcon）。
      // [EN] A stopped item stays stopped, as iOS. [CN] 已停住的条目保持停住，与 iOS 一致。
      if (playback.loops && playback.selected && !player.isPlaying && (playback.holdToken ?? 0) === 0) {
        player.play();
      }
    }
  }

  /**
   * [EN] What the player shows next: a restart, then a hold, then the selection, the last-frame flag and the resting progress.
   * [CN] 播放器接下来显示什么：依次是重播、停住、选中、最后一帧标志与静止进度。
   */
  private static applyPosition(player: CYLAnimatedItemPlayer, playback: CYLAnimatedItemPlayback, last: CYLAnimatedItemPlayback): void {
    if (playback.restartToken !== last.restartToken) {
      player.play();
    } else if ((playback.holdToken ?? 0) !== 0 && (playback.holdToken ?? 0) !== (last.holdToken ?? 0)) {
      CYLAnimatedItemPlaybackDriver.applyHold(player, playback);
    } else if (playback.selected !== last.selected) {
      if (playback.selected) {
        CYLAnimatedItemPlaybackDriver.playSelected(player, playback);
      } else {
        player.stopAtProgress(cylAnimatedItemClampProgress(playback.restingProgress ?? 0));
      }
    } else if (playback.selected && (playback.showsLastFrameWhenSelected === true) !== (last.showsLastFrameWhenSelected === true) &&
      (playback.showsLastFrameWhenSelected === true || (playback.holdToken ?? 0) === 0)) {
      // [EN] Turning the flag off does not start a stopped item, as iOS. [CN] 关闭该标志不会让已停住的条目重新开始，与 iOS 一致。
      CYLAnimatedItemPlaybackDriver.playSelected(player, playback);
    } else if (cylAnimatedItemClampProgress(playback.restingProgress ?? 0) !== cylAnimatedItemClampProgress(last.restingProgress ?? 0) &&
      player.supportsProgress && (playback.selected ?
        !player.isPlaying && playback.showsLastFrameWhenSelected !== true && ((playback.holdToken ?? 0) !== 0 || !player.paused) :
        !player.isPlaying || playback.showsLastFrameWhenSelected === true)) {
      // [EN] A new resting progress moves what does not play, also a selected item that was stopped or has ended, and with the last-frame flag an unselected item that plays, as iOS.
      // [CN] 新的静止进度移动没有在播放的内容，包括已停住或播放结束的选中条目；带最后一帧标志时也移动正在播放的未选中条目，与 iOS 一致。
      player.stopAtProgress(cylAnimatedItemClampProgress(playback.restingProgress ?? 0));
    }
  }

  /**
   * [EN] An item's playback speed 0 means paused (by scrolling): the player holds its frame and keeps its speed.
   * [CN] 条目播放速度 0 表示（因滚动而）暂停：播放器保持当前帧并保留原速度。
   */
  private static applySpeed(player: CYLAnimatedItemPlayer, speed: number): void {
    if (speed !== 0) {
      player.speed = speed;
    }
    player.paused = speed === 0;
  }

  /**
   * [EN] Stops on the held progress, with the same clamp as the resting progress (`cylAnimatedItemClampProgress`): 0...1, NaN gives 0, +Infinity gives 1.
   * [CN] 停在指定进度，限制与静止进度相同（`cylAnimatedItemClampProgress`）：0...1，NaN 得 0，+Infinity 得 1。
   */
  private static applyHold(player: CYLAnimatedItemPlayer, playback: CYLAnimatedItemPlayback): void {
    player.stopAtProgress(cylAnimatedItemClampProgress(playback.holdProgress ?? 0));
  }

  /** [EN] A selected item plays, or rests on the last frame. [CN] 选中的条目播放，或停在最后一帧。 */
  private static playSelected(player: CYLAnimatedItemPlayer, playback: CYLAnimatedItemPlayback): void {
    if (playback.showsLastFrameWhenSelected === true) {
      player.stopAtProgress(1);
    } else {
      player.play();
    }
  }

  detach(): void {
    this.player = undefined;
    this.last = undefined;
  }

  private static copy(playback: CYLAnimatedItemPlayback): CYLAnimatedItemPlayback {
    return {
      selected: playback.selected, speed: playback.speed, loops: playback.loops, restartToken: playback.restartToken,
      showsLastFrameWhenSelected: playback.showsLastFrameWhenSelected, restingProgress: playback.restingProgress,
      holdToken: playback.holdToken, holdProgress: playback.holdProgress
    };
  }
}

/**
 * [EN] What an engine view reports to, and reads from, its item (`CYLAnimatedItemEngineState` implements it).
 * [CN] 引擎视图向条目报告、并从条目读取的内容（由 `CYLAnimatedItemEngineState` 实现）。
 */
export interface CYLAnimatedItemEngineHost extends CYLAnimatedItemPlayback {
  /** [EN] Whether the item plays the player itself (the default rules); false: the host drives it. [CN] 是否按默认规则播放；false 时由宿主驱动。 */
  drivesPlayback: boolean;
  /** [EN] The file is drawn. [CN] 文件已绘制。 */
  onLoaded: () => void;
  /**
   * [EN] The file cannot play; `reason` is one of "not found", "unreadable", "decode failed", "engine library missing"
   *      (`CYLAnimatedItemMissing.ts`), "decode failed" when the engine gives none. [CN] 文件无法播放；`reason` 为四种原因之一，引擎未给出时为 "decode failed"。
   */
  onFailed: (reason?: string) => void;
  /** [EN] A play-once pass ended. [CN] 只播放一次的一遍播放结束。 */
  onEnded: () => void;
  /** [EN] The player once ready, undefined when the view goes away. [CN] 就绪的播放器，视图消失时为 undefined。 */
  onPlayer: (player: CYLAnimatedItemPlayer | undefined) => void;
}

/**
 * [EN] The glue every engine view uses between its player and its item: hands the player out, reports it loaded, plays it
 *      by the default rules (unless the host drives it), forwards its end, and releases it. One per engine view.
 * [CN] 每个引擎视图在其播放器与条目之间使用的连接：交出播放器、报告加载完成、按默认规则播放（除非宿主驱动）、转发结束事件并释放。每个引擎视图一个。
 */
export class CYLAnimatedItemEngineBinding {
  private host?: CYLAnimatedItemEngineHost;
  private player?: CYLAnimatedItemPlayer;
  private readonly driver: CYLAnimatedItemPlaybackDriver = new CYLAnimatedItemPlaybackDriver();
  /** [EN] The last `holdToken` seen, for a player the host drives. [CN] 宿主驱动的播放器最近一次见到的 `holdToken`。 */
  private heldToken: number = 0;
  /** [EN] The driver has this player (it was handed out driven). [CN] 播放驱动持有该播放器（交出时由条目驱动）。 */
  private driverAttached: boolean = false;

  /** [EN] The player now, if any. [CN] 当前的播放器（如有）。 */
  get current(): CYLAnimatedItemPlayer | undefined {
    return this.player;
  }

  /** [EN] The engine view's player is ready. [CN] 引擎视图的播放器已就绪。 */
  ready(host: CYLAnimatedItemEngineHost, player: CYLAnimatedItemPlayer): void {
    this.release();
    this.host = host;
    this.player = player;
    player.onEnded = () => this.host?.onEnded();
    // [EN] A host drives this player, but a stop or last-frame still reaches it (iOS), before `onPlayer`, so the host's own play() wins.
    // [CN] 播放器由宿主驱动，但停住与最后一帧仍要作用于它（与 iOS 一致）；放在 `onPlayer` 之前，使宿主自己的 play() 生效。
    this.heldToken = host.holdToken ?? 0;
    if (!host.drivesPlayback && this.heldToken !== 0) {
      player.stopAtProgress(cylAnimatedItemClampProgress(host.holdProgress ?? 0));
    }
    host.onPlayer(player);
    if (host.drivesPlayback) {
      this.driver.attach(player, host);
      this.driverAttached = true;
    }
    host.onLoaded();
  }

  /** [EN] The file cannot play, and why (the `reason` of `CYLAnimatedItemEngineHost.onFailed`). [CN] 文件无法播放及原因。 */
  failed(host: CYLAnimatedItemEngineHost, reason?: string): void {
    host.onFailed(reason);
  }

  /** [EN] The item's playback changed. [CN] 条目的播放设置发生变化。 */
  update(host: CYLAnimatedItemEngineHost): void {
    this.host = host;
    const token: number = host.holdToken ?? 0;
    const player = this.player;
    if (!host.drivesPlayback && this.driverAttached) {
      this.driver.detach();
      this.driverAttached = false;
    }
    if (host.drivesPlayback && this.driverAttached) {
      this.driver.update(host);
    } else if (host.drivesPlayback && player !== undefined) {
      // [EN] `drivesAnimationPlayback` turned on for a player that is there: taken over without playing. [CN] 已有播放器时开启 `drivesAnimationPlayback`：接管但不播放。
      const adopted: CYLAnimatedItemAdoption = {
        selected: host.selected, speed: host.speed, loops: host.loops, restartToken: host.restartToken,
        showsLastFrameWhenSelected: host.showsLastFrameWhenSelected, restingProgress: host.restingProgress,
        holdToken: host.holdToken, holdProgress: host.holdProgress, keepsPosition: true
      };
      this.driver.attach(player, adopted);
      this.driverAttached = true;
    } else if (token !== 0 && token !== this.heldToken) {
      this.player?.stopAtProgress(cylAnimatedItemClampProgress(host.holdProgress ?? 0));
    }
    this.heldToken = token;
  }

  /** [EN] The engine view goes away: the host loses the player, which is destroyed. [CN] 引擎视图消失：宿主失去播放器，播放器被销毁。 */
  release(): void {
    const player = this.player;
    this.player = undefined;
    this.driver.detach();
    this.driverAttached = false;
    if (player !== undefined) {
      this.host?.onPlayer(undefined);
      player.destroy();
    }
  }
}
