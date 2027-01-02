import { cylAnimatedItemPadding, cylAnimatedItemHasInsets, cylAnimatedItemBareSide, cylAnimatedItemAccessorySide, CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE,
  cylAnimatedItemRootIsRow, cylAnimatedItemCornerShift, CYLAnimatedItemPaddingValue,
  cylAnimatedItemPlacement, cylAnimatedItemDragOffset, CYLAnimatedItemAlignmentValue, CYLAnimatedItemPlacementValue } from './CYLAnimatedItemLayout';
import { CYLAnimatedItemDragState } from './CYLAnimatedItemDragState';
import { CYLAnimatedItemGlassPress, CYLAnimatedItemGlassPair, CYLAnimatedItemGlassSpring } from './CYLAnimatedItemGlassPress';
import { CYLAnimatedItemTypeRegistry, CYLAnimatedItemBadgeAnchorPlace, cylAnimatedItemBadgeAnchor } from './CYLAnimatedItemTypes';
import { CYLLiquidGlass } from './CYLLiquidGlass';
import { CYLAnimatedItemBackgroundStyle, CYLAnimatedItemBackgroundModifier } from './CYLAnimatedItemBackground';
import { CYLAnimatedItemContrast, CYLAnimatedItemContrastKindIcon } from './CYLAnimatedItemContrast';
import { CYLAnimatedItemColorInput, CYLAnimatedItemColorResolver } from './CYLAnimatedItemColorResolver';
import { LifecycleCenter, LifecycleController } from 'cyl-utils';
import { curves, LengthMetrics } from '@kit.ArkUI';
import { cylIsSymbolResource } from './CYLAnimatedItemResources';
import { CYLBadge, CYLBadgeView, cylApplyBadgeAttributes, cylBadgeAnimationType, cylBadgeAccessibilityText, cylPresentBadgeKeys,
  cylRemovedBadgeKeys } from 'cyl-badge';
import {
  CYLAnimatedItemCountdown, CYLAnimatedItemCountdownListener, CYLAnimatedItemCountdownStorage, CYLCountdownIdle, CYLCountdownRunning, CYLCountdownFinished,
  CYLCountdownTickIntervalMillis, cylCountdownText, cylCountdownTitleWidth
} from './CYLAnimatedItemCountdown';
import { preferences } from '@kit.ArkData';
import { ApplicationStateChangeCallback, common } from '@kit.AbilityKit';
import BuildProfile from '../../../BuildProfile';
import { deviceInfo } from '@kit.BasicServicesKit';
import { CYLAnimatedItemEngineState, CYLAnimatedItemEngineView, CYLAnimatedItemEngineViews } from './CYLAnimatedItemEngine';
import { CYLAnimatedItemPlayState } from './CYLAnimatedItemPlayState';
import { CYLAnimatedItemHoldRelay } from './CYLAnimatedItemHoldRelay';
import { CYLAnimatedItemPlayer, cylAnimatedItemClampProgress, cylAnimatedItemHoldProgress, cylAnimatedItemRestingProgress } from './CYLAnimatedItemPlayer';
import { CYLAnimatedItemPauseState } from './CYLAnimatedItemPauseState';
import { CYLAnimatedItemReadout, cylAnimatedItemFileKnownMissing } from './CYLAnimatedItemReadout';
import {
  CYLAnimatedItemControllerLink, CYLAnimatedItemControllerTarget, cylControllerNoRestart, cylControllerNoHold, cylControllerNoPause,
  cylControllerNoResume, cylControllerNoStartCountdown, cylControllerNoResetCountdown, cylControllerNoRefreshCountdown
} from './CYLAnimatedItemControllerLink';
import { CYLAnimatedItemSource } from './CYLAnimatedItemSource';
import {
  CYLAnimatedItemTintInput, CYLAnimatedItemTintResult, cylAnimatedItemResolveTint, cylAnimatedItemEffective,
  CYLAnimatedItemDividerInput, CYLAnimatedItemDividerResult, cylAnimatedItemDividerColor, CYL_ANIMATED_ITEM_DIVIDER_LENGTH,
  CYL_ANIMATED_ITEM_DIVIDER_ALPHA, cylAnimatedItemEffectiveRenderingMode, CYL_RENDERING_MODE_AUTOMATIC
} from './CYLAnimatedItemColors';
import { CYL_COLOR_COUNT_UNKNOWN, CYL_ANIMATED_ITEM_COLOR_COUNT_CACHE, cylAnimatedItemStaticImageTints } from './CYLAnimatedItemColorCount';
import { cylAnimatedItemDetectColorKind, cylAnimatedItemDetectImageColorKind } from './CYLAnimatedItemColorCountLoader';
import {
  CYLAnimatedItemMissingReporter, CYLAnimatedItemResourceMissingCallback, cylAnimatedItemResourceOf, CYL_RESOURCE_DECODE_FAILED,
  CYL_RESOURCE_ENGINE_LIBRARY_MISSING
} from './CYLAnimatedItemMissing';

/** [EN] `maxLines` for a title without a line limit (`titleLines` 0). [CN] 标题不限行数（`titleLines` 为 0）时的 `maxLines`。 */
const CYL_UNLIMITED_LINES: number = 1000;
/** [EN] The built-in fill of the countdown style (the original SMSCodeButton look). [CN] 倒计时样式的内置填充（最初 SMSCodeButton 的外观）。 */
const CYL_COUNTDOWN_FILL: string = '#F2F2F7';

/**
 * [EN] Icon beside the title (default) or above it. [CN] 图标在标题旁（默认）或上方。
 */
export enum CYLAnimatedItemAxis {
  Horizontal = 0,
  Vertical = 1
}

/**
 * [EN] Where the accessory sits: before the content, after it (default) or on the icon's top-trailing corner.
 * [CN] 附加图标的位置：内容之前、之后（默认）或图标右上角。
 */
export enum CYLAnimatedItemAccessoryPlacement {
  Leading = 0,
  Trailing = 1,
  TopTrailing = 2
}


/**
 * [EN] The look of `CYLAnimatedItemView`: the plain animated icon + title (default), or a countdown button, e.g. for "Get the
 *      SMS code" (iOS `CYLAnimatedItemStyle`).
 * [CN] `CYLAnimatedItemView` 的样式：普通的动效 icon + title（默认），或倒计时按钮，例如「获取验证码」（对应 iOS 的 `CYLAnimatedItemStyle`）。
 */
export enum CYLAnimatedItemStyle {
  Plain = 0,
  Countdown = 1
}

/**
 * [EN] Keeps a running countdown in the app's preferences, so it survives the app being ended in the background.
 * [CN] 把运行中的倒计时保存在 App 的 preferences 中，使其在 App 于后台被结束后仍然有效。
 */
class CYLAnimatedItemPreferencesStorage implements CYLAnimatedItemCountdownStorage {
  private store?: preferences.Preferences;

  constructor(context: Context) {
    try {
      this.store = preferences.getPreferencesSync(context, { name: 'CYLAnimatedItemCountdown' });
    } catch (error) {
      // [EN] Without preferences the countdown only loses the restart case. [CN] 没有 preferences 时只会丢失重启恢复。
    }
  }

  get(name: string): string | undefined {
    try {
      let value: preferences.ValueType | undefined = this.store?.getSync(name, '');
      return typeof value === 'string' && value.length > 0 ? value : undefined;
    } catch (error) {
      return undefined;
    }
  }

  set(name: string, value: string): void {
    try {
      this.store?.putSync(name, value);
      this.store?.flush();
    } catch (error) {
      // [EN] A failed write only loses the restart case. [CN] 写入失败只会丢失重启恢复。
    }
  }

  remove(name: string): void {
    try {
      this.store?.deleteSync(name);
      this.store?.flush();
    } catch (error) {
      // [EN] Nothing to drop. [CN] 没有可丢弃的内容。
    }
  }
}

/**
 * [EN] What the animation builder gets: the file, its size, the selection, and two callbacks the engine calls once the file
 *      is ready (`onLoaded`) or cannot play (`onFailed`, a corrupt file, a failed download). Until `onLoaded` the item keeps
 *      its static image (or the placeholder) under the animation; after `onFailed` it shows them again.
 * [CN] 动画 builder 得到的内容：文件、尺寸、选中状态，以及两个回调，引擎在文件就绪时调用 `onLoaded`，无法播放时（文件损坏、下载失败）调用
 *      `onFailed`。调用 `onLoaded` 之前，条目在动画下方保留静态图片（或占位图）；调用 `onFailed` 之后重新显示它们。
 */
export class CYLAnimatedItemAnimationContext {
  url: string = '';
  size: number = 24;
  selected: boolean = false;
  /**
   * [EN] The playback the engine applies (the item's `animationSpeed`, `animationLoops`, and `restartToken`, which grows
   *      on every restart: the engine plays from progress 0 when it changes). The item hands a new context to the builder
   *      whenever one of them changes, so the engine view gets them as props and needs no state of the host.
   *      `speed` is 0 only while scrolling pauses the item: pause then, and resume when it is above 0 again (some libraries,
   *      lottie-ohos among them, do not resume from speed 0 by themselves; `CYLAnimatedItemLottieView` handles it). An item
   *      `animationSpeed` of 0 or less arrives as 1.
   * [CN] 引擎应用的播放设置（条目的 `animationSpeed`、`animationLoops`，以及每次重播都会增长的 `restartToken`：变化时引擎从进度 0 播放）。
   *      `speed` 只在滚动暂停条目时为 0：此时应暂停，大于 0 时恢复（有些库，包括 lottie-ohos，不会自行从速度 0 恢复；
   *      `CYLAnimatedItemLottieView` 已处理）。条目的 `animationSpeed` 为 0 或负数时传入 1。
   *      其中任一项变化时条目都会把新的 context 交给 builder，因此引擎视图通过 prop 获得它们，不需要宿主的状态。
   */
  speed: number = 1;
  loops: boolean = false;
  restartToken: number = 0;
  onLoaded: () => void = () => {
  };
  /** [EN] `reason` is optional: "decode failed" without one. [CN] `reason` 可省略：省略时为 "decode failed"。 */
  onFailed: (reason?: string) => void = (_reason?: string) => {
  };
  /**
   * [EN] Called by the engine when a play-once pass (`loops` off) reaches its end; the item then shows its still image
   *      (`showsImageWhenAnimationEnds`) and calls `onAnimationEnd`. An engine that cannot tell never calls it.
   * [CN] 只播放一次（`loops` 关闭）的一遍播放到结尾时由引擎调用；条目随即显示静态图片（`showsImageWhenAnimationEnds`）并调用
   *      `onAnimationEnd`。无法判断结束的引擎从不调用它。
   */
  onEnded: () => void = () => {
  };
  /**
   * [EN] The engine view registers how it replays (from progress 0); the item calls it each time `restartToken` grows.
   *      ArkUI copies a builder's values once when an arrow function wraps the builder (a host's `this`), so a prop
   *      alone may never see the new token (B23).
   * [CN] 引擎视图注册其重播方式（从进度 0 播放）；`restartToken` 每次增长时条目调用它。宿主用箭头函数包装 builder（绑定 `this`）时，
   *      ArkUI 只复制一次 builder 的值，因此仅靠 prop 可能永远看不到新标记（B23）。
   */
  setRestartHandler: (handler: () => void) => void = (_handler: () => void) => {
  };
  /**
   * [EN] Optional: an own view registers how it stops. The item then calls the handler with the progress of `stopAnimation()` (the
   *      resting progress; 0 on a host-driven item) or `showAnimationLastFrame()` (1), and, while it plays itself and is at rest, with
   *      `animationRestingProgress` (at registration, when it changes, on deselection, and when `drivesAnimationPlayback` turns on; never for a .riv file, Rive has no progress). The view stops on that progress, as an iOS
   *      view's `stopAnimation` / `showAnimationLastFrame`. A hold asked before the registration is delivered at once. Ran in `ohosTest`
   *      on `7dab8bf71`.
   * [CN] 可选：自定义视图注册其停住方式。条目随后以 `stopAnimation()` 的进度（静止进度；宿主驱动时为 0）或 `showAnimationLastFrame()` 的 1
   *      调用处理器；自行播放且静止时还会传 `animationRestingProgress`（注册时、值变化时、取消选中时，以及开启 `drivesAnimationPlayback` 时；.riv 文件从不发送，Rive 没有进度）。视图停在该进度，相当于 iOS 视图的
   *      `stopAnimation` / `showAnimationLastFrame`。注册之前请求的停住会立即送达。已随 `7dab8bf71` 的 `ohosTest` 运行。
   */
  setHoldHandler?: (handler: (progress: number) => void) => void;
}

/**
 * [EN] Imperative playback for a `CYLAnimatedItemView` (iOS / Android `restartAnimation`): pass one as `controller`, then
 *      call `restartAnimation()`, for example from `onItemTap`. The props `animationSpeed`, `animationLoops` and
 *      `animationRestartToken` do the same declaratively.
 * [CN] `CYLAnimatedItemView` 的命令式播放控制（iOS / Android 的 `restartAnimation`）：作为 `controller` 传入，然后调用 `restartAnimation()`，
 *      例如在 `onItemTap` 中。prop `animationSpeed`、`animationLoops` 与 `animationRestartToken` 以声明式实现相同功能。
 */
export class CYLAnimatedItemController implements CYLAnimatedItemControllerTarget {
  /** [EN] Set by the item it is attached to. [CN] 由所关联的条目设置。 */
  cylRestart: () => void = cylControllerNoRestart;

  /** [EN] Plays the animation again from progress 0. [CN] 从进度 0 重新播放动画。 */
  restartAnimation(): void {
    this.cylReadout.clearHoldRequest();
    this.cylRestart();
  }

  /** [EN] Set by the item it is attached to. [CN] 由所关联的条目设置。 */
  cylPause: () => void = cylControllerNoPause;
  cylResume: () => void = cylControllerNoResume;

  /**
   * [EN] Pauses the item's animation where it is (iOS `CYLAnimatedItemView.pauseAnimation()`): the engine holds its frame and
   *      the item posts `cyl.animation.didPause`; nothing happens when the item is already paused. An animation that had
   *      stopped or ended is not started by a pause. `restartAnimation()` ends this pause and plays. Kept apart from the
   *      pause while the user scrolls: the end of a scroll does not resume an item paused here. Does nothing before the
   *      controller is attached to an item.
   * [CN] 在当前位置暂停条目的动画（iOS 的 `CYLAnimatedItemView.pauseAnimation()`）：引擎保持当前帧，条目发出 `cyl.animation.didPause`；
   *      条目已暂停时不做任何事。已停止或已结束的动画不会因暂停而开始。`restartAnimation()` 会结束此暂停并播放。它与用户滚动时的暂停
   *      分开记录：滚动结束不会恢复在此暂停的条目。控制器尚未关联条目时不做任何事。
   */
  pauseAnimation(): void {
    this.cylPause();
  }

  /**
   * [EN] Continues after `pauseAnimation()` from the same frame (iOS `resumeAnimation()`) and posts `cyl.animation.didResume`;
   *      while the user still scrolls the item stays paused until the scroll ends. Does nothing without a pause.
   * [CN] 在 `pauseAnimation()` 之后从同一帧继续（iOS 的 `resumeAnimation()`）并发出 `cyl.animation.didResume`；用户仍在滚动时，条目保持
   *      暂停直到滚动结束。没有暂停时不做任何事。
   */
  resumeAnimation(): void {
    this.cylResume();
  }

  /**
   * [EN] What the attached item reports: a snapshot copied by the item (only the countdown's seconds left are read from the clock),
   *      not a state that renders. Internal: the item writes it, an app
   *      reads the five getters below (`animationReady`, `animationFailed`, `animationRestartCount`, `countdownState`,
   *      `countdownRemainingSeconds`) and never touches this field. One controller serves ONE item: two items that share a controller
   *      share this readout and the last writer wins. The item wires the controller once, in `aboutToAppear`; a controller replaced
   *      at runtime (a new `controller` prop) is not wired and keeps its idle readout, as `restartAnimation()` and the other members
   *      already do.
   * [CN] 所关联条目报告的状态：由条目复制的快照（只有倒计时的剩余秒数按时钟读取），不是会触发渲染的状态。内部成员：由条目写入，应用只读取下面五个 getter
   *      （`animationReady`、`animationFailed`、`animationRestartCount`、`countdownState`、`countdownRemainingSeconds`），不要访问此字段。
   *      一个控制器只对应一个条目：两个条目共用一个控制器时共用此读数，后写者生效。条目只在 `aboutToAppear` 中关联一次控制器；
   *      运行时替换的控制器（新的 `controller` prop）不会被关联，读数保持待机状态，`restartAnimation()` 等其他成员同样如此。
   */
  cylReadout: CYLAnimatedItemReadout = new CYLAnimatedItemReadout();

  /**
   * [EN] The animation is in place (iOS `animationReady`): true as soon as an engine view can be made for the file, also while it still
   *      loads; false for a missing rawfile and after a failure. [CN] 动画已就位（iOS 的 `animationReady`）：只要能为该文件创建引擎视图就为 true，
   *      仍在加载时也是；rawfile 缺失时与失败之后为 false。
   */
  get animationReady(): boolean {
    return this.cylReadout.animationReady;
  }

  /** [EN] The animation file cannot play. [CN] 动画文件无法播放。 */
  get animationFailed(): boolean {
    return this.cylReadout.animationFailed;
  }

  /** [EN] How often the animation restarted since the file was set. [CN] 自设置文件以来动画重播的次数。 */
  get animationRestartCount(): number {
    return this.cylReadout.restartCount;
  }

  /** [EN] 0 idle, 1 running, 2 finished (iOS `countdownState`). [CN] 0 待机，1 运行中，2 已结束（iOS 的 `countdownState`）。 */
  get countdownState(): number {
    return this.cylReadout.countdownState;
  }

  /** [EN] Whole seconds left, 0 when not running (iOS `countdownRemainingSeconds`). [CN] 剩余整秒数，未运行时为 0（iOS 的 `countdownRemainingSeconds`）。 */
  get countdownRemainingSeconds(): number {
    return this.cylReadout.countdownRemainingSeconds;
  }

  /** [EN] Set by the item it is attached to. [CN] 由所关联的条目设置。 */
  cylHold: (lastFrame: boolean) => void = cylControllerNoHold;

  /**
   * [EN] Stops the animation on the resting progress (`animationRestingProgress`, 0 by default, limited to 0...1; iOS `stopAnimation()`);
   *      a host-driven player (`drivesAnimationPlayback` false) stops on its first frame, as iOS. A later restart or selection plays again.
   *      A call before the item is on screen or before its player is ready is kept (before any attach: for the first item that attaches).
   *      Posts `cyl.animation.didStop` when the item was playing. An own `animationBuilder` follows it through
   *      `setHoldHandler`. Rive has no progress: the icon rests (`ANIMATION` option set: the animation stops; else the state goes off). The driven Lottie case ran
   *      on the x86_64 emulator (`ParityBatch5.test`); the host-driven, early and `didStop` behaviour passed in `ohosTest` on `7dab8bf71`.
   * [CN] 让动画停在静止进度（`animationRestingProgress`，默认 0，限制到 0...1；iOS 的 `stopAnimation()`）；宿主驱动的播放器（`drivesAnimationPlayback`
   *      为 false）停在第一帧，与 iOS 一致。之后的重播或选中会再次播放。条目上屏之前或播放器就绪之前的调用会保留（在任何关联之前：留给第一个关联的条目）。
   *      条目正在播放时发出 `cyl.animation.didStop`。自定义 `animationBuilder` 通过 `setHoldHandler` 跟随。Rive 没有进度：图标回到静止状态（设置了 `ANIMATION` 选项时停止动画，否则关闭状态）。驱动播放的 Lottie 用例在 x86_64 模拟器上运行过（`ParityBatch5.test`）；宿主驱动、提前调用与 `didStop` 的行为已随 `7dab8bf71` 的 `ohosTest` 运行。
   */
  stopAnimation(): void {
    this.cylReadout.noteHoldRequest(false);
    this.cylHold(false);
  }

  /**
   * [EN] Shows the last frame without playing (iOS `showAnimationLastFrame()`), also on a host-driven player. A call before the item is on
   *      screen or before its player is ready is kept (before any attach: for the first item that attaches). An own
   *      `animationBuilder` follows it through `setHoldHandler`. The driven Lottie case ran on the x86_64 emulator (`ParityBatch5.test`); the rest passed in `ohosTest` on `7dab8bf71`.
   * [CN] 不播放而显示最后一帧（iOS 的 `showAnimationLastFrame()`），宿主驱动的播放器也一样。条目上屏之前或播放器就绪之前的调用会保留（在任何关联之前：
   *      留给第一个关联的条目）。自定义 `animationBuilder` 通过 `setHoldHandler` 跟随。驱动播放的 Lottie 用例在 x86_64 模拟器上运行过（`ParityBatch5.test`）；其余已随 `7dab8bf71` 的 `ohosTest` 运行。
   */
  showAnimationLastFrame(): void {
    this.cylReadout.noteHoldRequest(true);
    this.cylHold(true);
  }

  /** [EN] Set by the item it is attached to. [CN] 由所关联的条目设置。 */
  cylStartCountdown: (seconds?: number) => void = cylControllerNoStartCountdown;
  cylResetCountdown: () => void = cylControllerNoResetCountdown;
  cylRefreshCountdown: () => void = cylControllerNoRefreshCountdown;

  /**
   * [EN] Starts (or restarts) the countdown for `seconds`, e.g. the server's "retry after"; without a value for
   *      `countdownDuration`; 0 or less resets it. A plain item becomes a countdown button (iOS); passing the same `itemStyle`
   *      value again does not switch it back. Ran in `ohosTest` on `7dab8bf71`. [CN] 开始（或重新开始）`seconds` 秒的倒计时，例如服务器返回的
   *      「多少秒后重试」；不传值时使用 `countdownDuration`；0 或更小则重置。普通条目会变为倒计时按钮（与 iOS 一致）；再次传入相同的
   *      `itemStyle` 值不会把它切回。已随 `7dab8bf71` 的 `ohosTest` 运行。
   */
  startCountdown(seconds?: number): void {
    this.cylStartCountdown(seconds);
  }

  /** [EN] Stops and shows the idle title, with no finish callback. [CN] 停止并显示待机标题，不触发结束回调。 */
  resetCountdown(): void {
    this.cylResetCountdown();
  }

  /** [EN] Reads the clock now (done by the item itself). [CN] 立即读取时钟（条目自己会做）。 */
  refreshCountdown(): void {
    this.cylRefreshCountdown();
  }
}

/**
 * [EN] The animation type of a file from its extension ("Lottie", "PAG", "Rive", "SVGA", "GIF", or a type an app
 *      registered with its extensions), or '' when unknown.
 * [CN] 根据扩展名得到文件的动画类型（"Lottie"、"PAG"、"Rive"、"SVGA"、"GIF"，或 App 连同扩展名注册的类型），未知时为 ''。
 */
export function cylAnimatedItemTypeOf(url: string): string {
  return CYLAnimatedItemTypeRegistry.typeOf(url);
}

/**
 * [EN] The animation engines an app registered, by type. The component depends on no animation library: an app (or a
 *      library such as cyltabbar) registers the types it can play and passes `animationBuilder`; a file of a type nobody
 *      registered shows the static image, or the placeholder, and debug builds log once which package to add. The
 *      counterpart of iOS `CYLTabBarItemAnimatorRegistry` / `CYLAnimationWarnMissingEngine()` and Android
 *      `CYLAnimationEngines`.
 * [CN] App 按类型注册的动画引擎。组件不依赖任何动画库：App（或 cyltabbar 这样的库）注册它能播放的类型并传入 `animationBuilder`；
 *      没有注册的类型显示静态图片或占位图，debug 构建会输出一次需要加入的包。对应 iOS 的 `CYLTabBarItemAnimatorRegistry` /
 *      `CYLAnimationWarnMissingEngine()` 与 Android 的 `CYLAnimationEngines`。
 */
export class CYLAnimatedItemEngines {
  private static warned: string[] = [];

  /**
   * [EN] Called when an animation file cannot be shown, with the file name or path as configured and a short reason ("not
   *      found", "unreadable", "decode failed", "engine library missing"): once per resource per item. The same call as
   *      `CYLAnimatedItemView.onResourceMissing`, for a host that holds no item (CYLPlaceholder's status bar). Nothing else
   *      changes. iOS and Android: `CYLAnimationEngines.resourceMissingListener`.
   * [CN] 动画文件无法显示时调用，参数为按配置给出的文件名或路径与简短原因：每个条目每个资源一次。与 `CYLAnimatedItemView.onResourceMissing`
   *      是同一次调用，供不持有条目的宿主使用（CYLPlaceholder 状态栏）。其他行为不变。
   */
  static resourceMissingListener: CYLAnimatedItemResourceMissingCallback | undefined = undefined;

  /**
   * [EN] Reads the device's ABIs (`deviceInfo.abiList`) once, so engines whose native library is not built for this device
   *      (PAG and Rive: arm64-v8a only) do not play on the x86_64 emulator: the item shows its still image instead of
   *      loading a missing .so and crashing.
   * [CN] 读取一次设备的 ABI（`deviceInfo.abiList`），使原生库没有为本设备构建的引擎（PAG 与 Rive：只有 arm64-v8a）在 x86_64 模拟器上不播放：
   *      条目显示静态图片，而不是加载缺失的 .so 并崩溃。
   */
  private static cylX86DebugEngines: string[] | undefined = undefined;

  /**
   * [EN] Turns on the engines of the x86_64 debug engine kit (`x86_64-debug-engines`, e.g. Rive built
   *      for x86_64) when `tools/cyl_hap_x86_64.py install` added it to this HAP, which it marks with the rawfile
   *      `cyl_x86_64_debug_engines.json`; those engines then also accept `x86_64`, in debug and release builds. A HAP
   *      installed without the kit changes nothing (PAG and Rive keep their still images on x86_64). Kept once found; returns the engines.
   *      CYLAnimatedItemView and CYLTabBarController call it. Owner's Plan 1: the debug-build guard was removed with
   *      the owner's approval (2026-11-23); the marker and the device's x86_64 ABI remain the guards.
   * [CN] 当 `tools/cyl_hap_x86_64.py install` 把 x86_64 调试引擎包（`x86_64-debug-engines`，例如为 x86_64 构建的 Rive）
   *      加入本 HAP（以 rawfile `cyl_x86_64_debug_engines.json` 标记）时，开启该包中的引擎，这些引擎随即也接受 `x86_64`。debug 与 release
   *      构建均适用；未安装该包的 HAP 不做任何改变（x86_64 上 PAG 与 Rive 保持静态图片）。找到后保留；返回这些引擎。
   */
  static loadX86_64DebugEngines(context: common.Context | undefined): string[] {
    if (CYLAnimatedItemEngines.cylX86DebugEngines !== undefined && CYLAnimatedItemEngines.cylX86DebugEngines.length > 0) {
      return CYLAnimatedItemEngines.cylX86DebugEngines.slice();
    }
    let engines: string[] = [];
    if (context !== undefined) {
      try {
        const bytes: Uint8Array = context.resourceManager.getRawFileContentSync('cyl_x86_64_debug_engines.json');
        let text: string = '';
        bytes.forEach((byte: number) => { text += String.fromCharCode(byte); });
        const parsed: Record<string, Object> = JSON.parse(text) as Record<string, Object>;
        engines = (parsed['engines'] as string[] | undefined) ?? [];
      } catch (e) {
        engines = [];
      }
    }
    engines.forEach((type: string) => {
      const required: string[] = CYLAnimatedItemTypeRegistry.requiredNativeAbis(type);
      if (required.length > 0 && required.indexOf('x86_64') < 0) {
        CYLAnimatedItemTypeRegistry.setRequiredNativeAbis(type, required.concat(['x86_64']));
      }
    });
    if (engines.length > 0) {
      console.warn(`[CYLAnimatedItem] x86_64 debug engine kit active: ${engines.join(', ')}.`);
    }
    CYLAnimatedItemEngines.cylX86DebugEngines = engines;
    return engines.slice();
  }

  /** [EN] The engines `loadX86_64DebugEngines` turned on. [CN] `loadX86_64DebugEngines` 开启的引擎。 */
  static x86_64DebugEngines(): string[] {
    return (CYLAnimatedItemEngines.cylX86DebugEngines ?? []).slice();
  }

  private static cylReadDeviceAbis(): void {
    if (!CYLAnimatedItemTypeRegistry.hasDeviceAbis()) {
      CYLAnimatedItemTypeRegistry.setDeviceAbis((deviceInfo.abiList ?? '').split(','));
    }
  }

  /**
   * [EN] Sets the native ABIs the engine of `type` needs (one of them must be on the device); [] = any device. Built in:
   *      PAG and Rive need arm64-v8a (@tencent/libpag 4.4.31, @ohos/rive 1.0.4). Call it when a library version adds an ABI.
   * [CN] 设置 `type` 的引擎需要的原生 ABI（设备需具备其中之一）；[] 表示任何设备。内置：PAG 与 Rive 需要 arm64-v8a。库的新版本加入 ABI 时调用。
   */
  static setRequiredNativeAbis(type: string, abis: string[]): void {
    CYLAnimatedItemTypeRegistry.setRequiredNativeAbis(type, abis);
  }

  /** [EN] The native ABIs the engine of `type` needs; [] = any device. [CN] `type` 的引擎需要的原生 ABI；[] 表示任何设备。 */
  static requiredNativeAbis(type: string): string[] {
    return CYLAnimatedItemTypeRegistry.requiredNativeAbis(type);
  }

  /**
   * [EN] Whether this device can load the engine of `type` (false for PAG and Rive on the x86_64 emulator).
   * [CN] 本设备能否加载 `type` 的引擎（x86_64 模拟器上 PAG 与 Rive 为 false）。
   */
  static isSupportedOnDevice(type: string): boolean {
    CYLAnimatedItemEngines.cylReadDeviceAbis();
    return CYLAnimatedItemTypeRegistry.supportsDevice(type);
  }

  /** [EN] The device's ABIs (`deviceInfo.abiList`). [CN] 设备的 ABI（`deviceInfo.abiList`）。 */
  static deviceAbis(): string[] {
    CYLAnimatedItemEngines.cylReadDeviceAbis();
    return CYLAnimatedItemTypeRegistry.currentDeviceAbis();
  }

  /**
   * [EN] Overrides the device's ABIs (tests, e.g. ['x86_64'] on an arm64 device); undefined reads `deviceInfo.abiList` again.
   * [CN] 覆盖设备的 ABI（测试用，例如在 arm64 设备上设为 ['x86_64']）；undefined 表示重新读取 `deviceInfo.abiList`。
   */
  static setDeviceAbis(abis: string[] | undefined): void {
    CYLAnimatedItemTypeRegistry.setDeviceAbis(abis);
  }

  /**
   * [EN] Why `url` does not play on this device although its engine is registered (its native library is not built for the
   *      device's ABIs), or '' (it plays, or the engine is simply not registered).
   * [CN] 引擎已注册但 `url` 在本设备上不播放的原因（其原生库没有为设备的 ABI 构建），否则为 ''（能播放，或只是引擎未注册）。
   */
  static unsupportedReason(url: string): string {
    CYLAnimatedItemEngines.cylReadDeviceAbis();
    return CYLAnimatedItemTypeRegistry.unsupportedReason(url);
  }

  /**
   * [EN] Registers the engine of `type` ("Lottie", "PAG", "Rive", "SVGA", "GIF"). With `extensions`, an app can add its own
   *      type (`register('APNG', ['apng'])`, then `animationBuilder` draws it) or more extensions for a known type;
   *      `packageName` names what to add in the debug log; `nativeAbis` the native ABIs its library ships (see
   *      `setRequiredNativeAbis`).
   * [CN] 注册 `type` 的引擎（"Lottie"、"PAG"、"Rive"、"SVGA"、"GIF"）。传入 `extensions` 时，App 可以添加自己的类型（`register('APNG', ['apng'])`，
   *      再由 `animationBuilder` 绘制），或为已知类型添加扩展名；`packageName` 为 debug 日志中提示加入的包；`nativeAbis` 为其库提供的原生 ABI（见 `setRequiredNativeAbis`）。
   */
  static register(type: string, extensions?: string[], packageName?: string, nativeAbis?: string[]): void {
    CYLAnimatedItemTypeRegistry.register(type, extensions, packageName, nativeAbis);
  }

  /**
   * [EN] Unregisters the engine of `type`: its files show the static image again; a type an app added is forgotten.
   * [CN] 注销 `type` 的引擎：其文件重新显示静态图片；App 添加的类型被遗忘。
   */
  static unregister(type: string): void {
    CYLAnimatedItemTypeRegistry.unregister(type);
  }

  /** [EN] Whether the engine of `type` is registered. [CN] `type` 的引擎是否已注册。 */
  static isRegistered(type: string): boolean {
    return CYLAnimatedItemTypeRegistry.isRegistered(type);
  }

  /** [EN] The registered types. [CN] 已注册的类型。 */
  static registeredTypes(): string[] {
    return CYLAnimatedItemTypeRegistry.registeredTypes();
  }

  /** [EN] The known types nobody registered. [CN] 没有注册的已知类型。 */
  static missingTypes(): string[] {
    return CYLAnimatedItemTypeRegistry.missingTypes();
  }

  /** [EN] Whether a registered engine plays `url` (by its extension). [CN] 是否有已注册的引擎能播放 `url`（按扩展名）。 */
  static canPlay(url: string): boolean {
    CYLAnimatedItemEngines.cylReadDeviceAbis();
    return CYLAnimatedItemTypeRegistry.canPlay(url);
  }

  /**
   * [EN] In debug builds, logs once per type that `url` cannot play because its engine is not registered, with the package
   *      to add. Nothing in release builds, for an unknown type or when the engine is registered.
   * [CN] 在 debug 构建中，每种类型输出一次日志：`url` 因引擎未注册而无法播放，并给出需要加入的包。release 构建、未知类型或引擎已注册时不做任何事。
   */
  static warnMissingEngine(url: string): void {
    let name: string = cylAnimatedItemTypeOf(url);
    if (!BuildProfile.DEBUG || name.length === 0 || CYLAnimatedItemEngines.warned.indexOf(name) >= 0) {
      return;
    }
    if (CYLAnimatedItemEngines.isRegistered(name)) {
      let reason: string = CYLAnimatedItemEngines.unsupportedReason(url);
      if (reason.length > 0) {
        CYLAnimatedItemEngines.warned.push(name);
        console.warn(`[CYLAnimatedItem] ${name} animation (${url}) cannot play on this device: ${reason}. Showing the ` +
          `static image, or the placeholder without one. Test its playback on an arm64 device. Shown in debug builds only.`);
      }
      return;
    }
    CYLAnimatedItemEngines.warned.push(name);
    let packageName: string = '';
    for (let type of CYLAnimatedItemTypeRegistry.knownTypes()) {
      if (type.name === name) {
        packageName = type.packageName;
      }
    }
    console.warn(`[CYLAnimatedItem] ${name} animation (${url}) cannot play: no ${name} engine is registered. ` +
      `Showing the static image, or the placeholder without one. Add ${packageName} and call ` +
      `CYLAnimatedItemEngines.register('${name}') with an animationBuilder. Shown in debug builds only.`);
  }
}

/**
 * [EN] The color filter that paints a bitmap in `color` keeping each pixel's alpha (each channel = the color's component x
 *      the pixel's alpha; no offsets, so it does not depend on the channel range); the identity when `color` is '' or not
 *      a '#RRGGBB' / '#AARRGGBB' string. [CN] 以 `color` 绘制位图且保留每个像素透明度的颜色滤镜；color 为空或不是十六进制字符串时为恒等滤镜。
 */
export function cylIconColorFilter(color: ResourceColor): number[] {
  const identity: number[] = [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0];
  if (typeof color !== 'string' || !new RegExp('^#?([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$').test(color)) {
    return identity;
  }
  const hex = (color as string).replace('#', '');
  const argb = hex.length === 6 ? 'FF' + hex : hex;
  const c = (index: number): number => parseInt(argb.substring(index, index + 2), 16) / 255;
  return [0, 0, 0, c(2), 0, 0, 0, 0, c(4), 0, 0, 0, 0, c(6), 0, 0, 0, 0, c(0), 0];
}

/**
 * [EN] An icon + title view to reuse or wrap (CollectionViewClassifyMenu's tags, CYLSearchViewController's bar items,
 *      CYLTableViewPlaceHolder's placeholders): an icon that plays an animation file through `animationBuilder`, its static
 *      image, a title beside or below it, an optional accessory with its own tap, and gestures on the whole item (tap, long
 *      press, drag). What shows, as on iOS and Android: the animation when a registered engine can play it; otherwise, while
 *      it loads and after it fails, the static image (`image` / `selectedImage`); the placeholder only when there is no
 *      static image. It is one accessibility element, or two when its accessory has a label (the accessory is then its own focus): the item's text is `itemTitle` (or `itemAccessibilityText`), its description
 *      `itemDescription` plus, while selected, `selectedDescription` (localized by the caller, like every text it shows).
 * [CN] 可复用或包装的图标 + 标题视图（CollectionViewClassifyMenu 的标签、CYLSearchViewController 的栏目、CYLTableViewPlaceHolder 的占位图）：
 *      通过 `animationBuilder` 播放动画文件的图标、其静态图片、位于旁边或下方的标题、带独立点击的可选附加图标，以及整个条目的手势（点击、长按、拖拽）。
 *      显示规则与 iOS、Android 相同：已注册的引擎能播放时显示动画；否则在加载期间与失败之后显示静态图片（`image` / `selectedImage`）；只有没有静态图片时
 *      才显示占位图。它是一个无障碍元素；附件有标签时为两个（附件是独立的焦点）：条目的文本为 `itemTitle`（或 `itemAccessibilityText`），描述为 `itemDescription` 加上选中状态。
 */
/**
 * [EN] Static helpers of the item as an exported class (an ArkUI struct has no static members; iOS `CYLAnimatedItemView.resolvedContentHorizontalInset` /
 *      `isAnimationEngineAvailable`): forwarders to what exists, so a host keeps no copy of the rules.
 * [CN] 条目的静态辅助函数，放在导出类上（ArkUI struct 没有静态成员；对应 iOS 的 `CYLAnimatedItemView.resolvedContentHorizontalInset` / `isAnimationEngineAvailable`）：
 *      转发到已有的实现，宿主不必保留规则的副本。
 */
export class CYLAnimatedItemStatics {
  /**
   * [EN] The content inset (vp) an item with `style` really applies for the explicit `itemContentHorizontalInset` (-1 = not set): the set value, else
   *      `CYLAnimatedItemLiquidGlassContentInset` for the drawn glass and 0 for flat (`CYLAnimatedItemBackgroundModifier.resolvedContentInset`).
   * [CN] 样式为 `style` 的条目对显式 `itemContentHorizontalInset`（-1 表示未设置）实际应用的内容间距（vp）：设置的值，否则绘制玻璃时为
   *      `CYLAnimatedItemLiquidGlassContentInset`，扁平时为 0（`CYLAnimatedItemBackgroundModifier.resolvedContentInset`）。
   */
  static resolvedContentHorizontalInset(explicit: number, style: CYLAnimatedItemBackgroundStyle): number {
    return CYLAnimatedItemBackgroundModifier.resolvedContentInset(style, explicit);
  }

  /**
   * [EN] Whether any animation engine is registered (`CYLAnimatedItemEngines.registeredTypes()` is not empty): false means every animation file shows
   *      its still image or the placeholder.
   * [CN] 是否注册了任何动画引擎（`CYLAnimatedItemEngines.registeredTypes()` 非空）：false 表示所有动画文件都显示静态图片或占位图。
   */
  static isAnimationEngineAvailable(): boolean {
    return CYLAnimatedItemEngines.registeredTypes().length > 0;
  }
}

let cylPausesWhileScrolling: boolean = false;
let cylScrollObserverNumber: number = 0;

/**
 * [EN] true: every animated item pauses while the user scrolls (the app reports the scrolling with `scrollStarted()` /
 *      `scrollStopped()` of a LifecycleController, or `cyl_reportScrollStarted()` of cyltabbar) and resumes afterwards. Read when
 *      an item appears. Module-level, because ArkTS keeps statics off structs. [CN] 为 true 时，用户滚动期间所有动画条目暂停，
 *      滚动结束后恢复。条目出现时读取。放在模块级，因为 ArkTS 不在 struct 上放静态成员。
 */
export function cylSetPausesWhileUserScrolls(enabled: boolean): void {
  cylPausesWhileScrolling = enabled;
}

export function cylPausesWhileUserScrolls(): boolean {
  return cylPausesWhileScrolling;
}

function cylNextScrollObserverNumber(): number {
  cylScrollObserverNumber += 1;
  return cylScrollObserverNumber;
}

@Component
export struct CYLAnimatedItemView {
  @Prop itemTitle: string = '';
  @Prop @Watch('cylDetectStaticImageKinds') image: ResourceStr = '';
  @Prop @Watch('cylDetectStaticImageKinds') selectedImage: ResourceStr = '';
  @Prop placeholderImage: ResourceStr = $r('app.media.cyl_animated_item_placeholder');
  @Prop @Watch('cylAnimationDidChange') animationUrl: string = '';
  @Prop @Watch('cylPlaybackDidChange') isItemSelected: boolean = false;
  /**
   * [EN] Playback speed of the animation, 1 by default (iOS / Android `animationSpeed`). [CN] 动画播放速度，默认 1（iOS / Android `animationSpeed`）。
   */
  @Prop @Watch('cylPlaybackDidChange') animationSpeed: number = 1;
  /**
   * [EN] Whether the animation repeats (iOS / Android `animationLoops`). [CN] 动画是否循环（iOS / Android `animationLoops`）。
   */
  @Prop @Watch('cylPlaybackDidChange') animationLoops: boolean = false;
  /**
   * [EN] Any change plays the animation again from progress 0 (declarative `restartAnimation`); see also `controller`.
   * [CN] 任何变化都会让动画从进度 0 重新播放（声明式的 `restartAnimation`）；另见 `controller`。
   */
  @Prop @Watch('cylPlaybackDidChange') animationRestartToken: number = 0;
  /**
   * [EN] Built (scripts/harmonyos-build.sh) and checked on the emulator (2026-12-19, entry ParityBatch1 page). Where the animation rests while the item is not selected, 0...1, 0 by default
   *      (iOS / Android `animationRestingProgress`). Applied by the default engine view.
   * [CN] 已编译（scripts/harmonyos-build.sh），并在模拟器上验证（2026-12-19，entry 的 ParityBatch1 页面）。条目未选中时动画停留的进度，0...1，默认 0（对应 iOS / Android `animationRestingProgress`）。
   *      由默认引擎视图应用。
   */
  @Prop @Watch('cylPlaybackDidChange') animationRestingProgress: number = 0;
  /**
   * [EN] Whether a play-once animation (`animationLoops` off) is replaced by the still image when it ends (iOS / Android
   *      `showsImageWhenAnimationEnds`): the animation is hidden and `selectedImage` / `image` (else the placeholder)
   *      shows. Off by default, so the last frame stays. The next play (a restart, a new selection) shows the animation
   *      again, and so do `stopAnimation()` and `showAnimationLastFrame()` of the controller; with an own `animationBuilder`
   *      they show it again (un-hide it), and move its player only when it registered `setHoldHandler`. Needs an engine that reports the end (`CYLAnimatedItemAnimationContext.onEnded`: the default Lottie, GIF, SVGA, PAG and Rive engine views, and Lottie, Rive and SVGA in cyltabbar; exception: the GIF last-resort path, an ArkUI `Image` of a cache copy, reports no end).
   * [CN] 只播放一次的动画（`animationLoops` 关闭）结束时是否换成静态图片（iOS / Android 的 `showsImageWhenAnimationEnds`）：隐藏动画，
   *      显示 `selectedImage` / `image`（没有时为占位图）。默认关闭，保留最后一帧。下一次播放（重播、重新选中）重新显示动画，控制器的 `stopAnimation()` 与 `showAnimationLastFrame()` 也会；使用自己的
   *      `animationBuilder` 时它们会重新显示动画（取消隐藏），仅当它注册了 `setHoldHandler` 时才移动其播放器。需要能报告结束的引擎
   *      （`CYLAnimatedItemAnimationContext.onEnded`：默认的 Lottie、GIF、SVGA、PAG 与 Rive 引擎视图，以及 cyltabbar 中的 Lottie、Rive 与 SVGA；例外：GIF 的最后手段路径（ArkUI `Image` 绘制缓存副本）不报告结束）。
   */
  @Prop @Watch('cylEndImageDidChange') showsImageWhenAnimationEnds: boolean = false;
  /**
   * [EN] Called when a play-once animation ends (iOS / Android `animationEndListener`). [CN] 只播放一次的动画结束时调用。
   */
  onAnimationEnd?: () => void;
  /**
   * [EN] Called when the animation file cannot be shown, with the file name or path as configured (`animationUrl` without its
   *      `#` options) and a short reason: "not found", "unreadable", "decode failed" or "engine library missing". Once per
   *      resource per item; the item shows its image or the placeholder as before.
   *      `CYLAnimatedItemEngines.resourceMissingListener` hears the same call. iOS and Android: `onResourceMissing`.
   * [CN] 动画文件无法显示时调用，参数为按配置给出的文件名或路径（`animationUrl` 去掉 `#` 选项）与简短原因："not found"、"unreadable"、
   *      "decode failed"、"engine library missing"。每个条目每个资源一次；条目仍显示图片或占位图。
   *      `CYLAnimatedItemEngines.resourceMissingListener` 收到同一次调用。
   */
  onResourceMissing?: CYLAnimatedItemResourceMissingCallback;
  private cylMissingReporter: CYLAnimatedItemMissingReporter = new CYLAnimatedItemMissingReporter();
  /** [EN] The still image replaces the ended animation. [CN] 静态图片替换了已结束的动画。 */
  @State cylShowsImageAfterEnd: boolean = false;
  private cylLastSelected: boolean = false;
  private cylLastLoops: boolean = false;
  private cylLastShowsLastFrame: boolean = false;
  private cylLastDrives: boolean = true;
  /** [EN] Optional imperative control (`restartAnimation()`). [CN] 可选的命令式控制（`restartAnimation()`）。 */
  controller?: CYLAnimatedItemController;
  @State private cylControllerRestarts: number = 0;
  @State private cylHoldToken: number = 0;
  @State private cylHoldProgress: number = 0;
  // [EN] `cylHoldToken` is 0 while no hold is outstanding; a new hold takes a number never used before.
  // [CN] 没有未结束的停住时 `cylHoldToken` 为 0；新的停住使用从未用过的数字。
  private cylHoldCounter: number = 0;
  private cylPlayState: CYLAnimatedItemPlayState = new CYLAnimatedItemPlayState();
  /** [EN] The engine view's replay (B23) and the token it last saw. [CN] 引擎视图的重播（B23）及其上次看到的标记。 */
  private cylRestartHandler?: () => void;
  private cylHoldRelay: CYLAnimatedItemHoldRelay = new CYLAnimatedItemHoldRelay();
  /** [EN] The outstanding hold shows the last frame. [CN] 尚未结束的停住显示最后一帧。 */
  private cylHoldLastFrame: boolean = false;
  private cylSetHoldHandler: (handler: (progress: number) => void) => void = (handler: (progress: number) => void) => {
    this.cylHoldRelay.register(handler, this.cylHoldToken !== 0 ? this.cylHoldProgress : undefined,
      cylAnimatedItemClampProgress(this.animationRestingProgress), this.cylOwnViewRests());
  };
  private cylLastRestartToken: number = 0;
  // [EN] The controller this item installed its seven closures in (`aboutToAppear`, `cylSetUpCountdown`) and those closures; `cylDetachController` (called by `cylTeardown`) acts on that controller, not on the `controller` prop, which may be another one by then.
  // [CN] 本条目向其安装七个闭包的控制器（`aboutToAppear`、`cylSetUpCountdown`）及这些闭包；`cylDetachController`（由 `cylTeardown` 调用）作用于该控制器，而不是此时可能已是另一个的 `controller` prop。
  private cylControllerLink: CYLAnimatedItemControllerLink = new CYLAnimatedItemControllerLink();
  private cylSetRestartHandler: (handler: () => void) => void = (handler: () => void) => {
    this.cylRestartHandler = handler;
  };
  // [EN] The item's badge (docs/Animated-Item-Badge-CrossPlatform.md, HarmonyOS phase 2), the iOS names: `badgeValue` undefined (the default) no badge, '' a
  //      dot, otherwise the text; `badgeAttributes` the style keys of `CYLBadgeAttributeKey`; `reservesBadgeSpace` reserves the badge's overhang when
  //      measuring (default false: the badge is not measured); `badgeAccessibilityLabel` the localized description read after the label. The badge is
  //      drawn by `CYLBadgeView` in the icon's own stack, never merged into an image. Built (scripts/harmonyos-build.sh) and `badgeValue` and `reservesBadgeSpace` checked on the emulator (2026-12-19, BadgeTags and ParityBatch1 pages); `badgeAttributes` and `badgeAccessibilityLabel` not compared.
  // [CN] item 的角标（docs/Animated-Item-Badge-CrossPlatform.md，鸿蒙阶段 2），使用 iOS 的名称：`badgeValue` 为 undefined（默认）无角标、'' 红点，其余为文字；
  //      `badgeAttributes` 为 `CYLBadgeAttributeKey` 的样式键；`reservesBadgeSpace` 在测量时预留角标伸出的部分（默认 false：不计入角标）；
  //      `badgeAccessibilityLabel` 为在标签之后朗读的本地化描述。角标由图标自己的 Stack 中的 `CYLBadgeView` 绘制，从不合成进图片。已编译（scripts/harmonyos-build.sh），`badgeValue` 与 `reservesBadgeSpace` 已在模拟器验证（2026-12-19，BadgeTags 与 ParityBatch1 页面）；`badgeAttributes` 与 `badgeAccessibilityLabel` 未比较。
  @Prop @Watch('cylBadgeDidChange') badgeValue: string | undefined = undefined;
  @Prop @Watch('cylBadgeDidChange') badgeAttributes: Record<string, Object> | undefined = undefined;
  @Prop reservesBadgeSpace: boolean = false;
  @Prop badgeAccessibilityLabel: string = '';
  @State cylBadge: CYLBadge = new CYLBadge();
  private cylAppliedBadgeKeys: string[] = [];
  /**
   * [EN] Called with the item's badge before it shows a `badgeValue`, for what `badgeAttributes` has no key for
   *      (`repeatCount`, `customAnimation`), as iOS and Android apps set it on the badge itself.
   * [CN] 条目的角标显示 `badgeValue` 之前调用，用于 `badgeAttributes` 没有对应键的设置（`repeatCount`、`customAnimation`），
   *      与 iOS、Android 的应用直接设置角标一致。
   */
  onBadgeWillShow?: (badge: CYLBadge) => void;
  @Prop isItemEnabled: boolean = true;
  @Prop axis: CYLAnimatedItemAxis = CYLAnimatedItemAxis.Horizontal;
  @Prop iconSize: number = 24;
  /**
   * [EN] The color of the static icon (`image` / `selectedImage` / the placeholder), as iOS tints template images: SVG
   *      and symbol images take it as their fill, bitmaps through an alpha-preserving color filter. '' (the default)
   *      keeps the image's own colors. A '#RRGGBB' / '#AARRGGBB' string tints bitmaps too; a resource color tints SVG
   *      only. [CN] 静态图标的颜色（如 iOS 的模板图着色）：SVG 与符号图作为填充色，位图通过保留透明度的颜色滤镜着色；''（默认）保留原色。
   */
  @Prop @Watch('cylTintDidChange') iconColor: ResourceColor = '';
  /**
   * [EN] The icon color while the item is selected (iOS / Android `selectedIconColor`); '' (the default) = not set: the selected item uses
   *      `iconColor`, as before. Takes part in the animation tint ("title", and a fixed tint on the selected item: see `animationTint`).
   * [CN] 条目选中时的图标颜色（iOS / Android 的 `selectedIconColor`）；''（默认）表示未设置：选中的条目使用 `iconColor`，与以往相同。
   *      参与动画着色（"title"，以及选中条目上的固定着色：见 `animationTint`）。
   */
  @Prop @Watch('cylTintDidChange') selectedIconColor: ResourceColor = '';
  /**
   * [EN] The icon color while the item is disabled (`isItemEnabled` false); '' = not set: the built-in disabled color (the iOS UIButton
   *      disabled look, as there is no SDK color for it). [CN] 条目不可用（`isItemEnabled` 为 false）时的图标颜色；'' 表示未设置：内置的禁用色
   *      （iOS UIButton 的禁用外观，SDK 没有对应颜色）。
   */
  @Prop @Watch('cylTintDidChange') disabledIconColor: ResourceColor = '';
  /**
   * [EN] The title color while selected; '' = not set: the built-in selected color (`sys.color.interactive_active`). `titleColor` ('' by
   *      default, the built-in label color `sys.color.font_primary`) is the normal one. Precedence of every color: the item's explicit value,
   *      then the stack's explicit one (`stackIconColor` ... below), then the built-in, evaluated at draw time with the app's color mode.
   * [CN] 选中时的标题颜色；'' 表示未设置：内置选中色（`sys.color.interactive_active`）。`titleColor`（默认 ''，内置标签色 `sys.color.font_primary`）为普通状态的颜色。
   *      所有颜色的优先级：条目显式值，其次堆叠的显式值（下面的 `stackIconColor` 等），最后是内置色，在绘制时按 App 的颜色模式求值。
   */
  @Prop @Watch('cylTintDidChange') selectedTitleColor: ResourceColor = '';
  /**
   * [EN] The animation rendering mode: 'automatic' (the default and "not set"), 'alwaysTemplate', 'alwaysOriginal'. It applies only while no
   *      animation tint is set: automatic tints a file detected as ONE color with the effective icon color (multi-color and undetectable files,
   *      and PAG / SVGA / Rive, keep their colors), alwaysTemplate always tints, alwaysOriginal never. Precedence: this property when not
   *      automatic, then the `renderingMode=` option of `animationUrl`, then the stack's.
   * [CN] 动画渲染模式：'automatic'（默认，即「未设置」）、'alwaysTemplate'、'alwaysOriginal'。仅在未设置动画着色时生效：automatic 用生效的图标颜色给检测为单色的文件着色
   *      （多色、无法检测的文件以及 PAG / SVGA / Rive 保持原色），alwaysTemplate 始终着色，alwaysOriginal 从不着色。优先级：本属性（不是 automatic 时），
   *      其次 `animationUrl` 的 `renderingMode=` 选项，最后是堆叠的。
   */
  @Prop @Watch('cylTintDidChange') animationRenderingMode: string = CYL_RENDERING_MODE_AUTOMATIC;
  /**
   * [EN] The stack's explicit colors (`CYLAnimatedItemStackView` fills them; a standalone item leaves them ''): used when the item's own is not set.
   * [CN] 堆叠的显式颜色（由 `CYLAnimatedItemStackView` 填写；独立使用的条目保持 ''）：条目自己的未设置时使用。
   */
  @Prop @Watch('cylTintDidChange') stackIconColor: ResourceColor = '';
  @Prop @Watch('cylTintDidChange') stackSelectedIconColor: ResourceColor = '';
  @Prop @Watch('cylTintDidChange') stackDisabledIconColor: ResourceColor = '';
  @Prop @Watch('cylTintDidChange') stackTitleColor: ResourceColor = '';
  @Prop @Watch('cylTintDidChange') stackSelectedTitleColor: ResourceColor = '';
  @Prop @Watch('cylTintDidChange') stackAnimationRenderingMode: string = CYL_RENDERING_MODE_AUTOMATIC;
  /** [EN] The detection of the animation file (one color or not), filled asynchronously. [CN] 动画文件的检测结果（是否单色），异步填写。 */
  @State cylColorKind: string = CYL_COLOR_COUNT_UNKNOWN;
  // [EN] Grows when a static image's detection finishes, so the icon is drawn again. [CN] 静态图片检测完成时递增，使图标重新绘制。
  @State cylStaticKindRevision: number = 0;
  /**
   * [EN] Whether the static image follows the rendering mode as an animation does: with no explicit `iconColor`, `automatic` draws a one-color
   *      resource image in the icon color (visible in Dark Mode), `alwaysTemplate` any image, `alwaysOriginal` never; a multi-color image keeps its
   *      colors. A host that colors its own icon (the tab bar) passes false.
   * [CN] 静态图片是否像动画一样遵循渲染方式：没有显式 `iconColor` 时，`automatic` 用图标颜色绘制单色资源图片（深色模式下可见），
   *      `alwaysTemplate` 绘制任何图片，`alwaysOriginal` 从不；多色图片保持原色。自行为图标着色的宿主（TabBar）传 false。
   */
  tintsStaticImageAutomatically: boolean = true;
  /**
   * [EN] The background: `flat` (default) fills the view with `itemBackgroundColor`; `liquidGlass` draws Liquid Glass (a blur
   *      with the tint `itemBackgroundColor`) clipped to `itemCornerRadius`; where `CYLLiquidGlass.isActive()` is false the style
   *      is ignored and the view stays flat. Setting any `item…` background property makes the view draw its background, corner
   *      radius and border (the countdown style keeps its own). Same names as iOS and Android.
   * [CN] 背景：`flat`（默认）用 `itemBackgroundColor` 填充；`liquidGlass` 绘制液态玻璃（带 `itemBackgroundColor` 着色的模糊），按
   *      `itemCornerRadius` 裁剪；`CYLLiquidGlass.isActive()` 为 false 时忽略该样式，保持扁平。设置任一 `item…` 背景属性后，视图绘制其
   *      背景、圆角与边框（倒计时样式保持自己的外观）。与 iOS、Android 同名。
   */
  @Prop itemBackgroundStyle: CYLAnimatedItemBackgroundStyle = CYLAnimatedItemBackgroundStyle.flat;
  /** [EN] The solid fill when flat, the glass tint when liquid glass; '' for none. A liquid glass color with alpha 0 ('#00000000', `Color.Transparent`) draws the default frosted tint, as ''. [CN] 扁平时的纯色填充，液态玻璃时的着色；'' 表示无。液态玻璃的颜色透明度为 0（'#00000000'、`Color.Transparent`）时使用默认的磨砂着色，与 '' 相同。 */
  @Prop itemBackgroundColor: ResourceColor = '';
  /**
   * [EN] The corner radius in vp: a larger value than half the height is a capsule (the platform clamps), 0 is square. -1 (the
   *      default) is not set: the Liquid Glass style is a capsule, so a host gets a capsule without setting anything and customizes
   *      it by setting this property; the flat style is square.
   * [CN] 圆角半径（vp）：大于半高的值为胶囊（平台会截断），0 为直角。-1（默认）表示未设置：液态玻璃样式为胶囊，宿主无需设置任何属性即可得到
   *      胶囊，要自定义时设置此属性即可；扁平样式为直角。
   */
  @Prop itemCornerRadius: number = -1;
  /**
   * [EN] The space between the outer border and the content on the left and right, in vp, on top of the padding. -1 (the default) is not set:
   *      the drawn Liquid Glass gets `CYLAnimatedItemLiquidGlassContentInset` (a capsule's round ends take room from the content), flat gets 0 (the
   *      view looks as before); 0 or more is explicit, also 0 on glass. The partner of `itemCornerRadius`: the same condition decides both.
   * [CN] 外侧边框与内容之间左右的间距（vp），叠加在 padding 之上。-1（默认）表示未设置：绘制液态玻璃时取 `CYLAnimatedItemLiquidGlassContentInset`
   *      （胶囊圆端会占去内容空间），扁平为 0（与以往相同）；0 及以上为显式值，玻璃上也可为 0。与 `itemCornerRadius` 一一对应：由同一条件决定两者。
   */
  @Prop itemContentHorizontalInset: number = -1;
  /** [EN] The border width in vp. [CN] 边框宽度（vp）。 */
  @Prop itemBorderWidth: number = 0;
  /** [EN] The border color; '' for none. [CN] 边框颜色；'' 表示无。 */
  @Prop itemBorderColor: ResourceColor = '';
  /**
   * [EN] The share of the color's alpha that tints a Liquid Glass: -1 (the default) is 0.75; 1 uses the color as it is (a selected tag keeps its
   *      full color, still glass). [CN] 颜色透明度中用于给液态玻璃着色的比例：-1（默认）为 0.75；1 表示按原色（选中的标签保持完整颜色，仍是玻璃）。
   */
  @Prop itemGlassTintAlpha: number = -1;
  /**
   * [EN] The color the animation is drawn in, as one color, like a tinted template image (iOS / Android
   *      `CYLTabBarAnimationOptionTint`); '' keeps the file's own colors. Any engine: a layer of this color is
   *      composited "source in" over the engine view, in its own offscreen group, so the shape takes the color and its
   *      alpha (a 60 % white tint draws a 60 % white icon, as Android's SRC_IN; "source atop" kept a white icon white).
   * [CN] 动画以单一颜色绘制时使用的颜色，与着色的模板图片一致（iOS / Android 的 `CYLTabBarAnimationOptionTint`）；'' 保留文件自身的颜色。
   *      适用于任何引擎：在引擎视图上方以 "source in" 合成一层该颜色，位于独立的离屏组中，因此图形取该颜色及其透明度（60% 白色的着色绘制出
   *      60% 白色的图标，与 Android 的 SRC_IN 一致；"source atop" 会让白色图标保持白色）。
   */
  @Prop animationTintColor: ResourceColor = '';
  /**
   * [EN] The unified animation tint, the same names and values as Rive's `tint` option (iOS `CYLTabBarAnimationOptionTint`): "title" draws
   *      the animation like a template image in the item's icon color (`selectedIconColor` when selected, else `iconColor`, else no tint);
   *      "#RRGGBB" / "#RRGGBBAA" (8 digits are always RRGGBBAA) draws it in that fixed color; the selected item takes its `selectedIconColor`
   *      when it has one; invalid text and '' (the default) are not set. A set value overrides the `tint` option of the animation source
   *      (`file#tint=title`); unset uses the option, and without one the file keeps its own colors. Without an icon color there is
   *      nothing to draw "title" in: no automatic recolor. Any engine, through the same layer as `animationTintColor` (which, when set,
   *      wins as the already resolved color). Reactive: setting or clearing it after the file loaded redraws.
   * [CN] 统一的动画着色，名称与取值同 Rive 的 `tint` 选项（iOS `CYLTabBarAnimationOptionTint`）："title" 像模板图片一样用条目的图标颜色
   *      （选中时为 `selectedIconColor`，否则 `iconColor`，都没有则不着色）绘制动画；"#RRGGBB" / "#RRGGBBAA"（8 位始终是 RRGGBBAA）用该固定颜色
   *      绘制，选中的条目有 `selectedIconColor` 时使用它；无效文本与 ''（默认）表示未设置。设置后覆盖动画来源的 `tint` 选项（`file#tint=title`）；未设置则使用该选项，
   *      都没有时文件保持自身颜色。没有图标颜色时 "title" 无颜色可用：不自动改色。适用于任何引擎，使用与 `animationTintColor` 相同的着色层
   *      （后者设置时作为已解析的颜色优先）。响应式：文件加载后设置或清除都会重绘。
   */
  @Prop @Watch('cylTintDidChange') animationTint: string = '';
  /**
   * [EN] The dark-mode color of a fixed `animationTint` ("#RRGGBB" / "#RRGGBBAA"; Rive's `darkTint` option); not needed for "title". A set
   *      value overrides the `darkTint` option of the source. The mode is the app's (`cyl_colorMode` in AppStorage, set by cyltabbar's
   *      `cyl_updateColorMode`; the system dark / light mode when unset).
   * [CN] 固定 `animationTint` 在深色模式下的颜色（"#RRGGBB" / "#RRGGBBAA"；Rive 的 `darkTint` 选项）；"title" 不需要。设置后覆盖来源的
   *      `darkTint` 选项。模式取自 App（AppStorage 中的 `cyl_colorMode`，由 cyltabbar 的 `cyl_updateColorMode` 设置；未设置时跟随系统深浅色）。
   */
  @Prop @Watch('cylTintDidChange') animationDarkTint: string = '';
  /** [EN] The app's color mode ('dark' / 'light'), the key cyltabbar's `CYLColorModeStorageKey` names. [CN] App 的颜色模式。 */
  /**
   * [EN] The stack defaults (`CYLAnimatedItemStackView` fills them; a standalone item leaves them ''): the effective value is the item's own
   *      property when set, else this one. Resolved here, so a change of either re-resolves the item.
   * [CN] 堆叠的默认值（由 `CYLAnimatedItemStackView` 填写；独立使用的条目保持 ''）：生效值为条目自己的属性（已设置时），否则为这里的值。在此解析，
   *      任一变化都会重新解析。
   */
  @Prop @Watch('cylTintDidChange') stackAnimationTint: string = '';
  @Prop @Watch('cylTintDidChange') stackAnimationDarkTint: string = '';
  /**
   * [EN] The SUBCLASS-EXPLICIT colours (iOS `setSubclassTitleColor(_:for:)` / `setSubclassIconColor(_:for:)`; an ArkUI struct cannot be subclassed, so a
   *      wrapper hands them in here): per state, undefined = not set. They count as explicit (adapted on drawn dark glass: title 4.5:1, icon and animation
   *      tint 3:1) and are NEVER written into the integrator's own `titleColor` / `iconColor` ... A missing selected value falls back to the normal one;
   *      the disabled one has no fallback. Precedence: own > subclass-explicit > stack > subclass built-in > component built-in.
   * [CN] 子类显式颜色（iOS `setSubclassTitleColor(_:for:)` / `setSubclassIconColor(_:for:)`；ArkUI struct 不能被继承，所以由包装组件传入）：按状态，undefined 表示未设置。
   *      视为显式颜色（深色绘制玻璃上适配：标题 4.5:1，图标与动画着色 3:1），从不写入集成方自己的 `titleColor` / `iconColor` 等。缺少选中值时回退到普通值；
   *      禁用值没有回退。优先级：自己的 > 子类显式 > 堆叠 > 子类内置 > 组件内置。
   */
  @Prop @Watch('cylTintDidChange') subclassTitleColor: ResourceColor | undefined = undefined;
  @Prop @Watch('cylTintDidChange') subclassSelectedTitleColor: ResourceColor | undefined = undefined;
  @Prop @Watch('cylTintDidChange') subclassDisabledTitleColor: ResourceColor | undefined = undefined;
  @Prop @Watch('cylTintDidChange') subclassIconColor: ResourceColor | undefined = undefined;
  @Prop @Watch('cylTintDidChange') subclassSelectedIconColor: ResourceColor | undefined = undefined;
  @Prop @Watch('cylTintDidChange') subclassDisabledIconColor: ResourceColor | undefined = undefined;
  /**
   * [EN] The SUBCLASS BUILT-IN level (iOS `applyTitleTintColor` / `applyIconTintColor`): the colour a subclass wants when nobody set an explicit one, normal
   *      and selected (a missing selected one falls back to the normal one); undefined = not set (the component built-in applies). Adapted on drawn dark
   *      glass like the explicit levels, but not for the disabled look (a disabled item uses the component's disabled colour).
   * [CN] 子类内置层（iOS `applyTitleTintColor` / `applyIconTintColor`）：没有人设置显式颜色时子类想要的颜色，普通与选中（缺少选中值时回退到普通值）；undefined 表示未设置
   *      （使用组件内置）。与显式层一样在深色绘制玻璃上适配，但禁用外观除外（禁用的条目使用组件的禁用颜色）。
   */
  @Prop @Watch('cylTintDidChange') builtInTitleColor: ResourceColor | undefined = undefined;
  @Prop @Watch('cylTintDidChange') builtInSelectedTitleColor: ResourceColor | undefined = undefined;
  @Prop @Watch('cylTintDidChange') builtInIconColor: ResourceColor | undefined = undefined;
  @Prop @Watch('cylTintDidChange') builtInSelectedIconColor: ResourceColor | undefined = undefined;
  /**
   * [EN] The subclass built-in colour of the DISABLED look (title / icon); undefined (default) uses the component's disabled colour. Never adapted (the disabled
   *      look is not), like the component's. Requested by CollectionViewClassifyMenu for its tags (2026-11-27).
   * [CN] 禁用外观的子类内置颜色（标题 / 图标）；undefined（默认）使用组件的禁用颜色。与组件的一样从不适配（禁用外观不适配）。CollectionViewClassifyMenu 为其标签请求（2026-11-27）。
   */
  @Prop @Watch('cylTintDidChange') builtInDisabledTitleColor: ResourceColor | undefined = undefined;
  @Prop @Watch('cylTintDidChange') builtInDisabledIconColor: ResourceColor | undefined = undefined;
  /**
   * [EN] The background while the item is pressed and enabled (iOS `itemHighlightedBackgroundColor`); undefined (default) = no pressed look. A flat item
   *      draws it as the fill, a drawn Liquid Glass as its tint. The look ends when the finger lifts, when a drag begins and when a long press is
   *      reported, as iOS cancels the control's touch then.
   * [CN] 条目被按下且可用时的背景（iOS `itemHighlightedBackgroundColor`）；undefined（默认）表示没有按下外观。扁平条目作为填充色，绘制的液态玻璃作为着色。手指抬起、拖动开始或长按上报时按下外观结束，与 iOS 此时取消控件的触摸一致。
   */
  @Prop itemHighlightedBackgroundColor: ResourceColor | undefined = undefined;
  /**
   * [EN] The alpha of the animation while the item is disabled (iOS `itemDisabledAnimationAlpha`); undefined (default) = 1.
   * [CN] 条目禁用时动画的透明度（iOS `itemDisabledAnimationAlpha`）；undefined（默认）表示 1。
   */
  @Prop itemDisabledAnimationAlpha: number | undefined = undefined;
  /**
   * [EN] true: a selected item shows the last frame of its animation instead of playing it (iOS `showsLastFrameWhenSelected`); an explicit restart still plays.
   *      Off by default. The default engine view applies it (a custom `animationBuilder` reads `CYLAnimatedItemAnimationContext.selected` itself).
   * [CN] true：选中的条目显示动画的最后一帧而不是播放（iOS `showsLastFrameWhenSelected`）；显式重播仍会播放。默认关闭。默认引擎视图应用它
   *      （自定义 `animationBuilder` 自己读取 `CYLAnimatedItemAnimationContext.selected`）。
   */
  @Prop @Watch('cylPlaybackDidChange') showsLastFrameWhenSelected: boolean = false;
  /**
   * [EN] true: `selectedImage` shows only while the item is selected AND enabled (iOS `disabledWinsImage`); off by default (selected wins).
   * [CN] true：只有条目选中且可用时才显示 `selectedImage`（iOS `disabledWinsImage`）；默认关闭（选中优先）。
   */
  @Prop disabledWinsImage: boolean = false;
  /**
   * [EN] iOS `showsOutlineWhenIncreaseContrast` / `respectsReduceMotion` (default false), kept for API parity so a host (ClassifyMenu's tags) can turn them on.
   *      No effect on HarmonyOS today: the SDK has no public API to READ the system high-contrast setting (`text.setTextHighContrast` only sets the app's own
   *      rendering), and the only animation-scale signal, `settings.display.ANIMATOR_DURATION_SCALE`, is deprecated since API 21. Like Android below API 34.
   * [CN] iOS 的 `showsOutlineWhenIncreaseContrast` / `respectsReduceMotion`（默认 false），为 API 一致性保留，宿主（ClassifyMenu 的标签）可以打开。目前在鸿蒙上不起作用：
   *      SDK 没有「读取」系统高对比度设置的公开 API（`text.setTextHighContrast` 只设置应用自己的渲染），唯一的动画缩放信号 `settings.display.ANIMATOR_DURATION_SCALE`
   *      自 API 21 起已弃用。与 Android API 34 以下相同。
   */
  @Prop showsOutlineWhenIncreaseContrast: boolean = false;
  @Prop respectsReduceMotion: boolean = false;
  /** [EN] The item is being pressed (only tracked with `itemHighlightedBackgroundColor`). [CN] 条目正被按下（仅在设置了 `itemHighlightedBackgroundColor` 时跟踪）。 */
  @State private cylPressed: boolean = false;
  @State private cylGlassHeld: boolean = false;
  @State private cylGlassLight: number = 0;
  @State private cylGlassScaleX: number = 1;
  @State private cylGlassScaleY: number = 1;
  @State private cylGlassPullX: number = 0;
  @State private cylGlassPullY: number = 0;
  @State private cylGlassTouchX: number = 0;
  @State private cylGlassTouchY: number = 0;
  @State private cylGlassWidth: number = 0;
  @State private cylGlassHeight: number = 0;
  private cylGlassDownX: number = 0;
  private cylGlassDownY: number = 0;
  // [EN] The item's and the title's height (vp), read only for a TopTrailing accessory, which needs them to stay inside the item. Always written: `onSizeChange` does not fire again when only the placement changes.
  // [CN] 条目与标题的高度（vp），仅供 TopTrailing 附件读取：它据此留在条目内。始终写入：仅改变位置时 `onSizeChange` 不会再次触发。
  @State private cylItemHeight: number = 0;
  @State private cylTitleHeight: number = 0;
  /**
   * [EN] INTERNAL, not API (a host never sets these; `CYLAnimatedItemStackView` does for the dividers it owns): `cylInternalDivider` makes this
   *      item view a divider: no icon, title, animation or badge, ONE line 1 vp thick and `cylInternalDividerLength` long (vertical when
   *      `cylInternalDividerVertical`), centered; no taps, hidden from the screen reader. The color goes through the same pipeline as
   *      every item: `cylInternalDividerColor` (the stack's `dividerColor`) as it is; else the effective normal `iconColor` at alpha 0.3;
   *      else the separator color; resolved with the app's color mode (`cyl_colorMode`), so a light / dark switch re-resolves it.
   * [CN] 内部使用，非 API（宿主从不设置；由 `CYLAnimatedItemStackView` 为其拥有的分隔线设置）：`cylInternalDivider` 使该条目视图成为分隔线：没有图标、
   *      标题、动画、角标，只画一条粗 1 vp、长 `cylInternalDividerLength` 的线（`cylInternalDividerVertical` 时为竖线），居中；不接收点击，对读屏隐藏。
   *      颜色走与所有条目相同的流程：`cylInternalDividerColor`（堆叠的 `dividerColor`）原样使用；否则为生效的普通 `iconColor` 加透明度 0.3；再否则为分隔色；
   *      按 App 的颜色模式（`cyl_colorMode`）解析，深浅色切换时重新解析。
   */
  @Prop cylInternalDivider: boolean = false;
  @Prop cylInternalDividerColor: string = '';
  @Prop cylInternalDividerLength: number = CYL_ANIMATED_ITEM_DIVIDER_LENGTH;
  @Prop cylInternalDividerVertical: boolean = false;
  /** [EN] 'dark' or 'light' draws this item that way whatever the color mode; '' follows it. [CN] 'dark' 或 'light' 使本条目无论颜色模式如何都按该样式绘制；'' 跟随颜色模式。 */
  @Prop @Watch('cylTintDidChange') userInterfaceStyle: string = '';
  @StorageProp('cyl_colorMode') @Watch('cylTintDidChange') private cylExplicitColorMode: string = '';
  @StorageProp('colorMode') @Watch('cylTintDidChange') private cylSystemColorMode: number = ColorMode.LIGHT;
  private cylTintSource: CYLAnimatedItemSource | undefined = undefined;
  /**
   * [EN] The gap in vp between the icon and the title, and between an inline accessory and the rest (iOS `spacing`,
   *      Android `spacingDp`, the mini program's `titleSpacing`). Bug B21: it was declared but never read.
   * [CN] 图标与标题之间、行内附件与其余内容之间的间距（vp）（iOS `spacing`、Android `spacingDp`、小程序 `titleSpacing`）。问题 B21：此前声明了却从未使用。
   */
  @Prop spacing: number = 4;
  /**
   * [EN] The most lines of the title: 1 (the default) is one line with an ellipsis, 0 has no limit (as the mini
   *      program's `titleLines`). [CN] 标题的最大行数：1（默认）为单行加省略号，0 不限（与小程序的 `titleLines` 相同）。
   */
  @Prop titleLines: number = 1;
  @Prop titleFontSize: number = 14;
  @Prop @Watch('cylTintDidChange') titleColor: ResourceColor = '';
  @Prop accessoryImage: ResourceStr = '';
  @Prop accessoryText: string = '';
  @Prop accessoryAccessibilityText: string = '';
  @Prop accessoryPlacement: CYLAnimatedItemAccessoryPlacement = CYLAnimatedItemAccessoryPlacement.Trailing;
  @Prop @Watch('cylDragEnabledDidChange') isDragEnabled: boolean = false;
  /**
   * [EN] Layout props (iOS `alignment`, `contentInsets`, `accessorySize`, `iconHidden`, `dragMovesView`); an earlier version was built and checked
   *      on the x86_64 emulator by `ParityBatch3.test`, left-to-right only. The content inset, accessory size and `iconHidden` badge rules as
   *      they are now, and the right-to-left case, passed in `ohosTest` on `7dab8bf71`. `alignment`: `CYLAnimatedItemAlignment.Center` (0, default) or `.Leading` (1, against the leading edge, visible
   *      when the item is wider than its content; Leading uses the start edge, `ItemAlign.Start` / `FlexAlign.Start`, which ArkUI resolves by the layout
   *      direction, while the content insets are physical left and right edges, as iOS; not run in a right-to-left layout). `contentInset…` (vp, not set by default):
   *      with none set an item that is not `isBare` has its fixed padding (4; countdown 8 top and bottom, 12 left and right) and a height of at least 44
   *      (`isBare`: no padding, no minimum); with any one set (0 included) the four insets are the whole margin, unset ones 0, and there is no minimum
   *      height, as iOS; a height the host sets with `.height()` does not reach a horizontal item, so the item is as high as its content plus the top
   *      and bottom insets, while iOS fills the host's height (read from the ArkUI pages, not run); negative, NaN or infinite count as 0.
   *      On a bare icon they add to the icon's size. `accessoryWidth` / `accessoryHeight` (vp, default 18): 0 draws no picture and, for the width,
   *      drops `spacing`, a negative counts as 0, NaN or infinite as 18; the box of a picture, and so its tap area, is
   *      that size, as iOS; a text accessory keeps at least 44 x 44 (ran in `ohosTest` on `7dab8bf71`). `accessoryPlacement`: `Leading` and `Trailing`
   *      sit at the left or right edge of the item on both axes (mirrored in right-to-left) and the icon and title are aligned in the rest;
   *      `TopTrailing` is centred on the icon's top trailing corner, adds no size, keeps its top inside the item, lies under the badge and stays
   *      when the icon is hidden, as iOS, also on a title without an icon (ran in `ohosTest` on `7dab8bf71`). `iconHidden` hides the icon and the badge (also a badge on the title of an item without an icon) but keeps their size
   *      and place (another view can sit there).
   *      `dragMovesView` makes the item follow a drag (needs `isDragEnabled`) and spring back when it ends (200 ms ease-in-out); it is read
   *      on every move and at the end, as iOS. With Reduce Motion iOS puts the item back without animation, while here the spring back stays animated:
   *      no public API reads the setting before API 23 (`accessibility.isAnimationReduceEnabledSync()`); the owner accepted this difference on
   *      2026-12-24. The spring back and the switching during a drag passed in `ohosTest` on `7dab8bf71`.
   * [CN] 布局属性（iOS 的 `alignment`、`contentInsets`、`accessorySize`、`iconHidden`、`dragMovesView`）；较早的版本已编译并由 `ParityBatch3.test` 在 x86_64 模拟器上验证，仅限从左到右。当前的内容内边距、附件尺寸与 `iconHidden` 角标规则以及从右到左的用例已随 `7dab8bf71` 的 `ohosTest` 运行。
   *      `alignment`：`CYLAnimatedItemAlignment.Center`（0，默认）或 `.Leading`（1，靠前缘，条目比内容宽时可见；Leading 用起始边，即 `ItemAlign.Start` / `FlexAlign.Start`，ArkUI 按布局方向解析，
   *      而内容内边距是物理的左、右边，与 iOS 一致；未在从右到左的布局中运行）。`contentInset…`（vp，默认不设置）：一个都不设置时，非 `isBare` 条目使用固定内边距
   *      （4；倒计时上下 8、左右 12）且高度至少为 44（`isBare` 没有内边距，也没有最小高度）；设置任一个（包括 0）后，这四个内边距就是全部边距，未设置的为 0，也没有最小高度，与 iOS 一致；
   *      宿主用 `.height()` 设置的高度不会传到横排条目，条目高度是内容加上下内边距，而 iOS 会填满宿主高度（读自 ArkUI 文档，未运行）；
   *      负数、NaN 或无穷大按 0。纯图标条目上它们加到图标尺寸之外。`accessoryWidth` / `accessoryHeight`（vp，默认 18）：0 不绘制图片，宽度为 0 时还去掉
   *      `spacing`，负数按 0，NaN 或无穷大按 18；图片附件的框（即点击区域）就是该尺寸，与 iOS 一致；文字附件至少 44 x 44（已随 `7dab8bf71` 的 `ohosTest` 运行）。`accessoryPlacement`：`Leading` 与 `Trailing` 在两个轴向上都位于条目的左或右边缘
   *      （从右到左时镜像），图标与标题在剩余空间内对齐；`TopTrailing` 居中于图标的尾部上角，不占尺寸，顶部留在条目内，位于角标之下，图标隐藏时保留，与 iOS 一致，没有图标的标题也是如此（已随 `7dab8bf71` 的 `ohosTest` 运行）。`iconHidden` 隐藏图标与角标
   *      （包括没有图标的条目标题上的角标），但保留它们的大小与位置（可放置其他视图）。
   *      `dragMovesView` 让条目跟随拖动（需要 `isDragEnabled`），结束后回弹（200 ms ease-in-out）；它在每次移动和结束时读取，与 iOS 一致。开启「减弱动态效果」时 iOS 回位不做动画，这里回弹仍做动画：API 23 之前没有读取该设置的公开 API
   *      （`accessibility.isAnimationReduceEnabledSync()`）；所有者于 2026-12-24 接受了这一差异。回弹与拖动中切换已随 `7dab8bf71` 的 `ohosTest` 运行。
   */
  @Prop alignment: CYLAnimatedItemAlignmentValue = 0;
  @Prop contentInsetTop: number | undefined = undefined;
  @Prop contentInsetBottom: number | undefined = undefined;
  // [EN] `contentInsetLeft` and `contentInsetRight` are the physical left and right edges (the code does not mirror them); it has not been run in a right-to-left layout. [CN] `contentInsetLeft` 与 `contentInsetRight` 是物理的左、右边（代码不做镜像）；没有在从右到左的布局中运行过。
  @Prop contentInsetLeft: number | undefined = undefined;
  @Prop contentInsetRight: number | undefined = undefined;
  @Prop accessoryWidth: number = CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE;
  @Prop accessoryHeight: number = CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE;
  @Prop iconHidden: boolean = false;
  @Prop dragMovesView: boolean = false;
  @State private cylDragging: boolean = false;
  @State private cylDragX: number = 0;
  @State private cylDragY: number = 0;
  /**
   * [EN] The look: plain (default) or a countdown button (iOS `itemStyle`). Set the `countdown…` props, then call
   *      `controller.startCountdown()` (or set `startsCountdownOnTap`). The end is a time read from the local clock, so the
   *      seconds in the background count (FIX: issue #1 of SMSCodeButton); a clock past the longest duration, or set back to
   *      before the start, closes it; `countdownCacheKey` keeps it across a restart. While it runs the item is disabled.
   * [CN] 样式：普通（默认）或倒计时按钮（对应 iOS 的 `itemStyle`）。设置 `countdown…` prop 后调用 `controller.startCountdown()`
   *      （或设置 `startsCountdownOnTap`）。结束是从本地时钟读取的时间点，因此后台的秒数计入（修复 SMSCodeButton 的 issue #1）；时钟超过最长时长
   *      或被调回到开始之前时关闭；`countdownCacheKey` 使其在重启后继续。倒计时中条目不可用。
   */
  @Prop @Watch('cylItemStyleDidChange') itemStyle: CYLAnimatedItemStyle = CYLAnimatedItemStyle.Plain;
  /** [EN] The length in seconds, 60 by default. [CN] 总时长（秒），默认 60。 */
  @Prop countdownDuration: number = 60;
  /** [EN] The title before it starts (the default text is English; pass the app's localized text). [CN] 开始前的标题（默认文本为英文；请传入 App 本地化后的文本）。 */
  @Prop countdownIdleTitle: string = 'Get code';
  /** [EN] The title while counting: a format with one `%d` (or `%ld`), the seconds left. [CN] 倒计时中的标题：带一个 `%d`（或 `%ld`，剩余秒数）的格式。 */
  @Prop countdownRunningTitleFormat: string = '%d s left';
  /** [EN] The title once the time is up. [CN] 时间到之后的标题。 */
  @Prop countdownFinishedTitle: string = 'Resend';
  /** [EN] The icon while counting (e.g. a clock); '' keeps `image`. [CN] 倒计时中的图标（例如时钟）；'' 时保持 `image`。 */
  @Prop countdownImage: ResourceStr = '';
  /** [EN] The title color while counting. [CN] 倒计时中的标题颜色。 */
  @Prop countdownRunningTitleColor: ResourceColor = '#999999';
  /** [EN] The border color while it is not counting. [CN] 非倒计时状态下的边框颜色。 */
  @Prop countdownBorderColor: ResourceColor = '#07C160';
  /** [EN] Whether a tap starts the countdown after `onItemTap` (off by default). [CN] 点击是否在 `onItemTap` 之后开始倒计时（默认关闭）。 */
  @Prop startsCountdownOnTap: boolean = false;
  /**
   * [EN] A key that keeps the running countdown in the app's preferences, so a new item with the same key takes it up again
   *      after the app was ended in the background; '' keeps nothing. One key per thing counted, e.g. one per phone number.
   * [CN] 把运行中的倒计时保存到 App preferences 的 key，使 App 在后台被结束后，相同 key 的新条目接续倒计时；'' 表示不保存。
   *      每个被计时的对象一个 key，例如每个手机号一个。
   */
  @Prop @Watch('cylCountdownKeyDidChange') countdownCacheKey: string = '';
  /** [EN] The clock in epoch millis, for tests; undefined is `Date.now()`. [CN] 以 epoch 毫秒计的时钟，供测试使用；undefined 为 `Date.now()`。 */
  countdownClock?: () => number;
  onCountdownStart?: () => void;
  onCountdownTick?: (remainingSeconds: number) => void;
  onCountdownFinish?: () => void;
  @State private cylCountdownState: number = 0;
  @State private cylCountdownSeconds: number = 0;
  private cylCountdown?: CYLAnimatedItemCountdown;
  private cylCountdownTimer: number = -1;
  private cylForegroundCallback: ApplicationStateChangeCallback = {
    onApplicationForeground: () => {
      this.cylCountdown?.refresh();
    },
    onApplicationBackground: () => {
    }
  };
  @Prop itemAccessibilityText: string = '';
  @Prop itemDescription: string = '';
  @Prop selectedDescription: string = '';
  @Prop itemId: string = '';
  /**
   * [EN] Embedded in a host that is the touch target and the accessibility element (the tab bar's icon): no padding, no
   *      minimum height, no gestures and hidden from screen readers. [CN] 嵌入在作为触摸目标与无障碍元素的宿主中（TabBar 的图标）：
   *      无内边距、无最小高度、无手势，并对读屏隐藏。
   */
  @Prop isBare: boolean = false;
  /**
   * [EN] Sized by its content in both directions (B29), as in a stack (`CYLAnimatedItemStackView`); otherwise (default)
   *      the item fills its parent's width (a horizontal item, a Row `Flex` without a size, by itself; a vertical item through a width of
   *      100% of the parent, see the width rule in the item's `build`), which suits a tag in a fixed-size cell.
   * [CN] 两个方向都按内容决定尺寸（B29），用于堆叠（`CYLAnimatedItemStackView`）；否则（默认）条目填满父组件的宽度（横排条目即未设置尺寸的
   *      Row `Flex` 自身填满；竖排条目通过父组件 100% 的宽度，见条目 `build` 中的宽度规则），适合固定尺寸单元格中的标签。
   */
  @Prop sizesToContent: boolean = false;
  @State animationLoaded: boolean = false;
  @State animationFailed: boolean = false;
  /**
   * [EN] The engine view of the animation. Default: the view an engine registered for the file's type
   *      (`CYLAnimatedItemEngineViews`: GIF and SVGA in this module, Lottie, PAG and Rive in cylanimateditem_lottie,
   *      cylanimateditem_pag and cylanimateditem_rive), which plays by the item's selection and playback. An app or library
   *      with its own engine views passes them here instead.
   * [CN] 动画的引擎视图。默认：引擎为文件类型注册的视图（`CYLAnimatedItemEngineViews`：本模块的 GIF 与 SVGA，cylanimateditem_lottie、
   *      cylanimateditem_pag、cylanimateditem_rive 中的 Lottie、PAG 与 Rive），按条目的选中状态与播放设置播放。有自己引擎视图的 App 或库
   *      在这里传入。
   */
  @BuilderParam animationBuilder: (context: CYLAnimatedItemAnimationContext) => void = this.cylEngineAnimation;
  /**
   * [EN] true (default): the default engine view plays its animation by the item's selection and playback. false: the host
   *      drives the player it gets in `onAnimationPlayer` (play, stop at a progress, speed, loop), as
   *      CollectionViewClassifyMenu's tags do.
   * [CN] true（默认）：默认引擎视图按条目的选中状态与播放设置播放动画。false：宿主驱动它在 `onAnimationPlayer` 中得到的播放器（播放、停在某进度、
   *      速度、循环），如 CollectionViewClassifyMenu 的标签。
   */
  @Prop @Watch('cylPlaybackDidChange') drivesAnimationPlayback: boolean = true;
  /**
   * [EN] The default engine view's player once it plays the file, undefined when it goes away.
   * [CN] 默认引擎视图播放文件时的播放器，视图消失时为 undefined。
   */
  onAnimationPlayer?: (player: CYLAnimatedItemPlayer | undefined) => void;
  /** [EN] What the default engine view reads, updated in place. [CN] 默认引擎视图读取的内容，原地更新。 */
  @State private cylEngineState: CYLAnimatedItemEngineState = new CYLAnimatedItemEngineState();
  onItemTap?: () => void;
  onItemLongPress?: () => void;
  onAccessoryTap?: () => void;
  /**
   * [EN] `onItemDragStart` / `onItemDragMove` / `onItemDragEnd` / `onItemDragEndWithCancel` are reported only for a drag that began
   *      (`isDragEnabled` true and the `shouldBeginDrag` veto did not refuse it, both asked before the pan is recognised). `onItemDragEnd` is not called for a
   *      cancelled drag, only `onItemDragEndWithCancel` is (iOS has one method for both). `shouldBeginDrag` is asked by the gesture judge
   *      before the pan is recognised, as iOS asks `animatedItemViewShouldBeginDrag:` (`gestureRecognizerShouldBegin`), so with a drag that is
   *      off or vetoed the touch stays
   *      with the parent. The `ParityBatch4.test` cases for a vertical swipe over a parent Scroll passed in `ohosTest` on `7dab8bf71`.
   *      `isDragEnabled` turned false during a drag ends it at once as a cancelled drag, as iOS. A touch whose drag began reports no tap, on the
   *      item or on its accessory, and no long press; after a handled long press the same touch begins no drag; a mouse
   *      wheel or touchpad scroll begins no drag (`cylJudgeGesture`; ran in `ohosTest` on `7dab8bf71`).
   * [CN] `onItemDragStart` / `onItemDragMove` / `onItemDragEnd` / `onItemDragEndWithCancel` 只对已经开始的拖动上报（识别之前
   *      `isDragEnabled` 为 true 且 `shouldBeginDrag` 否决回调没有拒绝）。被取消的拖动不调用 `onItemDragEnd`，只调用
   *      `onItemDragEndWithCancel`（iOS 对两者只有一个方法）。`shouldBeginDrag` 由手势判定在平移被识别之前询问，与 iOS 询问
   *      `animatedItemViewShouldBeginDrag:`（`gestureRecognizerShouldBegin`）一致，因此拖动未启用或被否决时触摸仍留在父视图。
   *      父 Scroll 上纵向滑动的 `ParityBatch4.test` 用例已随 `7dab8bf71` 的 `ohosTest` 运行。
   *      拖动中 `isDragEnabled` 变为 false 会立即按取消结束拖动，与 iOS 一致。已开始拖动的触摸不上报点击（条目与附件都是），也不上报长按；
   *      处理过长按之后同一次触摸不开始拖动；鼠标滚轮或触控板滚动不开始拖动（`cylJudgeGesture`；已随 `7dab8bf71` 的 `ohosTest` 运行）。
   */
  onItemDragStart?: () => void;
  onItemDragMove?: (dx: number, dy: number) => void;
  onItemDragEnd?: (dx: number, dy: number) => void;
  /**
   * [EN] Veto before a drag begins (iOS `animatedItemViewShouldBeginDrag:`); return false to stop it. Unset: a drag begins when
   *      `isDragEnabled`. The veto is asked by the gesture judge before the pan is recognised, so a refused pan stays with a parent
   *      Scroll. Built, and ran in `ohosTest` on `7dab8bf71`. [CN] 拖动开始前的否决（iOS 的 `animatedItemViewShouldBeginDrag:`）；返回 false 阻止。
   *      未设置时，`isDragEnabled` 为 true 即开始。否决由手势判定在平移被识别之前询问，因此被拒绝的平移留给父 Scroll。已编译，移到手势判定之后已随 `7dab8bf71` 的 `ohosTest` 运行。
   */
  shouldBeginDrag?: () => boolean;
  /**
   * [EN] The end of a drag with a `cancelled` flag (iOS `animatedItemView:didEndDragWithTranslation:cancelled:`); true when the system cancelled the
   *      gesture or `isDragEnabled` turned false during the drag. `onItemDragEnd` still reports a normal end. [CN] 带 `cancelled` 标志的拖动结束（iOS 的
   *      `animatedItemView:didEndDragWithTranslation:cancelled:`）；系统取消手势或拖动中 `isDragEnabled` 变为 false 时为 true。`onItemDragEnd` 仍只上报正常结束。
   */
  onItemDragEndWithCancel?: (dx: number, dy: number, cancelled: boolean) => void;
  private cylDrag: CYLAnimatedItemDragState = new CYLAnimatedItemDragState();
  // [EN] The deferred report of a drag that `isDragEnabled` false ended. [CN] 因 `isDragEnabled` 变为 false 而结束的拖动的延后上报。
  private cylDragDisabledTimer: number = -1;
  // [EN] What the current touch has done, for the gesture judge; both are reset at the next touch-down with no other finger on the item.
  // [CN] 当前这次触摸做过什么，供手势判定使用；两者都在下一次按下且条目上没有其他手指时重置。
  private cylDragBegan: boolean = false;
  private cylLongPressed: boolean = false;
  // [EN] The judge's answer for the pan about to start, read once by `onActionStart`. [CN] 手势判定对即将开始的平移的回答，由 `onActionStart` 读取一次。
  private cylDragAllowed: boolean = false;
  // [EN] The fingers on this item now. [CN] 当前按在本条目上的手指。
  private cylTouchIds: number[] = [];
  @State private animationContext: CYLAnimatedItemAnimationContext = new CYLAnimatedItemAnimationContext();

  private cylLifecycle: LifecycleController<CYLAnimatedItemView> | undefined = undefined;
  /** [EN] Paused by the user's scrolling and/or by the host (`controller.pauseAnimation()`). [CN] 因用户滚动和/或宿主（`controller.pauseAnimation()`）而暂停。 */
  private cylPause: CYLAnimatedItemPauseState = new CYLAnimatedItemPauseState();
  private cylStopScrollObserver: (() => void) | undefined = undefined;


  /**
   * [EN] The resolved dark / light decision (the explicit `cyl_colorMode` wins, else the system mode): the one reader of the two stored values. The system
   *      mode is read from AppStorage as well (after `CYLLiquidGlass.trackSystemColorMode()`), so an item built before its `@StorageProp` synced, as a detached
   *      or just-built one, already has the right mode at its first render and needs no later update; the `@StorageProp` reads keep the view reactive.
   * [CN] 解析后的深浅色（明确的 `cyl_colorMode` 优先，否则取系统模式）：两个存储值的唯一读取处。系统模式同时直接从 AppStorage 读取（在 `CYLLiquidGlass.trackSystemColorMode()` 之后），
   *      因此在 `@StorageProp` 同步之前构建的条目（未加入窗口或刚构建的）在首次渲染时就有正确的模式，无需后续更新；`@StorageProp` 的读取使视图保持响应式。
   */
  private cylIsDark(): boolean {
    CYLLiquidGlass.trackSystemColorMode();
    const live: number | undefined = AppStorage.get<number>('colorMode');
    const explicit = this.userInterfaceStyle.length > 0 ? this.userInterfaceStyle : this.cylExplicitColorMode;
    return CYLLiquidGlass.resolveDark(explicit, live !== undefined ? live : this.cylSystemColorMode);
  }

  /**
   * [EN] Whether the Liquid Glass is really drawn: the resolved style is Liquid Glass AND `CYLLiquidGlass.isActive()` (iOS `drawsLiquidGlass`; a method, because an ArkUI struct cannot have accessors: a getter compiles to undefined). Glass that is
   *      requested but not drawn counts as flat. Not based on a layer or the view's size, which change before layout.
   * [CN] 液态玻璃是否真正绘制：解析后的样式为液态玻璃且 `CYLLiquidGlass.isActive()`（iOS `drawsLiquidGlass`）。要求了玻璃但没有绘制算作扁平。
   *      不依赖图层或视图尺寸，它们在布局之前就会变化。
   */
  drawsLiquidGlass(): boolean {
    return CYLAnimatedItemBackgroundModifier.isGlassDrawn(this.itemBackgroundStyle);
  }

  /** [EN] The opposite of `drawsLiquidGlass` (iOS `drawsFlatBackground`). [CN] `drawsLiquidGlass` 的反面（iOS `drawsFlatBackground`）。 */
  drawsFlatBackground(): boolean {
    return !this.drawsLiquidGlass();
  }

  /**
   * [EN] The dark-glass rule of this item as a public function (iOS `adaptedOnGlass(_:kind:)`): `color` itself unless the glass is drawn
   *      (`drawsLiquidGlass`) and the mode is dark; then lifted to 4.5:1 (`CYLAnimatedItemContrastKindText`) or 3:1 (`CYLAnimatedItemContrastKindIcon`) against the
   *      rendered glass, with the item's own background colour, tint alpha and resolved mode.
   * [CN] 本条目的深色玻璃规则，公开为函数（iOS `adaptedOnGlass(_:kind:)`）：除非绘制了玻璃（`drawsLiquidGlass`）且为深色模式，否则原值返回；否则对照实际渲染的玻璃提亮到
   *      4.5:1（`CYLAnimatedItemContrastKindText`）或 3:1（`CYLAnimatedItemContrastKindIcon`），使用条目自己的背景色、着色透明度与解析后的模式。
   */
  adaptedOnGlass(color: ResourceColor, kind: string): ResourceColor {
    return this.adaptedForContrast(color, kind);
  }

  /**
   * [EN] The contrast rule of this item (iOS `adaptedForContrast(_:kind:)`, Android `adaptedForContrast`): `color` itself unless the mode is dark AND the item draws glass
   *      or a static flat fill (`cylFlatFill`: the pressed colour, the countdown fill, else `itemBackgroundColor`); then lifted to 4.5:1 / 3:1 against it. Limits: lift-only
   *      (light text on a light fill is kept), flat without a fill and a resource fill are not adapted, the floor 0.40 is glass-only. `adaptedOnGlass` forwards here.
   * [CN] 本条目的对比度规则（对应 iOS `adaptedForContrast(_:kind:)`、Android `adaptedForContrast`）：除非为深色模式且条目绘制玻璃或静态的扁平填充（`cylFlatFill`：按下颜色、
   *      倒计时填充，否则 `itemBackgroundColor`），否则原值返回；适用时对照它提亮到 4.5:1 / 3:1。限制：只提亮（浅色填充上的浅色文字保持不变），没有填充或资源填充的扁平背景不调整，
   *      下限 0.40 仅用于玻璃。`adaptedOnGlass` 转发到这里。
   */
  adaptedForContrast(color: ResourceColor, kind: string): ResourceColor {
    return CYLAnimatedItemContrast.adaptedForContrastState(color, kind, this.drawsLiquidGlass(), this.cylIsDark(),
      this.cylGlassContrastTint(), this.itemGlassTintAlpha, this.cylFlatFill());
  }

  /** [EN] The colour that tints the glass now, the pressed one while pressed: what title and icon contrast is judged against, as on iOS. [CN] 当前给玻璃着色的颜色（按下时为按下颜色）：标题与图标对比度的对照，与 iOS 相同。 */
  private cylGlassContrastTint(): ResourceColor | undefined {
    if (this.cylPressed && this.cylEnabled() && CYLAnimatedItemColorResolver.isSet(this.itemHighlightedBackgroundColor)) {
      return this.itemHighlightedBackgroundColor as ResourceColor;
    }
    return this.itemBackgroundColor !== '' ? this.itemBackgroundColor : undefined;
  }

  /** [EN] A fixed animation tint is adapted on drawn glass only. [CN] 固定的动画着色只在绘制玻璃时调整。 */
  private cylAdaptedOnGlassOnly(color: ResourceColor): ResourceColor {
    return CYLAnimatedItemContrast.adaptedOnGlassState(color, CYLAnimatedItemContrastKindIcon, this.drawsLiquidGlass(), this.cylIsDark(),
      this.cylGlassContrastTint(), this.itemGlassTintAlpha);
  }

  /**
   * [EN] The fill a flat item draws now, undefined while glass is drawn or with none: the pressed colour while pressed and enabled, the countdown's built-in fill, else
   *      `itemBackgroundColor`. [CN] 扁平条目当前绘制的填充；绘制玻璃或没有填充时为 undefined：按下且可用时为按下颜色，其次倒计时的内置填充，再次 `itemBackgroundColor`。
   */
  cylFlatFill(): ResourceColor | undefined {
    if (this.drawsLiquidGlass()) {
      return undefined;
    }
    if (this.cylPressed && this.cylEnabled() && CYLAnimatedItemColorResolver.isSet(this.itemHighlightedBackgroundColor)) {
      return this.itemHighlightedBackgroundColor as ResourceColor;
    }
    if (this.cylIsCountdown()) {
      return CYL_COUNTDOWN_FILL;
    }
    return this.itemBackgroundColor !== '' ? this.itemBackgroundColor : undefined;
  }

  aboutToAppear(): void {
    CYLLiquidGlass.trackSystemColorMode();
    // [EN] A badge set at creation: @Watch does not fire for the first value. [CN] 创建时设置的角标：@Watch 对第一个值不会触发。
    this.cylBadgeDidChange();
    this.cylDetectStaticImageKinds();
    this.cylLifecycle = new LifecycleController<CYLAnimatedItemView>(this);
    this.cylLifecycle.registry.addDeallocCallback<CYLAnimatedItemView>((owner: CYLAnimatedItemView) => owner.cylTeardown(), { key: 'cyl.animatedItem.teardown' });
    this.cylLifecycle.aboutToAppear();
    if (cylPausesWhileUserScrolls()) {
      this.cylStopScrollObserver = LifecycleCenter.whileUserScrolls(() => this.cylPauseAnimation(), () => this.cylResumeAnimation(),
        { key: `cyl.animatedItem.scroll.${cylNextScrollObserverNumber()}` });
    }
    CYLAnimatedItemEngines.loadX86_64DebugEngines(this.getUIContext().getHostContext());
    this.cylLastRestartToken = this.animationRestartToken + this.cylControllerRestarts;
    this.cylLastSelected = this.isItemSelected;
    this.cylLastLoops = this.animationLoops;
    this.cylLastShowsLastFrame = this.showsLastFrameWhenSelected;
    this.cylLastDrives = this.drivesAnimationPlayback;
    if (this.controller) {
      // [EN] A controller that was attached to another item before starts from idle (before the countdown below takes up a cached one).
      // [CN] 之前关联过其他条目的控制器从待机状态开始（在下面的倒计时接续缓存的倒计时之前）。
      this.controller.cylReadout.resetAnimation();
      this.controller.cylReadout.noteCountdown(0, 0);
      const restart: () => void = () => {
        this.cylControllerRestarts += 1;
        this.cylPlaybackDidChange();
      };
      const hold: (lastFrame: boolean) => void = (lastFrame: boolean) => {
        const wasPlaying: boolean = this.cylPlayState.end();
        // [EN] A player the host drives stops on its first frame, as iOS. [CN] 宿主驱动的播放器停在第一帧，与 iOS 一致。
        this.cylHoldProgress = cylAnimatedItemHoldProgress(lastFrame, this.drivesAnimationPlayback ? this.animationRestingProgress : 0);
        this.cylHoldCounter += 1;
        this.cylHoldToken = this.cylHoldCounter;
        this.cylHoldLastFrame = lastFrame;
        // [EN] A pass that ended on the still image (`showsImageWhenAnimationEnds`) shows the animation again.
        // [CN] 已在静态图片上结束的一遍播放（`showsImageWhenAnimationEnds`）会重新显示动画。
        this.cylShowsImageAfterEnd = false;
        this.cylUpdateContext();
        this.cylHoldRelay.hold(this.cylHoldProgress);
        if (wasPlaying && !lastFrame) {
          this.cylPostAnimationEvent('cyl.animation.didStop');
        }
      };
      const pause: () => void = () => this.cylApplyPauseEvent(this.cylPause.pauseByHost());
      const resume: () => void = () => this.cylApplyPauseEvent(this.cylPause.resumeByHost());
      this.cylControllerLink.attachPlayback(this.controller, restart, hold, pause, resume);
    }
    this.cylSetUpCountdown();
    this.cylAnimationDidChange();
    // [EN] A stop or last-frame asked before the item was on screen. [CN] 条目上屏之前请求的停住或最后一帧。
    const lastFrameAsked: boolean | undefined = this.controller?.cylReadout.takeHoldRequest();
    if (lastFrameAsked !== undefined) {
      // [EN] Nothing played yet, so the kept stop posts no `cyl.animation.didStop`. [CN] 尚未播放过，因此保留的停住不发出 `cyl.animation.didStop`。
      this.cylPlayState.end();
      this.controller?.cylHold(lastFrameAsked);
    }
  }

  aboutToDisappear(): void {
    this.cylLifecycle?.aboutToDisappear();
  }

  // [EN] The teardown block (CYLDeallocBlockExecutor), run by `aboutToDisappear`. [CN] 销毁块（CYLDeallocBlockExecutor），由 `aboutToDisappear` 运行。
  private cylTeardown(): void {
    this.cylPostAnimationEvent('cyl.animation.didStop');
    this.cylStopScrollObserver?.();
    this.cylStopCountdownTimer();
    clearTimeout(this.cylDragDisabledTimer);
    try {
      this.getUIContext().getHostContext()?.getApplicationContext().off('applicationStateChange', this.cylForegroundCallback);
    } catch (error) {
      // [EN] No application context (a preview): nothing to remove. [CN] 没有 application context（预览）：没有可移除的内容。
    }
    this.cylDetachController();
  }

  /**
   * [EN] Gives each of the seven members (restart, hold, pause, resume, start countdown, reset countdown, refresh countdown) of the
   *      controller the closures were installed on (the one `aboutToAppear` attached, not the current `controller` prop) an empty
   *      closure, as a controller that was never attached has, only when that controller still holds this item's closure for it, and
   *      clears the readout only when it still holds this item's restart closure; a controller that was attached to another item
   *      keeps that item's closures and readout (`CYLAnimatedItemControllerLink.detach`).
   * [CN] 仅当闭包所安装的控制器（`aboutToAppear` 所关联的那个，而不是当前的 `controller` prop）仍持有本条目的闭包时，才把它的七个成员
   *      （重播、停住、暂停、恢复、开始倒计时、重置倒计时、刷新倒计时）各设为空闭包（与从未关联过的控制器相同），并且仅当它仍持有本条目的
   *      重播闭包时才清除读数；已关联到其他条目的控制器保留该条目的闭包与读数（`CYLAnimatedItemControllerLink.detach`）。
   */
  private cylDetachController(): void {
    this.cylControllerLink.detach();
  }

  /**
   * [EN] Makes the countdown with the local clock and the app's preferences, and takes up a cached one. The app coming to
   *      the foreground reads the clock at once, so the seconds in the background count.
   * [CN] 以本地时钟与 App 的 preferences 创建倒计时，并接续缓存的倒计时。App 回到前台时立即读取时钟，因此后台的秒数计入。
   */
  private cylSetUpCountdown(): void {
    let listener: CYLAnimatedItemCountdownListener = {
      onChanged: () => {
        this.cylSyncCountdown();
      },
      onStarted: () => {
        this.onCountdownStart?.();
      },
      onTicked: (remainingSeconds: number) => {
        this.onCountdownTick?.(remainingSeconds);
      },
      onFinished: () => {
        this.onCountdownFinish?.();
      }
    };
    let context: Context | undefined = this.getUIContext().getHostContext();
    this.cylCountdown = new CYLAnimatedItemCountdown(
      () => this.countdownClock ? this.countdownClock() : Date.now(),
      context ? new CYLAnimatedItemPreferencesStorage(context) : undefined,
      listener);
    try {
      context?.getApplicationContext().on('applicationStateChange', this.cylForegroundCallback);
    } catch (error) {
      // [EN] No application context (a preview): the timer still reads the clock. [CN] 没有 application context（预览）：定时器仍会读取时钟。
    }
    if (this.controller) {
      const start: (seconds?: number) => void = (seconds?: number) => {
        const duration: number = seconds === undefined ? this.countdownDuration : seconds;
        // [EN] As iOS: a plain item becomes a countdown button; 0 or less resets (`start` does). [CN] 与 iOS 一致：普通条目变为倒计时按钮；0 或更小时重置（由 `start` 完成）。
        if (duration > 0 && this.itemStyle !== CYLAnimatedItemStyle.Countdown) {
          this.itemStyle = CYLAnimatedItemStyle.Countdown;
        }
        this.cylCountdown?.start(duration);
      };
      const reset: () => void = () => {
        this.cylCountdown?.reset();
      };
      const refresh: () => void = () => {
        this.cylCountdown?.refresh();
      };
      this.cylControllerLink.attachCountdown(this.controller, start, reset, refresh);
    }
    this.cylCountdownKeyDidChange();
  }

  /** [EN] As iOS: an item that stops being a countdown button ends its countdown. [CN] 与 iOS 一致：条目不再是倒计时按钮时结束倒计时。 */
  cylItemStyleDidChange(): void {
    if (this.itemStyle === CYLAnimatedItemStyle.Countdown) {
      this.cylCountdownKeyDidChange();
    } else if (this.cylCountdown && this.cylCountdown.state !== CYLCountdownIdle) {
      this.cylCountdown.reset();
    }
  }

  /** [EN] The cache key or the style changed: a countdown kept under the key is taken up. [CN] 缓存 key 或样式变化：接续保存在该 key 下的倒计时。 */
  cylCountdownKeyDidChange(): void {
    if (this.cylCountdown && this.itemStyle === CYLAnimatedItemStyle.Countdown) {
      this.cylCountdown.setCacheKey(this.countdownCacheKey);
    }
  }

  /** [EN] The state or the seconds changed: render, and run the timer only while counting. [CN] 状态或秒数变化：重新渲染，只在倒计时中运行定时器。 */
  private cylSyncCountdown(): void {
    if (!this.cylCountdown) {
      return;
    }
    this.cylCountdownState = this.cylCountdown.state;
    this.cylCountdownSeconds = this.cylCountdown.shownSeconds;
    // [EN] The closure lets the controller read the seconds left from the clock at any time. [CN] 该闭包使控制器随时按时钟读取剩余秒数。
    this.controller?.cylReadout.noteCountdown(this.cylCountdown.state, this.cylCountdown.remainingSeconds,
      () => this.cylCountdown?.remainingSeconds ?? 0);
    if (this.cylCountdown.state === CYLCountdownRunning) {
      if (this.cylCountdownTimer < 0) {
        this.cylCountdownTimer = setInterval(() => {
          this.cylCountdown?.refresh();
        }, CYLCountdownTickIntervalMillis);
      }
    } else {
      this.cylStopCountdownTimer();
    }
  }

  private cylStopCountdownTimer(): void {
    if (this.cylCountdownTimer >= 0) {
      clearInterval(this.cylCountdownTimer);
      this.cylCountdownTimer = -1;
    }
  }

  cylIsCountdown(): boolean {
    return this.itemStyle === CYLAnimatedItemStyle.Countdown;
  }

  cylIsRunning(): boolean {
    return this.cylIsCountdown() && this.cylCountdownState === CYLCountdownRunning;
  }

  /** [EN] Enabled, and not counting down. [CN] 可用，且不在倒计时中。 */
  cylEnabled(): boolean {
    return this.isItemEnabled && !this.cylIsRunning();
  }

  /** [EN] The title: the item's, or the countdown's for the state. [CN] 标题：条目自己的，或倒计时在当前状态下的标题。 */
  cylTitleText(): string {
    if (!this.cylIsCountdown()) {
      return this.itemTitle;
    }
    if (this.cylCountdownState === CYLCountdownRunning) {
      return cylCountdownText(this.countdownRunningTitleFormat, this.cylCountdownSeconds);
    }
    return this.cylCountdownState === CYLCountdownFinished ? this.countdownFinishedTitle : this.countdownIdleTitle;
  }

  /** [EN] The widest title the countdown shows, so the item keeps its width. [CN] 倒计时会显示的最宽标题，使条目保持宽度。 */
  private cylCountdownMinWidth(): number {
    return this.cylIsCountdown() ?
      cylCountdownTitleWidth(this.countdownIdleTitle, this.countdownRunningTitleFormat, this.countdownFinishedTitle,
        this.countdownDuration, this.titleFontSize) : 0;
  }

  /** [EN] The inset really applied (vp). [CN] 实际应用的间距（vp）。 */
  private cylContentInset(): number {
    return CYLAnimatedItemBackgroundModifier.resolvedContentInset(this.itemBackgroundStyle, this.itemContentHorizontalInset);
  }

  private cylPaddingValue(): CYLAnimatedItemPaddingValue {
    const inset: number = this.cylContentInset();
    // [EN] The app's `contentInset…`, or the style's fixed padding when none is set, plus the background style's horizontal inset. [CN] App 的 `contentInset…`（一个都没设置时为样式的固定内边距），再加背景样式的水平间距。
    const fixedVertical: number = this.isBare ? 0 : (this.cylIsCountdown() ? 8 : 4);
    const fixedHorizontal: number = this.isBare ? 0 : (this.cylIsCountdown() ? 12 : 4);
    return cylAnimatedItemPadding(fixedVertical, fixedHorizontal, this.contentInsetTop, this.contentInsetBottom,
      this.contentInsetLeft, this.contentInsetRight, inset);
  }

  private cylPadding(): Padding | number {
    const padding: CYLAnimatedItemPaddingValue = this.cylPaddingValue();
    if (padding.top === 0 && padding.bottom === 0 && padding.left === 0 && padding.right === 0) {
      return 0;
    }
    return { top: padding.top, bottom: padding.bottom, left: padding.left, right: padding.right };
  }

  /**
   * [EN] `isDragEnabled` turned false during a drag: the drag ends at once as a cancelled one, as iOS, whose setter disables the pan
   *      recognizer (UIKit cancels a running gesture then). The spring back and the report wait for the next turn of the run loop,
   *      so a callback that writes the host's state does not run inside the host's render pass.
   * [CN] 拖动期间 `isDragEnabled` 变为 false：拖动立即按取消结束，与 iOS 一致（其 setter 停用平移识别器，UIKit 随即取消进行中的手势）。
   *      回弹与上报延后到运行循环的下一轮，使写宿主状态的回调不在宿主的渲染过程中运行。
   */
  cylDragEnabledDidChange(): void {
    if (this.isDragEnabled) {
      return;
    }
    const end = this.cylDrag.end(true, 0, 0);
    if (end !== undefined) {
      this.cylDragDisabledTimer = setTimeout(() => {
        this.cylSpringBack();
        this.onItemDragEndWithCancel?.(end.dx, end.dy, end.cancelled);
      }, 0);
    }
  }

  /** [EN] A drag that moved the view ends: the view springs back to 0, unless `dragMovesView` was switched off, as iOS. [CN] 移动视图的拖动结束：视图回弹到 0；`dragMovesView` 已关闭时不回弹，与 iOS 一致。 */
  private cylSpringBack(): void {
    if (this.cylDragging && this.dragMovesView) {
      this.getUIContext().animateTo({ duration: 200, curve: Curve.EaseInOut }, () => {
        this.cylDragging = false;
      });
    }
  }

  /** [EN] A tap: the callback, then the countdown when `startsCountdownOnTap`. [CN] 点击：先回调，再在 `startsCountdownOnTap` 时开始倒计时。 */
  private cylHandleTap(): void {
    if (this.cylInternalDivider || !this.cylEnabled()) {
      return;
    }
    this.onItemTap?.();
    if (this.cylIsCountdown() && this.startsCountdownOnTap) {
      this.cylCountdown?.start(this.countdownDuration);
    }
  }

  @Builder
  cylNoAnimation(context: CYLAnimatedItemAnimationContext) {
  }

  /** [EN] The default engine view (see `animationBuilder`). [CN] 默认引擎视图（见 `animationBuilder`）。 */
  @Builder
  cylEngineAnimation(context: CYLAnimatedItemAnimationContext) {
    CYLAnimatedItemEngineView({ state: this.cylEngineState })
  }

  /**
   * [EN] A new file starts over: not loaded, not failed; a type nobody registered says so in debug builds.
   * [CN] 新文件重新开始：未加载、未失败；没有注册的类型在 debug 构建中给出提示。
   */
  cylAnimationDidChange(): void {
    this.animationLoaded = false;
    this.animationFailed = false;
    this.controller?.cylReadout.resetAnimation();
    this.cylShowsImageAfterEnd = false;
    this.cylHoldToken = 0;
    this.cylPlayState.start(this.isItemSelected && this.drivesAnimationPlayback && !this.showsLastFrameWhenSelected &&
      this.cylMakesAnimation());
    // [EN] Before the context: an engine can report a failure while the context is applied. [CN] 放在 context 之前：引擎可能在应用 context 时就报告失败。
    this.cylNoteInPlace();
    this.cylUpdateContext();
    this.cylDetectColorKind();
    if (this.animationUrl.length > 0 && !CYLAnimatedItemEngines.canPlay(this.animationUrl)) {
      CYLAnimatedItemEngines.warnMissingEngine(this.animationUrl);
      // [EN] A known type without its engine (or its library for this device); a file of no known type cannot be decoded.
      // [CN] 已知类型缺少引擎（或其库没有为本设备构建）；不属于任何已知类型的文件无法解码。
      this.cylReportResourceMissing(this.animationUrl,
        cylAnimatedItemTypeOf(this.animationUrl).length > 0 ? CYL_RESOURCE_ENGINE_LIBRARY_MISSING : CYL_RESOURCE_DECODE_FAILED);
    }
  }

  /**
   * [EN] The controller's `animationReady` is true as soon as an engine view can be made for the file, as iOS (its view exists),
   *      unless the file is already known to be missing.
   * [CN] 只要能为该文件创建引擎视图，控制器的 `animationReady` 就为 true（与 iOS 一致：视图已存在），已知文件缺失时除外。
   */
  private cylNoteInPlace(): void {
    const context = this.getUIContext().getHostContext();
    if (this.controller === undefined || context === undefined || !this.cylMakesAnimation()) {
      return;
    }
    const source: CYLAnimatedItemSource = CYLAnimatedItemSource.parse(this.animationUrl);
    if (CYLAnimatedItemEngineViews.hasView(source.type) && !cylAnimatedItemFileKnownMissing(source.path, source.inlineJSON,
      source.rawFileCandidates, context.resourceManager)) {
      this.controller.cylReadout.noteInPlace();
    }
  }

  /**
   * [EN] Tells `onResourceMissing` and `CYLAnimatedItemEngines.resourceMissingListener` that the file of `url` cannot be
   *      shown, once per resource. [CN] 通知 `onResourceMissing` 与 `CYLAnimatedItemEngines.resourceMissingListener`：`url` 的文件无法显示，每个资源一次。
   */
  cylReportResourceMissing(url: string, reason: string): void {
    this.cylMissingReporter.report(cylAnimatedItemResourceOf(url), reason, this.onResourceMissing,
      CYLAnimatedItemEngines.resourceMissingListener);
  }

  /**
   * [EN] Follows what the playback driver does next: a restart plays; for an item that plays itself a deselection ends the pass, a
   *      selection or a change of the last-frame flag plays or rests on the last frame, and looping turned on plays again. A held item
   *      stays stopped. A host-driven item changes only by a restart, a stop, an end or a failure, as iOS.
   * [CN] 跟随播放驱动接下来的动作：重播会播放；对自行播放的条目，取消选中结束这一遍，选中或最后一帧标志变化时播放或停在最后一帧，开启循环时再次播放。
   *      已停住的条目保持停住。宿主驱动的条目只因重播、停住、结束或失败而变化，与 iOS 一致。
   */
  private cylUpdatePlayState(restarted: boolean, selectionChanged: boolean): void {
    if (restarted) {
      this.cylPlayState.start(this.cylMakesAnimation());
      return;
    }
    if (!this.drivesAnimationPlayback) {
      return;
    }
    if (!this.isItemSelected) {
      if (selectionChanged) {
        this.cylPlayState.end();
      }
      return;
    }
    const frameRuleChanged: boolean = selectionChanged || this.showsLastFrameWhenSelected !== this.cylLastShowsLastFrame;
    if (frameRuleChanged && this.showsLastFrameWhenSelected) {
      this.cylPlayState.end();
    } else if (this.cylHoldToken === 0 && (frameRuleChanged ||
      (this.animationLoops && !this.cylLastLoops && (this.animationLoaded || !this.showsLastFrameWhenSelected)))) {
      this.cylPlayState.start(this.cylMakesAnimation());
    }
  }

  /**
   * [EN] Whether an own view gets the resting progress now: the item plays itself and is at rest. Never for a .riv file: Rive has no progress,
   *      and iOS skips a player without one; `CYLRiveIcon` would take the value for a stop.
   * [CN] 自定义视图此时是否得到静止进度：条目自行播放且处于静止。.riv 文件从不发送：Rive 没有进度，iOS 会跳过没有进度的播放器；`CYLRiveIcon` 会把该值当作停住。
   */
  private cylOwnViewRests(): boolean {
    return this.drivesAnimationPlayback && !this.cylPlayState.playing && !(this.isItemSelected && this.showsLastFrameWhenSelected) &&
      cylAnimatedItemTypeOf(this.animationUrl) !== 'Rive';
  }

  /**
   * [EN] The selection, speed, loops or a restart changed: the engine gets them in a new context, without reloading the
   *      file. [CN] 选中、速度、循环或重播发生变化：引擎通过新的 context 获得它们，不重新加载文件。
   */
  cylPlaybackDidChange(): void {
    const token = this.animationRestartToken + this.cylControllerRestarts;
    const restarted: boolean = token !== this.cylLastRestartToken;
    const selectionChanged: boolean = this.isItemSelected !== this.cylLastSelected;
    // [EN] A restart or a new selection ends a hold. [CN] 重播或新的选中状态结束停住。
    if (restarted || selectionChanged) {
      this.cylHoldToken = 0;
    }
    this.cylUpdatePlayState(restarted, selectionChanged);
    if (token !== this.cylLastRestartToken) {
      // [EN] Playing from the start ends the host's pause (iOS `playAnimation()` on a paused item). [CN] 从头播放会结束宿主的暂停（与 iOS 上对已暂停条目调用 `playAnimation()` 相同）。
      this.cylPause.restart();
    }
    this.cylUpdateContext();
    this.cylHoldRelay.follow(cylAnimatedItemClampProgress(this.animationRestingProgress), this.cylOwnViewRests(),
      (selectionChanged && !this.isItemSelected) || (this.drivesAnimationPlayback && !this.cylLastDrives));
    this.cylLastDrives = this.drivesAnimationPlayback;
    // [EN] A new pass (a restart, a new selection) or looping shows the animation again. [CN] 新的一遍播放（重播、重新选中）或开启循环时重新显示动画。
    if (token !== this.cylLastRestartToken || this.isItemSelected !== this.cylLastSelected || this.animationLoops) {
      this.cylShowsImageAfterEnd = false;
    }
    this.cylLastSelected = this.isItemSelected;
    this.cylLastLoops = this.animationLoops;
    this.cylLastShowsLastFrame = this.showsLastFrameWhenSelected;
    if (token !== this.cylLastRestartToken) {
      this.cylLastRestartToken = token;
      this.controller?.cylReadout.noteAnimationRestart();
      this.cylPostAnimationEvent('cyl.animation.didStart');
      this.cylRestartHandler?.();
    }
  }

  /**
   * [EN] Posts an animation event (AnimationEvents of the core library) to the observers of this item.
   * [CN] 向本控件的观察者发出动画事件（核心库的 AnimationEvents）。
   */
  cylPostAnimationEvent(name: string): void {
    // [EN] ArkTS: a typed record, not an object literal. [CN] ArkTS：使用带类型的 Record，而不是对象字面量。
    const info: Record<string, Object> = {};
    info['url'] = this.animationUrl;
    info['selected'] = this.isItemSelected;
    this.cylLifecycle?.registry.postLifecycleEvent(name, info);
  }

  /** [EN] Scrolling pauses the engine: posts didPause. [CN] 滚动暂停动画：发出 didPause。 */
  cylPauseAnimation(): void {
    this.cylApplyPauseEvent(this.cylPause.pauseForScroll());
  }

  /** [EN] Scrolling ended: posts didResume. [CN] 滚动结束：发出 didResume。 */
  cylResumeAnimation(): void {
    this.cylApplyPauseEvent(this.cylPause.resumeAfterScroll());
  }

  /**
   * [EN] After a change of `cylPause`: with an event the item became paused or is paused no more, so the engine gets the new
   *      speed and the event is posted; without one nothing the engine sees has changed.
   * [CN] `cylPause` 变化之后：有事件说明条目刚变为暂停或不再暂停，于是把新的速度交给引擎并发出事件；没有事件则引擎可见的状态没有变化。
   */
  private cylApplyPauseEvent(event: string | undefined): void {
    if (event === undefined) {
      return;
    }
    this.cylUpdateContext();
    this.cylPostAnimationEvent(event);
  }

  private cylUpdateContext(): void {
    let context: CYLAnimatedItemAnimationContext = new CYLAnimatedItemAnimationContext();
    context.url = this.animationUrl;
    context.size = this.iconSize;
    context.selected = this.isItemSelected;
    // [EN] Speed 0 only while paused (by scrolling or by the host's `pauseAnimation()`): every engine already applies the context's speed. An app's speed of 0 or less keeps the
    //      file's own speed, as on iOS and Android. [CN] 只有滚动暂停时速度为 0：各引擎本来就应用 context 的速度。应用设置 0 或负数时按文件自身速度播放，与 iOS、Android 相同。
    const speed: number = this.animationSpeed > 0 ? this.animationSpeed : 1;
    context.speed = this.cylPause.paused ? 0 : speed;
    context.loops = this.animationLoops;
    context.restartToken = this.animationRestartToken + this.cylControllerRestarts;
    context.setRestartHandler = this.cylSetRestartHandler;
    context.setHoldHandler = this.cylSetHoldHandler;
    let url: string = this.animationUrl;
    context.onLoaded = () => {
      if (url === this.animationUrl) {
        this.animationLoaded = true;
        this.controller?.cylReadout.noteLoaded();
      }
    };
    context.onFailed = (reason?: string) => {
      if (url === this.animationUrl) {
        this.animationFailed = true;
        this.cylPlayState.end();
        this.controller?.cylReadout.noteFailed();
        this.cylReportResourceMissing(url, reason ?? CYL_RESOURCE_DECODE_FAILED);
      }
    };
    context.onEnded = () => {
      // [EN] A pass of a host-driven item ends also with `animationLoops` on, as iOS. [CN] 宿主驱动的条目即使开启 `animationLoops`，一遍播放也会结束，与 iOS 一致。
      if (url === this.animationUrl && !this.drivesAnimationPlayback) {
        this.cylPlayState.end();
      }
      if (url !== this.animationUrl || this.animationLoops) {
        return;
      }
      this.cylPlayState.end();
      if (this.showsImageWhenAnimationEnds) {
        this.cylShowsImageAfterEnd = true;
      }
      this.onAnimationEnd?.();
    };
    this.animationContext = context;
    this.cylUpdateEngineState(context);
  }

  /**
   * [EN] The color the animation is drawn in, '' for the file's own colors: `animationTintColor` when set; else `animationTint` /
   *      `animationDarkTint` over the source's `tint` / `darkTint` options (`cylAnimatedItemResolveTint`, with `iconColor`, the selection and
   *      the color mode). [CN] 动画的绘制颜色，'' 表示文件自身的颜色：设置了 `animationTintColor` 时用它；否则按 `animationTint` /
   *      `animationDarkTint` 覆盖来源的 `tint` / `darkTint` 选项解析（结合 `iconColor`、选中状态与颜色模式）。
   */
  cylAnimationTint(): ResourceColor {
    if (this.animationTintColor !== '') {
      return this.cylAdaptedOnGlassOnly(this.animationTintColor);
    }
    if (this.animationUrl === '') {
      return '';
    }
    const tint: string = cylAnimatedItemEffective(this.animationTint, this.stackAnimationTint);
    const darkTint: string = cylAnimatedItemEffective(this.animationDarkTint, this.stackAnimationDarkTint);
    if (this.cylTintSource === undefined || this.cylTintSource.url !== this.animationUrl) {
      this.cylTintSource = CYLAnimatedItemSource.parse(this.animationUrl);
    }
    const input = new CYLAnimatedItemTintInput();
    input.propTint = tint;
    input.propDarkTint = darkTint;
    input.optionTint = this.cylTintSource.option('tint') ?? '';
    input.optionDarkTint = this.cylTintSource.option('darkTint') ?? '';
    input.selected = this.isItemSelected;
    input.dark = this.cylIsDark();
    // [EN] Only an EXPLICIT selected icon color (the item's or the stack's) lets a fixed tint yield on a selected item. [CN] 只有显式的选中图标颜色（条目或堆叠的）才让固定着色在选中条目上让位。
    input.hasSelectedIconColor = CYLAnimatedItemColorResolver.isSet(this.selectedIconColor) || CYLAnimatedItemColorResolver.isSet(this.stackSelectedIconColor) ||
      CYLAnimatedItemColorResolver.isSet(this.subclassSelectedIconColor);
    input.renderingMode = cylAnimatedItemEffectiveRenderingMode(this.animationRenderingMode, this.cylTintSource.option('renderingMode') ?? '',
      this.stackAnimationRenderingMode);
    input.colorKind = this.cylColorKind;
    const result: CYLAnimatedItemTintResult = cylAnimatedItemResolveTint(input);
    if (result.kind === 'icon') {
      return this.cylEffectiveIconColor();
    }
    return result.kind === 'fixed' ? this.cylAdaptedOnGlassOnly(result.color) : '';
  }

  /**
   * [EN] Detects whether the animation file is one color (Lottie JSON, GIF first frame; cached per file) and re-resolves the tint when known.
   * [CN] 检测动画文件是否单色（Lottie JSON、GIF 首帧；按文件缓存），得到结果后重新解析着色。
   */
  private cylDetectColorKind(): void {
    const source: CYLAnimatedItemSource = CYLAnimatedItemSource.parse(this.animationUrl);
    const key: string = source.inlineJSON !== undefined ? source.inlineJSON : source.path;
    const cached: string | undefined = key === '' ? CYL_COLOR_COUNT_UNKNOWN : CYL_ANIMATED_ITEM_COLOR_COUNT_CACHE.get(key);
    if (cached !== undefined) {
      this.cylColorKind = cached;
      this.cylTintDidChange();
      return;
    }
    this.cylColorKind = CYL_COLOR_COUNT_UNKNOWN;
    const url: string = this.animationUrl;
    cylAnimatedItemDetectColorKind(source, this.getUIContext().getHostContext()).then((kind: string) => {
      CYL_ANIMATED_ITEM_COLOR_COUNT_CACHE.set(key, kind);
      if (url === this.animationUrl) {
        this.cylColorKind = kind;
        this.cylTintDidChange();
      }
    });
  }

  /** [EN] A built-in color as a resource color (the `sys.color` resource, else the constant). [CN] 内置颜色，作为资源颜色（`sys.color` 资源，否则为常量）。 */
  private cylBuiltInColor(role: string): ResourceColor {
    return CYLAnimatedItemColorResolver.builtInColor(role, this.cylIsDark());
  }

  /**
   * [EN] The plain input of the ONE colour resolution (`CYLAnimatedItemColorResolver`) for a title (`icon` false) or an icon: the item's own, the
   *      subclass-explicit, the stack's and the subclass built-in levels, the state and the glass state. Read in `build`, so a just-built item has its
   *      colours at its first render.
   * [CN] 唯一的颜色解析（`CYLAnimatedItemColorResolver`）的普通输入，用于标题（`icon` 为 false）或图标：条目自己的、子类显式、堆叠的与子类内置各层，状态与玻璃状态。
   *      在 `build` 中读取，因此刚构建的条目在首次渲染时就有颜色。
   */
  private cylColorInput(icon: boolean): CYLAnimatedItemColorInput {
    const input = new CYLAnimatedItemColorInput();
    const value = (color: ResourceColor | undefined): ResourceColor => color === undefined ? '' : color;
    if (icon) {
      input.own.normal = this.iconColor;
      input.own.selected = this.selectedIconColor;
      input.own.disabled = this.disabledIconColor;
      input.stack.normal = this.stackIconColor;
      input.stack.selected = this.stackSelectedIconColor;
      input.stack.disabled = this.stackDisabledIconColor;
      input.subclassExplicit.normal = value(this.subclassIconColor);
      input.subclassExplicit.selected = value(this.subclassSelectedIconColor);
      input.subclassExplicit.disabled = value(this.subclassDisabledIconColor);
      input.subclassBuiltIn.normal = value(this.builtInIconColor);
      input.subclassBuiltIn.selected = value(this.builtInSelectedIconColor);
      input.subclassBuiltIn.disabled = value(this.builtInDisabledIconColor);
    } else {
      input.own.normal = this.titleColor;
      input.own.selected = this.selectedTitleColor;
      input.stack.normal = this.stackTitleColor;
      input.stack.selected = this.stackSelectedTitleColor;
      input.subclassExplicit.normal = value(this.subclassTitleColor);
      input.subclassExplicit.selected = value(this.subclassSelectedTitleColor);
      input.subclassExplicit.disabled = value(this.subclassDisabledTitleColor);
      input.subclassBuiltIn.normal = value(this.builtInTitleColor);
      input.subclassBuiltIn.selected = value(this.builtInSelectedTitleColor);
      input.subclassBuiltIn.disabled = value(this.builtInDisabledTitleColor);
    }
    input.selected = this.isItemSelected;
    input.enabled = this.isItemEnabled;
    input.dark = this.cylIsDark();
    input.drawsGlass = this.drawsLiquidGlass();
    input.glassTint = this.cylGlassContrastTint();
    input.tintAlpha = this.itemGlassTintAlpha;
    input.flatFill = this.cylFlatFill();
    return input;
  }

  /**
   * [EN] The EXPLICIT icon color of the current state (own, subclass-explicit, then stack; '' when none set), adapted on drawn dark glass: what tints a
   *      static image. [CN] 当前状态的显式图标颜色（自己的、子类显式、堆叠；都未设置时为 ''），在深色绘制玻璃上已适配：用于静态图片着色。
   */
  cylExplicitIconColor(): ResourceColor {
    const input: CYLAnimatedItemColorInput = this.cylColorInput(true);
    input.kind = CYLAnimatedItemContrastKindIcon;
    return CYLAnimatedItemColorResolver.explicitColor(input);
  }

  /** [EN] The cache key of a static image resource, or '' for what is not detected. [CN] 静态图片资源的缓存键；不检测的内容为 ''。 */
  private cylStaticImageKey(source: ResourceStr): string {
    return typeof source === 'object' && !cylIsSymbolResource(source) ?
      `static:${source.bundleName}:${source.moduleName}:${source.id}:${source.params?.join(',') ?? ''}` : '';
  }

  /**
   * [EN] Detects whether the static images are one color (once per resource, cached), the countdown, selected and placeholder images included.
   * [CN] 检测静态图片是否单色（每个资源一次，带缓存），包括倒计时、选中与占位图片。
   */
  cylDetectStaticImageKinds(): void {
    if (!this.tintsStaticImageAutomatically) {
      return;
    }
    for (const source of [this.image, this.selectedImage, this.countdownImage, this.placeholderImage]) {
      const key: string = this.cylStaticImageKey(source);
      if (key === '' || CYL_ANIMATED_ITEM_COLOR_COUNT_CACHE.get(key) !== undefined) {
        continue;
      }
      cylAnimatedItemDetectImageColorKind(source as Resource, this.getUIContext().getHostContext()).then((kind: string) => {
        CYL_ANIMATED_ITEM_COLOR_COUNT_CACHE.set(key, kind);
        this.cylStaticKindRevision += 1;
      });
    }
  }

  /**
   * [EN] What tints the shown static image: the explicit icon color, else the effective icon color when the rendering mode tints it
   *      (`tintsStaticImageAutomatically`), else '' (its own colors).
   * [CN] 显示中的静态图片的着色：显式图标颜色；否则当渲染方式要求着色时为生效的图标颜色（`tintsStaticImageAutomatically`）；否则为 ''（原色）。
   */
  cylStaticTintColor(): ResourceColor {
    const explicit: ResourceColor = this.cylExplicitIconColor();
    if (explicit !== '' || !this.tintsStaticImageAutomatically) {
      return explicit;
    }
    // [EN] Read so a finished detection redraws. [CN] 读取此值，使检测完成后重绘。
    if (this.cylStaticKindRevision < 0) {
      return '';
    }
    const mode: string = cylAnimatedItemEffectiveRenderingMode(this.animationRenderingMode, '', this.stackAnimationRenderingMode);
    const kind: string = CYL_ANIMATED_ITEM_COLOR_COUNT_CACHE.get(this.cylStaticImageKey(this.cylFallbackImage())) ?? CYL_COLOR_COUNT_UNKNOWN;
    return cylAnimatedItemStaticImageTints(mode, kind) ? this.cylEffectiveIconColor() : '';
  }

  /**
   * [EN] The EFFECTIVE icon color of the current state: the ONE resolution (`CYLAnimatedItemColorResolver.resolvedIconColor`). [CN] 当前状态生效的图标颜色：唯一的解析。
   */
  cylEffectiveIconColor(): ResourceColor {
    return CYLAnimatedItemColorResolver.resolvedIconColor(this.cylColorInput(true));
  }

  /** [EN] The title color of the current state: the ONE resolution (`CYLAnimatedItemColorResolver.resolvedTitleColor`). [CN] 当前状态的标题颜色：唯一的解析。 */
  cylEffectiveTitleColor(): ResourceColor {
    return CYLAnimatedItemColorResolver.resolvedTitleColor(this.cylColorInput(false));
  }

  /** [EN] The divider's color and opacity (`cylAnimatedItemDividerColor`). [CN] 分隔线的颜色与透明度。 */
  private cylDividerStyle(): CYLAnimatedItemDividerResult {
    const input = new CYLAnimatedItemDividerInput();
    input.dividerColor = this.cylInternalDividerColor;
    input.dark = this.cylIsDark();
    // [EN] The EXPLICIT normal icon color (item, else stack; no built-in): the divider derives from it at alpha 0.6, else it is the built-in
    //      divider color. [CN] 显式的普通图标颜色（条目，否则堆叠；不含内置色）：分隔线以透明度 0.6 由它推导，否则使用内置分隔色。
    const icon: ResourceColor = this.iconColor !== '' ? this.iconColor : this.stackIconColor;
    if (typeof icon === 'string') {
      input.iconColor = icon;
    }
    const result: CYLAnimatedItemDividerResult = cylAnimatedItemDividerColor(input);
    if (typeof icon !== 'string' && input.dividerColor.trim() === '') {
      // [EN] A resource / number icon color has no text to convert: draw it as it is at alpha 0.6. [CN] 资源 / 数值图标颜色无文本可转换：原样以透明度 0.6 绘制。
      result.source = 'icon';
      result.opacity = CYL_ANIMATED_ITEM_DIVIDER_ALPHA;
    }
    return result;
  }

  /** [EN] The line's fill: the text color, a non-text icon color, or the built-in `sys.color.font_secondary`. [CN] 线的填充：文本颜色、非文本图标颜色，或内置的 `sys.color.font_secondary`。 */
  private cylDividerFill(): ResourceColor {
    const style: CYLAnimatedItemDividerResult = this.cylDividerStyle();
    if (style.source === 'icon' && typeof (this.iconColor !== '' ? this.iconColor : this.stackIconColor) !== 'string') {
      return this.iconColor !== '' ? this.iconColor : this.stackIconColor;
    }
    if (style.source === 'builtin') {
      return this.cylBuiltInColor('divider');
    }
    return style.color;
  }

  @Builder
  cylDividerLine() {
    Row()
      .width(this.cylInternalDividerVertical ? 1 : this.cylInternalDividerLength)
      .height(this.cylInternalDividerVertical ? this.cylInternalDividerLength : 1)
      .backgroundColor(this.cylDividerFill())
      .opacity(this.cylDividerStyle().opacity)
  }

  /** [EN] A tint input changed: the engine state follows (the layer itself reads the properties). [CN] 着色输入变化：引擎状态随之更新（着色层本身直接读取属性）。 */
  cylTintDidChange(): void {
    this.cylEngineState.tintColor = this.cylAnimationTint();
  }

  /**
   * [EN] The default engine view's state, updated in place so the engine view sees each change; a new file gets a new
   *      source. [CN] 默认引擎视图的 state，原地更新使引擎视图看到每次变化；新文件得到新的 source。
   */
  private cylUpdateEngineState(context: CYLAnimatedItemAnimationContext): void {
    const state = this.cylEngineState;
    if (state.source.url !== this.animationUrl) {
      state.source = CYLAnimatedItemSource.parse(this.animationUrl);
    }
    state.width = this.iconSize;
    state.height = this.iconSize;
    state.speed = context.speed;
    state.loops = context.loops;
    state.drivesPlayback = this.drivesAnimationPlayback;
    state.tintColor = this.cylAnimationTint();
    state.onLoaded = context.onLoaded;
    state.onFailed = context.onFailed;
    state.onEnded = context.onEnded;
    state.onPlayer = (player: CYLAnimatedItemPlayer | undefined) => this.onAnimationPlayer?.(player);
    state.showsLastFrameWhenSelected = this.showsLastFrameWhenSelected;
    // [EN] The same helper as the hold path (`cylAnimatedItemClampProgress`: 0...1, NaN gives 0, +Infinity gives 1); the driver passes the resting progress through it again.
    // [CN] 与停住路径相同的辅助函数（`cylAnimatedItemClampProgress`：0...1，NaN 得 0，+Infinity 得 1）；驱动对静止进度会再处理一次。
    // [EN] A GIF rests on its first frame (iOS), also for `stopAnimation()`. [CN] GIF 停在第一帧（iOS），`stopAnimation()` 也一样。
    const type: string = cylAnimatedItemTypeOf(this.animationUrl);
    state.restingProgress = cylAnimatedItemRestingProgress(type, this.animationRestingProgress);
    // [EN] Last, so the engine view reads the playback above when it reacts. [CN] 最后设置，使引擎视图响应时读到上面的播放设置。
    state.selected = context.selected;
    state.restartToken = context.restartToken;
    state.holdProgress = this.cylHoldLastFrame ? this.cylHoldProgress : cylAnimatedItemRestingProgress(type, this.cylHoldProgress);
    state.holdToken = this.cylHoldToken;
    state.changed();
  }

  /** [EN] Turned off: the animation shows again. [CN] 关闭时重新显示动画。 */
  cylEndImageDidChange(): void {
    if (!this.showsImageWhenAnimationEnds) {
      this.cylShowsImageAfterEnd = false;
    }
  }

  /** [EN] The animation is drawn and not replaced by the still image. [CN] 动画已绘制且未被静态图片替换。 */
  cylAnimationShows(): boolean {
    return this.cylMakesAnimation() && this.animationLoaded && !this.cylShowsImageAfterEnd;
  }

  /**
   * [EN] Whether an engine plays the file now (made and not failed). [CN] 是否有引擎正在播放该文件（已创建且未失败）。
   */
  cylMakesAnimation(): boolean {
    return this.animationUrl.length > 0 && !this.animationFailed && CYLAnimatedItemEngines.canPlay(this.animationUrl);
  }

  /**
   * [EN] The static image of the state, or '' when there is none. [CN] 当前状态的静态图片，没有时为 ''。
   */
  cylStaticImage(): ResourceStr {
    if (this.cylIsRunning() && !this.cylIsEmpty(this.countdownImage)) {
      return this.countdownImage;
    }
    return this.cylRestingImage();
  }

  /** [EN] The static image apart from `countdownImage`. [CN] `countdownImage` 之外的静态图片。 */
  private cylRestingImage(): ResourceStr {
    if (this.isItemSelected && (!this.disabledWinsImage || this.isItemEnabled) && !this.cylIsEmpty(this.selectedImage)) {
      return this.selectedImage;
    }
    return this.image;
  }

  cylIsEmpty(image: ResourceStr): boolean {
    return typeof image === 'string' && (image as string).length === 0;
  }

  /**
   * [EN] What the icon shows under the animation: the static image, else the placeholder when there is an animation file
   *      that does not show (yet), else nothing.
   * [CN] 图标在动画下方显示的内容：静态图片；没有时，若有尚未显示的动画文件则显示占位图；否则不显示。
   */
  cylFallbackImage(): ResourceStr {
    let image: ResourceStr = this.cylStaticImage();
    if (!this.cylIsEmpty(image)) {
      return image;
    }
    let animationShows: boolean = this.cylAnimationShows();
    return (this.animationUrl.length > 0 && !animationShows) ? this.placeholderImage : '';
  }

  cylShowsIcon(): boolean {
    return !this.cylIsEmpty(this.cylFallbackImage()) || this.cylMakesAnimation();
  }

  cylAccessibilityText(): string {
    const own: string = this.itemAccessibilityText.length > 0 ? this.itemAccessibilityText : this.cylTitleText();
    // [EN] The badge is read after the item's own text; a dot adds nothing without a description (the app supplies the localized one). [CN] 角标在 item 自身文字之后朗读；没有描述时红点不追加内容（本地化描述由 App 提供）。
    // [EN] The badge's own `accessibilityDescription` wins over `badgeAccessibilityLabel`. [CN] 角标自身的 `accessibilityDescription` 优先于 `badgeAccessibilityLabel`。
    const badgeText: string = this.badgeAccessibilityLabel.length > 0 && this.cylBadge.value !== null &&
      this.cylBadge.accessibilityDescription === undefined ?
      this.badgeAccessibilityLabel : cylBadgeAccessibilityText(this.cylBadge);
    return [own, badgeText].filter((part: string) => part.length > 0).join(', ');
  }

  /**
   * [EN] Hands `badgeValue` and `badgeAttributes` to the badge: undefined clears it, a string shows it. Only a change reaches here (@Watch), so the animation
   *      does not replay.
   * [CN] 把 `badgeValue` 与 `badgeAttributes` 交给角标：undefined 清除，字符串显示。只有变化才会到这里（@Watch），因此动画不会重播。
   */
  cylBadgeDidChange(): void {
    // [EN] A key that is gone goes back to its default: a reused item must not keep another badge's style. [CN] 消失的键恢复默认值：复用的 item 不能保留另一个角标的样式。
    this.cylBadge.resetBadgeAttributes(cylRemovedBadgeKeys(this.cylAppliedBadgeKeys, this.badgeAttributes));
    this.cylAppliedBadgeKeys = this.badgeValue === undefined ?
      this.cylAppliedBadgeKeys.filter((key: string) => cylPresentBadgeKeys(this.badgeAttributes).indexOf(key) >= 0) :
      cylPresentBadgeKeys(this.badgeAttributes);
    if (this.badgeValue === undefined) {
      this.cylBadge.clearBadge();
      return;
    }
    cylApplyBadgeAttributes(this.cylBadge, this.badgeAttributes);
    this.onBadgeWillShow?.(this.cylBadge);
    this.cylBadge.showBadgeValue(this.badgeValue, cylBadgeAnimationType(this.badgeAttributes));
  }

  /** [EN] The room `reservesBadgeSpace` asks for: the badge's radius on each side. [CN] `reservesBadgeSpace` 要求的空间：每侧一个角标半径。 */
  cylBadgeReserve(): number {
    return this.reservesBadgeSpace && this.cylBadge.value !== null ? (this.cylBadge.radius ?? 4) : 0;
  }

  @Builder
  cylIcon() {
    Stack() {
      if (cylIsSymbolResource(this.cylFallbackImage())) {
        // [EN] A system symbol (`$r('sys.symbol.xmark')`): an Image draws nothing for it (B30), so it is a SymbolGlyph in
        //      `iconColor` (the theme's primary color without one). [CN] 系统符号（`$r('sys.symbol.xmark')`）：Image 不绘制它（B30），
        //      因此用 SymbolGlyph 按 `iconColor` 绘制（没有时为主题主色）。
        SymbolGlyph(this.cylFallbackImage() as Resource)
          .fontSize(this.iconSize)
          .fontColor([this.cylEffectiveIconColor()])
          .width(this.iconSize)
          .height(this.iconSize)
          .opacity(this.cylAnimationShows() ? 0 : this.cylPressedContentOpacity())
          .accessibilityLevel('no')
      } else if (!this.cylIsEmpty(this.cylFallbackImage()) && this.cylStaticTintColor() !== '') {
        // [EN] A tinted still image: the color is painted over the icon's alpha (source in), as for the animation tint below. Fill,
        //      stroke and bitmap icons all take it, their transparent parts stay transparent, and ArkUI resolves a resource color for
        //      the current light / dark mode. Not Image.fillColor: it filled the fill="none" inside of an outline SVG.
        // [CN] 着色的静态图片：把颜色绘制在图标的透明度之上（source in），与下面的动画着色相同。填充、线条与位图图标都能着色，透明部分保持透明，
        //      资源颜色由 ArkUI 按当前深浅色解析。不使用 Image.fillColor：它会填实线条 SVG 的 fill="none" 内部。
        Stack() {
          Image(this.cylFallbackImage())
            .width(this.iconSize)
            .height(this.iconSize)
            .objectFit(ImageFit.Contain)
          Column()
            .width(this.iconSize)
            .height(this.iconSize)
            .backgroundColor(this.cylStaticTintColor())
            .blendMode(BlendMode.SRC_IN)
        }
        .width(this.iconSize)
        .height(this.iconSize)
        .blendMode(BlendMode.SRC_OVER, BlendApplyType.OFFSCREEN)
        .opacity(this.cylAnimationShows() ? 0 : this.cylPressedContentOpacity())
        .accessibilityLevel('no-hide-descendants')
      } else if (!this.cylIsEmpty(this.cylFallbackImage())) {
        Image(this.cylFallbackImage())
          .width(this.iconSize)
          .height(this.iconSize)
          .objectFit(ImageFit.Contain)
          .opacity(this.cylAnimationShows() ? 0 : this.cylPressedContentOpacity())
          .accessibilityLevel('no')
      }
      if (this.cylMakesAnimation()) {
        Stack() {
        Column() {
          // [EN] One object literal whose fields read state: ArkUI passes it by reference, so the engine view gets new
          //      values (selection, speed, loops, restarts) as they change; a context object alone is rendered once.
          // [CN] 字段读取状态的单个对象字面量：ArkUI 按引用传递，引擎视图随变化获得新值（选中、速度、循环、重播）；单独的 context 对象只渲染一次。
          this.animationBuilder({
            url: this.animationUrl,
            size: this.iconSize,
            selected: this.isItemSelected,
            speed: this.animationContext.speed,
            loops: this.animationLoops,
            restartToken: this.animationRestartToken + this.cylControllerRestarts,
            onLoaded: this.animationContext.onLoaded,
            onFailed: this.animationContext.onFailed,
            onEnded: this.animationContext.onEnded,
            setRestartHandler: this.cylSetRestartHandler,
            setHoldHandler: this.cylSetHoldHandler
          })
        }
        .width(this.iconSize)
        .height(this.iconSize)
          if (this.cylAnimationTint() !== '') {
            // [EN] The tint: kept only where the animation draws, with the animation's alpha (source in).
            // [CN] 着色：只保留动画绘制的区域，并乘以动画的透明度（source in）。
            Column()
              .width(this.iconSize)
              .height(this.iconSize)
              .backgroundColor(this.cylAnimationTint())
              .blendMode(BlendMode.SRC_IN)
              .hitTestBehavior(HitTestMode.Transparent)
              .id('cyl-animated-item-tint')
          }
        }
        .width(this.iconSize)
        .height(this.iconSize)
        // [EN] An offscreen group, so the tint only meets the animation, never what is behind the item.
        // [CN] 离屏组，使着色只与动画合成，不影响条目背后的内容。
        .blendMode(this.cylAnimationTint() !== '' ? BlendMode.SRC_OVER : BlendMode.NONE, BlendApplyType.OFFSCREEN)
        .opacity(this.animationLoaded && !this.cylShowsImageAfterEnd ? this.cylAnimationAlpha() : 0)
        .accessibilityLevel('no-hide-descendants')
      }
      // [EN] The badge, last in the stack so it is above the icon and the animation: in a layer as large as the icon, so a wide badge adds no size, not touchable, hidden from accessibility.
      // [CN] 角标，位于 Stack 的最后一层，在图标与动画之上：位于与图标等大的层中，较宽的角标不增加尺寸，不可点击、对无障碍隐藏。
      if (this.cylBadge.value !== null && this.accessoryPlacement !== CYLAnimatedItemAccessoryPlacement.TopTrailing) {
        // [EN] No modifiers on CYLBadgeView itself (see there): they would move the badge off the icon's corner. [CN] CYLBadgeView 本身不加修饰符（见其说明）：否则角标会偏离图标角点。
        Stack() {
          CYLBadgeView({ badge: this.cylBadge, anchorWidth: this.iconSize, mirrorsInRightToLeft: true })
        }
        .alignContent(Alignment.TopEnd)
        .width(this.iconSize)
        .height(this.iconSize)
        .hitTestBehavior(HitTestMode.None)
      }
    }
    .alignContent(Alignment.TopEnd)
    .margin(this.cylBadgeReserve())
    // [EN] The icon keeps its size in a narrow item; only the title gives way (iOS). [CN] 窄条目中图标保持尺寸，只有标题收缩（iOS）。
    .flexShrink(0)
    // [EN] The icon group has the id `<itemId>-icon` (empty without an `itemId`), so a test can tell whether it is shown. [CN] 图标组的 id 为 `<itemId>-icon`（没有 `itemId` 时为空），测试据此判断是否显示。
    .id(this.itemId.length > 0 ? `${this.itemId}-icon` : '')
    // [EN] `iconHidden` hides the icon (and its badge) but keeps its size and place, so a host view can sit there (iOS `cylShowsIcon` ignores `isIconHidden`). [CN] `iconHidden` 隐藏图标（及其角标）但保留其大小与位置，宿主视图可放在该处（iOS 的 `cylShowsIcon` 忽略 `isIconHidden`）。
    .visibility(this.iconHidden ? Visibility.Hidden : Visibility.Visible)
    // [EN] The badge overlaps the title's side: the icon is drawn above it. With a TopTrailing accessory the wrapper orders them.
    // [CN] 角标会伸到标题一侧：图标绘制在标题之上。带 TopTrailing 附件时由外层容器排序。
    .zIndex(this.cylBadge.value !== null && this.accessoryPlacement !== CYLAnimatedItemAccessoryPlacement.TopTrailing ? 1 : 0)
  }

  /**
   * [EN] The icon with a TopTrailing accessory centred on its top trailing corner, adding no size (iOS). Drawn in the order icon,
   *      accessory, badge, as iOS. Without an icon the corner is a 1 vp anchor at the start of the title. The accessory stays when
   *      `iconHidden` hides the icon. Every nested item with its own icon draws it here from `cylGroup`, so a
   *      placement change keeps it. An icon that is only a running `countdownImage` comes here through `cylCornerTitle` with a
   *      TopTrailing accessory, so a placement change builds that one again.
   * [CN] 图标及居中于其尾部上角、不占尺寸的 TopTrailing 附件（iOS）。绘制顺序为图标、附件、角标，与 iOS 一致。没有图标时，该角是标题起始处的
   *      1 vp 锚点。`iconHidden` 隐藏图标时附件保留。自身带图标的嵌套条目都经 `cylGroup` 在此绘制图标，因此改变位置不会重建它。仅为进行中
   *      `countdownImage` 的图标，在带 TopTrailing 附件时经 `cylCornerTitle` 到达这里，因此改变位置会重建它。
   */
  @Builder
  cylCornerIcon() {
    // [EN] A Row, not a Stack: a Stack counts a child that has a `position` in its own size, a Row does not. [CN] 使用 Row 而非 Stack：Stack 会把设置了 `position` 的子组件计入自身尺寸，Row 不会。
    Row() {
      if (this.cylShowsIcon()) {
        this.cylIcon()
      } else {
        Stack()
          .width(1)
          .height(1)
      }
      if (this.cylHasAccessory() && this.accessoryPlacement === CYLAnimatedItemAccessoryPlacement.TopTrailing) {
        Stack() {
          this.cylAccessory()
        }
        // [EN] At least the accessory's box, also in an item that is smaller: the accessory is centred here, so its centre stays on the corner. [CN] 即使条目更小，也至少与附件的框一样大：附件在此居中，因此其中心保持在角上。
        .constraintSize(this.cylIsEmpty(this.accessoryImage) ? { minWidth: 44, minHeight: 44 } :
          { minWidth: cylAnimatedItemAccessorySide(this.accessoryWidth), minHeight: cylAnimatedItemAccessorySide(this.accessoryHeight) })
        .position(this.cylCornerPosition())
      }
      if (this.cylShowsIcon() && this.cylBadge.value !== null && this.accessoryPlacement === CYLAnimatedItemAccessoryPlacement.TopTrailing) {
        Stack() {
          CYLBadgeView({ badge: this.cylBadge, anchorWidth: this.iconSize, mirrorsInRightToLeft: true })
        }
        .alignContent(Alignment.TopEnd)
        .width(this.iconSize)
        .height(this.iconSize)
        .position({ start: LengthMetrics.vp(this.cylBadgeReserve()), top: LengthMetrics.vp(this.cylBadgeReserve()) })
        .hitTestBehavior(HitTestMode.None)
        .visibility(this.iconHidden ? Visibility.Hidden : Visibility.Visible)
      }
    }
    .flexShrink(0)
    .zIndex(this.cylBadge.value !== null || this.accessoryPlacement === CYLAnimatedItemAccessoryPlacement.TopTrailing ? 1 : 0)
  }

  /** [EN] The place of the TopTrailing accessory in `cylCornerIcon` (end and top, so it mirrors in right-to-left). [CN] TopTrailing 附件在 `cylCornerIcon` 中的位置（用 end 与 top，从右到左时镜像）。 */
  private cylCornerPosition(): LocalizedEdges {
    const picture: boolean = !this.cylIsEmpty(this.accessoryImage);
    const width: number = picture ? cylAnimatedItemAccessorySide(this.accessoryWidth) : 44;
    const height: number = picture ? cylAnimatedItemAccessorySide(this.accessoryHeight) : 44;
    const padding: CYLAnimatedItemPaddingValue = this.cylPaddingValue();
    const icon: boolean = this.cylShowsIcon();
    // [EN] The gap and the title's height count only with a title (iOS); a removed title reports no new height. [CN] 只有有标题时才计间距与标题高度（iOS）；移除的标题不会上报新高度。
    const titled: boolean = this.cylTitleText().length > 0;
    const shift: number = cylAnimatedItemCornerShift(this.axis === CYLAnimatedItemAxis.Vertical, this.cylItemHeight, padding,
      icon ? this.iconSize : 0, icon && titled ? this.spacing : 0, titled ? this.cylTitleHeight : 0, height);
    const corner: number = icon ? this.cylBadgeReserve() : 0.5;
    return { end: LengthMetrics.vp(corner - width / 2), top: LengthMetrics.vp(corner - height / 2 + shift) };
  }

  /**
   * [EN] Title below, accessory above it, badge on top, as iOS (`bringSubviewToFront(anchor)`). `zIndex` orders only the children of
   *      one container, so the three share this one, a Row or Column as the item's axis. It is as large as the 1 vp corner and the title,
   *      which the item then places as before. While a countdown shows `countdownImage`, that icon takes the corner's place.
   * [CN] 标题在下，附件在其上，角标在最上层，与 iOS 一致（`bringSubviewToFront(anchor)`）。`zIndex` 只在同一容器的子组件之间排序，因此三者放在这
   *      一个容器中：按条目轴向为 Row 或 Column。其尺寸为 1 vp 角点加标题，条目按原来的方式放置它。倒计时显示 `countdownImage` 时，该图标占据
   *      角点的位置。
   */
  @Builder
  cylCornerTitle() {
    if (this.axis === CYLAnimatedItemAxis.Vertical) {
      Column() {
        this.cylCornerTitleParts()
      }
      .alignItems(this.cylPlacement().crossAtStart ? HorizontalAlign.Start : HorizontalAlign.Center)
    } else {
      Row() {
        this.cylCornerTitleParts()
      }
    }
  }

  @Builder
  cylCornerTitleParts() {
    this.cylCornerIcon()
    // [EN] No `Text` for an empty title: it would still be as wide as a countdown's widest title.
    // [CN] 标题为空时不创建 `Text`：否则它仍与倒计时最宽的标题同宽。
    if (this.cylTitleText().length > 0) {
      // [EN] A Row or Column does not shrink a child by itself; a long title must wrap. [CN] Row 或 Column 默认不收缩子组件；长标题必须换行。
      Stack() {
        this.cylTitleLabel()
      }
      // [EN] No reserved room while the badge is on `countdownImage`. [CN] 角标位于 `countdownImage` 上时不预留空间。
      .margin(this.cylBadgeIsOnTitle() ? this.cylBadgeReserve() : 0)
      .flexShrink(1)
    }
    if (this.cylBadgeIsOnTitle()) {
      // [EN] The 1 vp anchor of `cylTitle`, on the title's top trailing corner: a `position` adds no size. On the vertical axis the
      //      1 vp corner lies above the title. [CN] 与 `cylTitle` 相同的 1 vp 锚点，位于标题尾部上角：设置 `position` 不占尺寸。竖排时 1 vp
      //      角点位于标题上方。
      Stack() {
        CYLBadgeView({ badge: this.cylBadge, anchorWidth: 1, mirrorsInRightToLeft: true })
      }
      .width(1)
      .height(1)
      .position({ end: LengthMetrics.vp(this.cylBadgeReserve()),
        top: LengthMetrics.vp(this.cylBadgeReserve() + (this.axis === CYLAnimatedItemAxis.Vertical ? 1 : 0)) })
      .zIndex(2)
      .hitTestBehavior(HitTestMode.None)
      .visibility(this.iconHidden ? Visibility.Hidden : Visibility.Visible)
    }
  }

  @Builder
  cylAccessory() {
    if (!this.cylIsEmpty(this.accessoryImage) || this.accessoryText.length > 0) {
      Row() {
        if (!this.cylIsEmpty(this.accessoryImage)) {
          Image(this.accessoryImage).width(cylAnimatedItemAccessorySide(this.accessoryWidth)).height(cylAnimatedItemAccessorySide(this.accessoryHeight)).objectFit(ImageFit.Contain)
            .id(this.itemId.length > 0 ? `${this.itemId}-accessory-image` : '')
        } else {
          Text(this.accessoryText).fontSize(this.titleFontSize).fontColor(this.cylEffectiveTitleColor())
        }
      }
      // [EN] A picture's box, and so its tap area, is the accessory size, as iOS; a text keeps at least 44 x 44. [CN] 图片附件的框（即点击区域）就是附件尺寸，与 iOS 一致；文字附件至少 44 x 44。
      .constraintSize(this.cylIsEmpty(this.accessoryImage) ? { minWidth: 44, minHeight: 44 } :
        { minWidth: cylAnimatedItemAccessorySide(this.accessoryWidth), minHeight: cylAnimatedItemAccessorySide(this.accessoryHeight) })
      .justifyContent(FlexAlign.Center)
      .flexShrink(0)
      // [EN] An inline accessory keeps `spacing` from the icon and title, as on Android (B21). [CN] 行内附件与图标、标题保持 `spacing`，与 Android 相同（B21）。
      // [EN] No gap without an icon or title, nor next to a picture 0 wide (iOS measures without the spacing then, `contentSizeThatFits`; its `layoutContent` still reserves it). [CN] 没有图标和标题时，或图片宽度为 0 时没有间距（iOS 此时测量时不计 spacing，见 `contentSizeThatFits`；其 `layoutContent` 仍会预留）。
      .margin(!this.cylShowsIconOrTitle() || (!this.cylIsEmpty(this.accessoryImage) && cylAnimatedItemAccessorySide(this.accessoryWidth) === 0) ? 0 :
        this.accessoryPlacement === CYLAnimatedItemAccessoryPlacement.Leading ? { end: LengthMetrics.vp(this.spacing) } :
          this.accessoryPlacement === CYLAnimatedItemAccessoryPlacement.Trailing ? { start: LengthMetrics.vp(this.spacing) } : 0)
      .accessibilityGroup(true)
      .accessibilityText(this.cylAccessoryLabel())
      // [EN] A labelled accessory is its own screen reader focus; one without a label is not reachable, as on iOS. [CN] 有标签的附件是独立的屏幕朗读焦点；没有标签的不可达，与 iOS 一致。
      .accessibilityLevel(this.cylAccessoryLabel().length > 0 ? 'yes' : 'no-hide-descendants')
      .id(this.itemId.length > 0 ? `${this.itemId}-accessory` : '')
      .onClick(() => {
        if (this.isItemEnabled && this.onAccessoryTap) {
          this.onAccessoryTap();
        }
      })
      // [EN] A drag that starts on the accessory reports no accessory tap. [CN] 从附件上开始的拖动不上报附件点击。
      .onGestureJudgeBegin((info: GestureInfo, event: BaseGestureEvent) => this.cylJudgeGesture(info, event))
    }
  }

  @Builder
  cylTitle() {
    if (this.cylTitleText().length > 0) {
      if (this.cylBadgeIsOnTitle()) {
        // [EN] No icon: the badge sits on the title's top trailing corner, through a 1 vp anchor there (`anchorWidth` 1 keeps the centre 2 vp outside the
        //      corner in both directions). Not zero-size: such an anchor was drawn at the title's leading corner although layout placed it right.
        //      The title has no leading gap without an icon.
        // [CN] 没有图标：角标通过位于标题尾部上角的 1 vp 锚点显示在该角上（`anchorWidth` 为 1，两种方向下中心都在角点外 2 vp）。不能用零尺寸：
        //      布局位置正确，但画面上它出现在标题的前部上角。没有图标时标题没有前导间距。
        Stack() {
          this.cylTitleLabel()
          Stack() {
            CYLBadgeView({ badge: this.cylBadge, anchorWidth: 1, mirrorsInRightToLeft: true })
          }
          .width(1)
          .height(1)
          // [EN] `iconHidden` also hides a badge that sits on the title, as iOS. [CN] `iconHidden` 也隐藏位于标题上的角标，与 iOS 一致。
          .visibility(this.iconHidden ? Visibility.Hidden : Visibility.Visible)
        }
        .alignContent(Alignment.TopEnd)
        .margin(this.cylBadgeReserve())
        // [EN] No `zIndex`: a title with a TopTrailing accessory over it is drawn by `cylCornerTitle`.
        // [CN] 不设置 `zIndex`：带 TopTrailing 附件的标题由 `cylCornerTitle` 绘制。
      } else {
        this.cylTitleLabel()
      }
    }
  }

  /** [EN] A badge shows and the item has a title and no icon. [CN] 有角标，且 item 有标题、没有图标。 */
  private cylBadgeIsOnTitle(): boolean {
    return this.cylBadge.value !== null &&
      cylAnimatedItemBadgeAnchor(this.cylShowsIcon(), this.cylTitleText(), this.cylInternalDivider) === CYLAnimatedItemBadgeAnchorPlace.title;
  }

  @Builder
  cylTitleLabel() {
    Text(this.cylTitleText())
      .fontSize(this.titleFontSize)
      .fontColor(this.cylIsRunning() ? this.countdownRunningTitleColor : this.cylEffectiveTitleColor())
      .opacity(this.cylPressedContentOpacity())
      .constraintSize({ minWidth: this.cylCountdownMinWidth() })
      .maxLines(this.titleLines > 0 ? Math.floor(this.titleLines) : CYL_UNLIMITED_LINES)
      .textOverflow({ overflow: this.titleLines > 0 ? TextOverflow.Ellipsis : TextOverflow.None })
      // [EN] A title of several lines is centred on both axes, as iOS. [CN] 多行标题在两个轴向上都居中，与 iOS 一致。
      .textAlign(TextAlign.Center)
      .margin(this.cylShowsIcon() ? this.cylLeadingGap(this.spacing) : 0)
      .accessibilityLevel('no')
      .onSizeChange((_: SizeOptions, value: SizeOptions) => {
        this.cylTitleHeight = value.height as number;
      })
  }

  /**
   * [EN] A gap before a part: above it on the vertical axis, before it on the horizontal one. `start`, not `left`, so it stays between the
   *      parts in right-to-left. [CN] 某部分之前的间距：纵向在其上方，横向在其前方。使用 `start` 而非 `left`，从右到左时间距仍在两部分之间。
   */
  private cylLeadingGap(gap: number): LocalizedMargin {
    return this.axis === CYLAnimatedItemAxis.Vertical ? { top: LengthMetrics.vp(gap) } : { start: LengthMetrics.vp(gap) };
  }

  /** [EN] Whether the icon or the title shows (an inline accessory keeps `spacing` from them). [CN] 是否显示图标或标题（行内附件与它们保持 `spacing`）。 */
  private cylShowsIconOrTitle(): boolean {
    return this.cylShowsIcon() || this.cylTitleText().length > 0;
  }

  /**
   * [EN] A TopTrailing accessory on an item with no icon of its own: `cylCornerTitle` draws it, a countdown button too. A countdown
   *      that starts, runs or ends, the title and the badge do not change this, so none of them builds the accessory again.
   *      An item that gains or loses its own icon here (an image set at run time, a `selectedImage` without `image` as the selection
   *      changes, an animation that fails with no image or placeholder) builds the accessory, title and badge again: keeping them
   *      needs one layout for every item with an icon.
   * [CN] 自身没有图标的 item 带有 TopTrailing 附件：由 `cylCornerTitle` 绘制，倒计时按钮也是如此。倒计时开始、进行、结束以及标题和角标
   *      都不影响取值，因此它们不会重建附件。item 在此获得或失去自己的图标时（运行时设置图片；只有 `selectedImage` 没有 `image` 而选中状态
   *      变化；动画失败且没有图片或占位图），附件、标题和角标会重建：要保留它们，所有带图标的 item 须使用同一种布局。
   */
  private cylTitleHoldsCorner(): boolean {
    return !this.cylShowsIconAtRest() && this.cylHasAccessory() &&
      this.accessoryPlacement === CYLAnimatedItemAccessoryPlacement.TopTrailing;
  }

  /**
   * [EN] `cylShowsIcon` apart from `countdownImage`, which shows only while a countdown runs.
   * [CN] 不计 `countdownImage`（仅在倒计时进行时显示）的 `cylShowsIcon`。
   */
  private cylShowsIconAtRest(): boolean {
    return !this.cylIsEmpty(this.cylRestingImage()) || this.cylMakesAnimation() ||
      (this.animationUrl.length > 0 && !this.cylIsEmpty(this.placeholderImage));
  }

  /** [EN] An accessory is set: a picture or a text. [CN] 设置了附件：图片或文字。 */
  private cylHasAccessory(): boolean {
    return !this.cylIsEmpty(this.accessoryImage) || this.accessoryText.length > 0;
  }

  /** [EN] An accessory beside the icon and title (Leading or Trailing): it takes a side of the item, as iOS. [CN] 图标与标题旁的附件（Leading 或 Trailing）：占据条目的一侧，与 iOS 一致。 */
  private cylHasInlineAccessory(): boolean {
    return this.cylHasAccessory() && this.accessoryPlacement !== CYLAnimatedItemAccessoryPlacement.TopTrailing;
  }

  /** [EN] What a screen reader says for the accessory. [CN] 屏幕朗读对附件读出的内容。 */
  private cylAccessoryLabel(): string {
    return this.accessoryAccessibilityText.length > 0 ? this.accessoryAccessibilityText : this.accessoryText;
  }

  /**
   * [EN] Whether the accessory needs a screen reader focus of its own. The item is then not one grouped element: ArkUI has no
   *      custom accessibility action (iOS offers the accessory as one), and a grouped element keeps its children from getting focus.
   * [CN] 附件是否需要独立的屏幕朗读焦点。此时条目不再是单个组合元素：ArkUI 没有自定义无障碍操作（iOS 以操作方式提供附件），而组合元素的子组件无法获得焦点。
   */
  private cylAccessoryIsFocusable(): boolean {
    return this.cylHasAccessory() && this.cylAccessoryLabel().length > 0 && !this.isBare && !this.cylInternalDivider;
  }

  /**
   * [EN] Whether the icon and title sit in their own Flex, beside the accessory: every item that is not bare, with an accessory or
   *      not, so that adding one at run time does not rebuild the icon and reload its animation.
   * [CN] 图标与标题是否位于自己的 Flex 中（附件在其旁）：所有非 `isBare` 的条目，无论是否有附件，使运行时添加附件不会重建图标、重新加载动画。
   * [EN] On a bare item, adding the first accessory at run time still rebuilds the icon. [CN] 对 `isBare` 条目，运行时首次添加附件仍会重建图标。
   */
  private cylNests(): boolean {
    return !this.isBare || this.cylHasAccessory();
  }

  @Builder
  cylGroup() {
    if (this.cylTitleHoldsCorner()) {
      this.cylCornerTitle()
    } else {
      if (this.cylShowsIcon() && this.cylNests()) {
        this.cylCornerIcon()
      } else if (this.cylShowsIcon()) {
        this.cylIcon()
      }
      this.cylTitle()
    }
  }

  @Builder
  cylContent() {
    if (!this.cylNests()) {
      this.cylGroup()
    } else {
      if (this.accessoryPlacement === CYLAnimatedItemAccessoryPlacement.Leading) {
        this.cylAccessory()
      }
      // [EN] The icon and title, aligned in the room the accessory leaves (iOS). [CN] 图标与标题，在附件留下的空间内对齐（iOS）。
      Flex({
        direction: this.axis === CYLAnimatedItemAxis.Vertical ? FlexDirection.Column : FlexDirection.Row,
        alignItems: this.cylPlacement().crossAtStart ? ItemAlign.Start : ItemAlign.Center,
        justifyContent: this.cylPlacement().mainAtStart ? FlexAlign.Start : FlexAlign.Center
      }) {
        this.cylGroup()
      }
      // [EN] Grows only across the room beside an accessory; grown down, a vertical item in a Scroll or List would be as high as the viewport. [CN] 仅在附件旁的宽度上增长；若向下增长，Scroll 或 List 中的竖排条目会与视口同高。
      .flexGrow(!this.sizesToContent && this.axis === CYLAnimatedItemAxis.Vertical && this.cylHasInlineAccessory() ? 1 : 0)
      .width(this.sizesToContent ? 'auto' : (this.axis === CYLAnimatedItemAxis.Vertical && !this.cylHasInlineAccessory() ? '100%' : undefined))
      .height(this.sizesToContent ? 'auto' : undefined)
      .zIndex(this.cylBadge.value !== null ? 1 : 0)
      if (this.accessoryPlacement === CYLAnimatedItemAccessoryPlacement.Trailing) {
        this.cylAccessory()
      }
    }
  }

  /** [EN] Bare and only an icon: no title, no accessory beside it (a TopTrailing one adds no size). [CN] 纯图标模式且只有图标：没有标题，旁边没有附件（TopTrailing 附件不占尺寸）。 */
  private cylIsBareIcon(): boolean {
    return this.isBare && this.cylTitleText().length === 0 && !this.cylHasInlineAccessory();
  }

  /**
   * [EN] Whether any `item…` background property is set. [CN] 是否设置了任一 `item…` 背景属性。
   */
  private cylUsesItemBackground(): boolean {
    return this.itemBackgroundStyle !== CYLAnimatedItemBackgroundStyle.flat || this.itemBackgroundColor !== '' ||
      this.itemCornerRadius >= 0 || this.itemBorderWidth > 0 || this.itemBorderColor !== '';
  }

  /**
   * [EN] Whether the Liquid Glass is drawn: the style asks for it and `CYLLiquidGlass.isActive()`. [CN] 是否绘制液态玻璃：样式要求且 `CYLLiquidGlass.isActive()`。
   */
  private cylItemGlassDrawn(): boolean {
    return this.drawsLiquidGlass();
  }

  /**
   * [EN] The glass button's press motion (`CYLAnimatedItemGlassPress`): only for an enabled item of its own whose Liquid Glass is
   *      drawn (a bare icon takes no touches). A draggable item swells and lights but is not pulled: the drag owns the movement.
   * [CN] 玻璃按钮的按压动效（`CYLAnimatedItemGlassPress`）：仅用于可用、绘制了液态玻璃的独立条目（纯图标不接收触摸）。可拖拽的条目只鼓起与
   *      发光、不拉动：移动归拖拽。
   */
  private cylGlassPressable(): boolean {
    return this.cylItemGlassDrawn() && this.cylEnabled() && !this.isBare && !this.cylInternalDivider;
  }

  private cylGlassTouch(event: TouchEvent): void {
    if (event.touches.length === 0) {
      return;
    }
    if (!this.cylGlassPressable() && !this.cylGlassHeld) {
      return;
    }
    const touch: TouchObject = event.touches[0];
    if (event.type === TouchType.Down) {
      this.cylGlassHeld = true;
      this.cylGlassWidth = Number(event.target.area.width);
      this.cylGlassHeight = Number(event.target.area.height);
      this.cylGlassDownX = touch.windowX;
      this.cylGlassDownY = touch.windowY;
      this.cylGlassTouchX = touch.x;
      this.cylGlassTouchY = touch.y;
      this.cylGlassSwell();
      this.cylGlassMove(0, 0);
    } else if (this.cylGlassHeld && event.type === TouchType.Move) {
      if (this.isDragEnabled) {
        return;
      }
      const pair: CYLAnimatedItemGlassPair = CYLAnimatedItemGlassPress.pull(this.cylGlassWidth, this.cylGlassHeight,
        touch.windowX - this.cylGlassDownX, touch.windowY - this.cylGlassDownY, touch.x, touch.y);
      this.cylGlassMove(pair.x, pair.y);
    } else if (this.cylGlassHeld && (event.type === TouchType.Up || event.type === TouchType.Cancel)) {
      this.cylGlassHeld = false;
      this.cylGlassSwell();
      this.cylGlassMove(0, 0);
    }
  }

  /** [EN] The light where the press landed comes up, or sinks back. [CN] 按压点的光升起或退去。 */
  private cylGlassSwell(): void {
    const spring: CYLAnimatedItemGlassSpring = CYLAnimatedItemGlassPress.lightSpring(this.cylGlassHeld);
    this.getUIContext().animateTo({ curve: curves.interpolatingSpring(0, 1, spring.stiffness, spring.damping) }, () => {
      this.cylGlassLight = this.cylGlassHeld ? 1 : 0;
    });
  }

  /** [EN] The swell and the pull, `x` and `y` vp from rest. [CN] 鼓起与拉动，`x`、`y` 为离静止位置的 vp。 */
  private cylGlassMove(x: number, y: number): void {
    const size: number = Math.max(this.cylGlassWidth, this.cylGlassHeight);
    const pressed: CYLAnimatedItemGlassSpring = CYLAnimatedItemGlassPress.pressSpring();
    const pulled: CYLAnimatedItemGlassSpring = CYLAnimatedItemGlassPress.pullSpring(this.cylGlassHeld, size);
    const grow: number = this.cylGlassHeld ? CYLAnimatedItemGlassPress.pressScale(this.cylGlassWidth) : 1;
    const scale: CYLAnimatedItemGlassPair = CYLAnimatedItemGlassPress.scale(grow, x, y, this.cylGlassWidth, this.cylGlassHeight);
    // [EN] A stretch follows the pull and wobbles back with it; else the press spring. [CN] 拉伸随拉动并一起弹回；否则用按压弹簧。
    const stretched: boolean = x !== 0 || y !== 0 || this.cylGlassPullX !== 0 || this.cylGlassPullY !== 0;
    const spring: CYLAnimatedItemGlassSpring = stretched ? pulled : pressed;
    this.getUIContext().animateTo({ curve: curves.interpolatingSpring(0, 1, spring.stiffness, spring.damping) }, () => {
      this.cylGlassScaleX = scale.x;
      this.cylGlassScaleY = scale.y;
    });
    this.getUIContext().animateTo({ curve: curves.interpolatingSpring(0, 1, pulled.stiffness, pulled.damping) }, () => {
      this.cylGlassPullX = x;
      this.cylGlassPullY = y;
    });
  }

  /** [EN] The light of the press, under the content, in the item's rounded shape. [CN] 按压的光：位于内容之下，限于条目的圆角形状内。 */
  @Builder
  private cylGlassLightLayer() {
    Column()
      .width(this.cylGlassWidth)
      .height(this.cylGlassHeight)
      .position({ x: 0, y: 0 })
      .borderRadius(this.cylItemCornerRadius())
      .radialGradient({
        center: [this.cylGlassTouchX, this.cylGlassTouchY],
        radius: CYLAnimatedItemGlassPress.lightRadius(this.cylGlassWidth, this.cylGlassHeight),
        colors: [[CYLAnimatedItemGlassPress.lightColor(CYLLiquidGlass.isDark()), 0], ['#00FFFFFF', 1]]
      })
      .opacity(this.cylGlassLight)
      .hitTestBehavior(HitTestMode.None)
      .accessibilityLevel('no')
  }

  /** [EN] A touch: tracks the pressed look (only with `itemHighlightedBackgroundColor`). [CN] 触摸：跟踪按下外观（仅在设置了 `itemHighlightedBackgroundColor` 时）。 */
  private cylTouchChanged(event: TouchEvent): void {
    const down: boolean = event.type === TouchType.Down;
    if (!down && event.type !== TouchType.Up && event.type !== TouchType.Cancel) {
      return;
    }
    // [EN] A finger that lands while another one is still on the item belongs to the same touch: it resets nothing. A finger that is no
    //      longer in `touches` (its Up was never delivered) does not count.
    // [CN] 在另一根手指仍按在条目上时落下的手指属于同一次触摸：不重置任何状态。已不在 `touches` 中的手指（没有收到它的抬起）不计入。
    const id: number = event.changedTouches[0]?.id ?? 0;
    const others: number[] = this.cylTouchIds.filter((held: number) => held !== id &&
      event.touches.some((touch: TouchObject) => touch.id === held));
    this.cylTouchIds = down ? others.concat(id) : others;
    const starts: boolean = down && others.length === 0;
    if (starts) {
      this.cylDragBegan = false;
      this.cylLongPressed = false;
    }
    if (!CYLAnimatedItemColorResolver.isSet(this.itemHighlightedBackgroundColor) && !this.cylIsCountdown()) {
      return;
    }
    if (starts) {
      this.cylPressed = true;
    } else if (!down) {
      this.cylPressed = false;
    }
  }

  /** [EN] A pressed countdown item dims its still icon and title, as on iOS. [CN] 按下的倒计时条目其静态图标与标题变淡，与 iOS 相同。 */
  private cylPressedContentOpacity(): number {
    return this.cylPressed && this.cylIsCountdown() ? 0.5 : 1;
  }

  /**
   * [EN] Which gestures may still begin, as on iOS, where the pan, the tap and the long press of one view exclude each other: no tap
   *      after a drag began; no long press for a touch whose drag began, or without `onItemLongPress` (iOS begins one only when the
   *      delegate implements `animatedItemViewDidLongPress:`), so a slow press stays a tap; and a pan only when it may become a drag:
   *      not after a handled long press, not from a mouse wheel or touchpad scroll, only with `isDragEnabled`, and not vetoed
   *      (`shouldBeginDrag`, asked here, before the recognition). A refused pan leaves the touch to a parent Scroll.
   * [CN] 哪些手势还能开始，与 iOS 一致（同一视图的平移、点击与长按互斥）：拖动开始后不再有点击；已开始拖动的触摸没有长按，未设置 `onItemLongPress`
   *      时也没有长按（iOS 只在代理实现了 `animatedItemViewDidLongPress:` 时开始长按），因此慢速按下仍是点击；平移只有在可能成为拖动时才开始：
   *      处理过长按之后不开始，鼠标滚轮或触控板滚动不开始，仅在 `isDragEnabled` 时，且未被否决（`shouldBeginDrag` 在此处、识别之前询问）。
   *      被拒绝的平移把触摸留给父 Scroll。
   */
  private cylJudgeGesture(info: GestureInfo, event: BaseGestureEvent): GestureJudgeResult {
    let refused: boolean = false;
    if (info.type === GestureControl.GestureType.CLICK) {
      refused = this.cylDragBegan;
    } else if (info.type === GestureControl.GestureType.LONG_PRESS_GESTURE) {
      refused = this.cylDragBegan || this.onItemLongPress === undefined;
    } else if (info.type === GestureControl.GestureType.PAN_GESTURE) {
      // [EN] The long press and the wheel first, so the veto is not asked for a pan that cannot be a drag. [CN] 先看长按与滚轮，使否决回调不会为不可能成为拖动的平移被询问。
      this.cylDragAllowed = !this.cylLongPressed && (event.axisVertical ?? 0) === 0 && (event.axisHorizontal ?? 0) === 0 &&
        this.cylDrag.allows(this.isDragEnabled, this.shouldBeginDrag);
      refused = !this.cylDragAllowed;
    }
    return refused ? GestureJudgeResult.REJECT : GestureJudgeResult.CONTINUE;
  }

  /** [EN] The animation's alpha: `itemDisabledAnimationAlpha` while disabled, else 1. [CN] 动画的透明度：禁用时为 `itemDisabledAnimationAlpha`，否则为 1。 */
  private cylAnimationAlpha(): number {
    const alpha: number | undefined = this.itemDisabledAnimationAlpha;
    return !this.isItemEnabled && alpha !== undefined ? Math.min(1, Math.max(0, alpha)) : 1;
  }

  /**
   * [EN] The corner radius: the host's value, else a capsule for the drawn Liquid Glass (the rule `0: automatic, a capsule` that
   *      CollectionViewClassifyMenu's tags had, moved here) and square for flat. [CN] 圆角：宿主设置的值，否则绘制液态玻璃时为胶囊
   *      （CollectionViewClassifyMenu 的标签曾有的「0 为自动，即胶囊」规则，移到这里），扁平时为直角。
   */
  private cylItemCornerRadius(): number {
    return CYLAnimatedItemBackgroundModifier.resolvedCornerRadius(this.itemBackgroundStyle, this.itemCornerRadius);
  }

  /**
   * [EN] The background color: the tint over the glass blur, else the solid fill, '' meaning transparent. [CN] 背景色：玻璃模糊之上的着色，否则为纯色填充；'' 表示透明。
   */
  private cylItemBackgroundColor(): ResourceColor {
    if (this.cylPressed && this.cylEnabled() && CYLAnimatedItemColorResolver.isSet(this.itemHighlightedBackgroundColor)) {
      const pressed: ResourceColor = this.itemHighlightedBackgroundColor as ResourceColor;
      return this.cylItemGlassDrawn() ? CYLAnimatedItemBackgroundModifier.glassTint(pressed, this.itemGlassTintAlpha) : pressed;
    }
    // [EN] The glass tint is translucent (and a default frosted tint when none is set): the shared rule of the modifier. [CN] 玻璃着色是半透明的（未设置时为默认磨砂着色）：与修饰器共用同一规则。
    if (this.cylItemGlassDrawn()) {
      return CYLAnimatedItemBackgroundModifier.glassTint(this.itemBackgroundColor !== '' ? this.itemBackgroundColor : Color.Transparent, this.itemGlassTintAlpha);
    }
    return this.itemBackgroundColor !== '' ? this.itemBackgroundColor : Color.Transparent;
  }

  /** [EN] Where the content sits in the item for the axis and alignment (a method: `build()` takes no statements). [CN] 按轴与对齐得到内容在条目中的位置（用方法：`build()` 内不能放语句）。 */
  private cylPlacement(): CYLAnimatedItemPlacementValue {
    return cylAnimatedItemPlacement(this.axis === CYLAnimatedItemAxis.Vertical, this.alignment);
  }

  build() {
    // [EN] With an inner Flex (`cylNests`) the parts are centred here and `alignment` works inside it; a bare item without an accessory is aligned here. [CN] 有内层 Flex（`cylNests`）时，各部分在此居中，`alignment` 在内层生效；没有附件的 `isBare` 条目在此对齐。
    Flex({
      direction: cylAnimatedItemRootIsRow(this.axis === CYLAnimatedItemAxis.Vertical, this.cylHasInlineAccessory()) ? FlexDirection.Row : FlexDirection.Column,
      alignItems: !this.cylNests() && this.cylPlacement().crossAtStart ? ItemAlign.Start : ItemAlign.Center,
      justifyContent: !this.cylNests() && this.cylPlacement().mainAtStart ? FlexAlign.Start : FlexAlign.Center
    }) {
      if (this.cylInternalDivider) {
        this.cylDividerLine()
      } else {
        if (this.cylGlassPressable() && this.cylGlassWidth > 0) {
          this.cylGlassLightLayer()
        }
        this.cylContent()
      }
    }
    .padding(this.cylInternalDivider ? 0 : this.cylPadding())
    .backgroundEffect(this.cylItemGlassDrawn() ?
      { radius: CYLLiquidGlass.BLUR_RADIUS, saturation: CYLLiquidGlass.BLUR_SATURATION, brightness: CYLLiquidGlass.LIGHT_BRIGHTNESS } :
      { radius: 0 })
    .backgroundColor(this.cylIsCountdown() ? CYL_COUNTDOWN_FILL : this.cylItemBackgroundColor())
    .borderRadius(this.cylIsCountdown() ? 6 : this.cylItemCornerRadius())
    .borderWidth(this.cylIsCountdown() ? 0.5 : this.itemBorderWidth)
    .borderColor(this.cylIsRunning() ? '#C7C7CC' : (this.cylUsesItemBackground() && this.itemBorderColor !== '' ?
      this.itemBorderColor : this.countdownBorderColor))
    // [EN] A badged item is not clipped: the badge and its animation may go past the item's bounds (iOS puts it above a host
    //      that clips). The glass and the fill keep their round corners through `borderRadius`. It is also drawn above its siblings.
    // [CN] 带角标的条目不裁剪：角标及其动画可以超出条目边界（iOS 把角标放在会裁剪的宿主之上）。玻璃与填充仍由 `borderRadius` 保持圆角。
    //      它还绘制在同级视图之上。
    .clip(this.cylItemGlassDrawn() && this.cylBadge.value === null &&
      !(this.accessoryPlacement === CYLAnimatedItemAccessoryPlacement.TopTrailing && this.cylHasAccessory()))
    .zIndex(this.cylBadge.value !== null ? 1 : 0)
    .translate({ x: cylAnimatedItemDragOffset(this.cylDragging, this.cylDragX) + (this.cylGlassPressable() ? this.cylGlassPullX : 0),
      y: cylAnimatedItemDragOffset(this.cylDragging, this.cylDragY) + (this.cylGlassPressable() ? this.cylGlassPullY : 0) })
    .scale({ x: this.cylGlassPressable() ? this.cylGlassScaleX : 1, y: this.cylGlassPressable() ? this.cylGlassScaleY : 1 })
    // [EN] The width rule: a Row `Flex` without a size fills its parent's width. A vertical item has no width of its own, so it is given
    //      `100%` of the parent's width so that `alignment` has room to work. So an item that is not an internal divider, not a bare icon
    //      and not `sizesToContent` gets `undefined` when it is horizontal and `100%` when it is vertical. A host that wants a narrower item
    //      gives it a width; in a Row without a weight or a width such an item takes the rest of the Row. A bare icon (a host's tab icon,
    //      no title, no accessory) is exactly the icon, so a host can place things against its edges: the tab bar puts the badge at the
    //      icon's top-right, and an item as wide as the tab slot would put it at the icon's top-left (HarmonyOS issue list #51).
    //      `sizesToContent` is `auto`.
    // [CN] 宽度规则：未设置尺寸的 Row `Flex` 填满父组件的宽度。竖排条目自己没有宽度，所以给它父组件宽度的 `100%`，使 `alignment` 有空间起作用。
    //      因此既不是内部分隔线、也不是纯图标、也不是 `sizesToContent` 的条目：横排时为 `undefined`，竖排时为 `100%`。想要更窄条目的宿主给它设置
    //      宽度；在没有权重也没有宽度的 Row 中，这样的条目会占满 Row 的剩余空间。纯图标（宿主的 Tab 图标，无标题、无附件）的尺寸就是图标尺寸，
    //      宿主才能依据其边缘布局：TabBar 把角标放在图标右上角，而与 Tab 槽位同宽的条目会把角标放到图标左上角（鸿蒙问题列表 #51）。
    //      `sizesToContent` 为 `auto`。
    .width(this.cylInternalDivider ? (this.cylInternalDividerVertical ? 1 : this.cylInternalDividerLength) :
      (this.cylIsBareIcon() ? cylAnimatedItemBareSide(this.iconSize, this.contentInsetLeft, this.contentInsetRight) :
        (this.sizesToContent ? 'auto' : (this.axis === CYLAnimatedItemAxis.Vertical ? '100%' : undefined))))
    .height(this.cylInternalDivider ? (this.cylInternalDividerVertical ? this.cylInternalDividerLength : 1) :
      (this.cylIsBareIcon() ? cylAnimatedItemBareSide(this.iconSize, this.contentInsetTop, this.contentInsetBottom) :
        (this.sizesToContent ? 'auto' : undefined)))
    .opacity(this.cylEnabled() ? 1 : 0.5)
    // [EN] An item with its own content insets is as high as content plus insets (iOS has no minimum height). [CN] 设置了内容内边距的条目高度为内容加内边距（iOS 没有最小高度）。
    .constraintSize({ minHeight: this.isBare || this.cylInternalDivider ||
      cylAnimatedItemHasInsets(this.contentInsetTop, this.contentInsetBottom, this.contentInsetLeft, this.contentInsetRight) ? 0 : 44 })
    .hitTestBehavior(this.isBare || this.cylInternalDivider ? HitTestMode.None : HitTestMode.Default)
    .accessibilityLevel(this.isBare || this.cylInternalDivider ? 'no-hide-descendants' : (this.cylAccessoryIsFocusable() ? 'yes' : 'auto'))
    .accessibilityGroup(!this.cylAccessoryIsFocusable())
    .accessibilityText(this.cylAccessibilityText())
    .accessibilityDescription(this.isItemSelected && this.selectedDescription.length > 0 ?
      [this.itemDescription, this.selectedDescription].filter((part: string) => part.length > 0).join(', ') : this.itemDescription)
    .id(this.itemId)
    .onSizeChange((_: SizeOptions, value: SizeOptions) => {
      this.cylItemHeight = value.height as number;
    })
    .onVisibleAreaChange([0.0, 0.01], (isVisible: boolean) => {
      this.cylLifecycle?.visibleAreaChanged(isVisible);
    })
    .onAttach(() => {
      this.cylLifecycle?.windowAttached();
    })
    .onDetach(() => {
      this.cylLifecycle?.windowDetached();
    })
    .onClick(() => {
      this.cylHandleTap();
    })
    .onTouch((event: TouchEvent) => {
      this.cylTouchChanged(event);
      this.cylGlassTouch(event);
    })
    .onGestureJudgeBegin((info: GestureInfo, event: BaseGestureEvent) => this.cylJudgeGesture(info, event))
    .gesture(
      LongPressGesture()
        .onAction(() => {
          if (this.cylEnabled() && this.onItemLongPress) {
            this.cylLongPressed = true;
            // [EN] The long press takes the touch: the pressed look ends, as iOS cancels the control's touch. [CN] 长按接管触摸：按下外观结束，与 iOS 取消控件的触摸一致。
            this.cylPressed = false;
            this.onItemLongPress();
          }
        })
    )
    .parallelGesture(
      PanGesture()
        .onActionStart(() => {
          // [EN] A new drag starts at 0, not at the offset where the last one ended. An item that stays displaced because
          //      `dragMovesView` was switched off during a drag is left where it is until a drag moves the view again.
          // [CN] 新的拖动从 0 开始，而不是上一次结束时的偏移。因拖动期间关闭 `dragMovesView` 而停在偏移处的条目保持原位，直到某次拖动再次移动视图。
          if (this.cylDrag.begin(this.cylDragAllowed) && this.dragMovesView) {
            this.cylDragX = 0;
            this.cylDragY = 0;
            this.cylDragging = true;
          }
          this.cylDragAllowed = false;
          if (this.cylDrag.active) {
            this.cylDragBegan = true;
            // [EN] The drag takes the touch: the pressed look ends, as iOS cancels the control's touch. [CN] 拖动接管触摸：按下外观结束，与 iOS 取消控件的触摸一致。
            this.cylPressed = false;
            this.onItemDragStart?.();
          }
        })
        .onActionUpdate((event: GestureEvent) => {
          // [EN] Only a drag that moves the view writes state, so other pans (a list scrolling over the item) do not render it
          //      again on every frame. [CN] 只有移动视图的拖动才写入状态，其他平移（列表在条目上滚动）不会每帧重新渲染它。
          // [EN] `dragMovesView` is read on every move, as iOS. [CN] 每次移动都读取 `dragMovesView`，与 iOS 一致。
          if (this.cylDrag.active && this.dragMovesView) {
            this.cylDragging = true;
            this.cylDragX = event.offsetX;
            this.cylDragY = event.offsetY;
          }
          if (this.cylDrag.reportsMove(this.isDragEnabled, event.offsetX, event.offsetY) && this.onItemDragMove) {
            this.onItemDragMove(event.offsetX, event.offsetY);
          }
        })
        .onActionEnd((event: GestureEvent) => {
          const end = this.cylDrag.end(false, event.offsetX, event.offsetY);
          // [EN] Only a drag that was active springs back: another pan over a displaced item leaves it where it is. [CN] 只有进行中的拖动才回弹：在停于偏移处的条目上的其他平移不移动它。
          if (end !== undefined) {
            this.cylSpringBack();
            this.onItemDragEnd?.(end.dx, end.dy);
            this.onItemDragEndWithCancel?.(end.dx, end.dy, end.cancelled);
          }
        })
        .onActionCancel(() => {
          // [EN] A cancelled drag springs back too (iOS `.cancelled`) and reports the last translation with `cancelled` true. [CN] 被取消的拖动同样回弹（iOS 的 `.cancelled`），并以 `cancelled` 为 true 上报最后位移。
          const end = this.cylDrag.end(true, 0, 0);
          if (end !== undefined) {
            this.cylSpringBack();
            this.onItemDragEndWithCancel?.(end.dx, end.dy, end.cancelled);
          }
        })
    )
  }
}
