import { CYLTabBarStyleType, cyl_tabBarStyleModifier, CYLFlatDesignDarkBackgroundColor, CYLTransparentBarModifier } from './CYLFlatDesignTabBar';
import { CYLTabBarDefaultHeight } from './CYLConstants';
import { cylDefaultTintColors } from './CYLDefaultTintColors';
import { cylPickTabImage } from './CYLTabImagePick';
import { CYLLiquidGlassTokens, CYLLiquidGlassCapsuleModifier, CYLLiquidGlassContainerModifier, CYLLiquidGlassCapsuleEdge } from './CYLLiquidGlass';
import { curves, window } from '@kit.ArkUI';
import { CYLTabBarItemAttributes, CYLTitleOffset } from './CYLTabBarItem';
import { CYLPlusButton, cyl_liquidGlassContentDy } from './CYLPlusButton';
import { cylPagesBottomInset, cylCoveredBottomInset, cylBottomInsetPlan, cylInsetOwnersNote, cylInsetOwnersRelease, cylInsetKeyValue, cylBarShown, cylKeyboardCoversTabBar, cylKeyboardMovesPage, CYLInsetOwner, CYLInsetRelease } from './CYLPagesBottomInset';
import { cylGlassCapsuleTint } from './CYLLiquidGlassTint';
import { cylRaisedHeight } from './CYLLiquidGlassHit';
import { CYLScrollFinger, cylDragShowsBar, cylScrollLowerBound, cylScrollMayHide } from './CYLScrollHide';
import { CYLBadge, CYLBadgeView, CYLBadgeAccessibility, cylBadgeAccessibilityText } from 'cyl-badge';
import { CYLLottieIcon } from './CYLLottieIcon';
import { CYLSVGAView } from './svga/CYLSVGAView';
import { CYLRiveIcon, cylRiveIsSupported, cylRiveFileAndOptions, CYLTabBarAnimationOptionTint, CYLTabBarAnimationOptionDarkTint } from './CYLRiveTabBarItemAnimator';
import { CYLAnimatedItemView, CYLAnimatedItemAnimationContext, CYLAnimatedItemEngines, CYLAnimatedItemSVGA, cylSetPausesWhileUserScrolls,
  CYLAnimatedItemTintInput, CYLAnimatedItemTintResult, cylAnimatedItemResolveTint, cylAnimatedItemEffectiveRenderingMode,
  CYL_RENDERING_MODE_AUTOMATIC, CYLLiquidGlass, cylAnimatedItemDetectColorKind, CYLAnimatedItemSource, CYL_COLOR_COUNT_UNKNOWN } from 'cyl-animated-item';
import { CYLAnimatedItemLottie } from 'cyl-animated-item-lottie';
// TODO: replace the file: dependency (cyltabbar/oh-package.json5, a vendored copy) with the ohpm package after the library is published (owner's OK).
import { LifecycleController } from 'cyl-utils';
import { CYLLocalizedString, cyl_textOf } from './CYLLocalization';
import { cylTabSlotWidths } from './CYLTabSlotWidths';
import { cylGlassBallContent, cylGlassBallShift, cylGlassFingerSlot, cylGlassReleaseSlot, cylGlassSlotBox, cylIsRtlRow, cylSlotWidthAt } from './CYLGlassLensGeometry';
import { cylGlassReleaseTab } from './CYLGlassRelease';
import { cylKeyboardRestores } from './CYLKeyboardRestore';
import { cylSwipeFrom } from './CYLSwipeNeighbor';
import { CYLTouchOnce } from './CYLTouchOnce';
import { i18n } from '@kit.LocalizationKit';
import { CYLTabButtonAnimation, CYLTabButtonProperty, CYLTabButtonView, CYLTabButtonViewImpl } from './CYLTabButtonAnimation';

import { vibrator } from '@kit.SensorServiceKit';
import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { router, AnimatedDrawableDescriptor } from '@kit.ArkUI';
import { image } from '@kit.ImageKit';
import { http } from '@kit.NetworkKit';
import { CYLGIFImagePlayback, CYLGIFImageState, cylIsGIFImagePath, cylGIFDuration } from './CYLGIFImagePlayback';

/**
 * [EN] What a screen reader says for a badge (read as part of its host, e.g. "Messages, 99+ new messages"); '' none.
 * [CN] 屏幕阅读器读出的角标内容（作为宿主的一部分读出）；无角标时为 ''。
 */
export function badgeAccessibilityText(badge: CYLBadge | undefined): string {
  return cylBadgeAccessibilityText(badge);
}

// [EN] The localized description of a badge, installed once for every `cylbadge` user in this app (the animated item reads it too). [CN] 角标的本地化描述，为本应用中所有 `cylbadge` 的使用者安装一次（动效 item 也读取它）。
CYLBadgeAccessibility.textProvider = (text: string | null): string => {
  if (text === null) {
    return CYLLocalizedString('有新内容');
  }
  if (/^\d+\+?$/.test(text)) {
    return CYLLocalizedString('%@ 条新消息', text);
  }
  return CYLLocalizedString('Badge: %@', text);
};

/**
 * [EN] CYLTabBarMinimizeBehavior (issue #13): how the tab bar reacts when the current page scrolls.
 * [CN] 页面滚动时 TabBar 的反应（issue #13）。
 */
export enum CYLTabBarMinimizeBehavior {
  Automatic = 0,
  Never,
  OnScrollDown,
  OnScrollUp,
}

/** [EN] AppStorage key of the latest scroll delta (cyl_reportScroll). [CN] 最近一次滚动距离的 AppStorage 键。 */
export const CYLScrollStorageKey: string = 'cyl_scrollDelta';

/**
 * [EN] Reports a scroll of the current page (List / Scroll onDidScroll offset, vp; > 0 down) to the tab bar
 *      controller, which hides or shows the bar by tabBarMinimizeBehavior (cyl_hidesTabBarOnScroll). The bar hides only after the page has scrolled further than it gains by that
 *      (the bar's height; on Liquid Glass the capsule's height less the ball's) plus 16 vp, so a page that is only a little longer than its visible area keeps the bar. Report every
 *      scroll of the page: the distance is added up from them, the way that hides the bar, from 0 at each tab change and at each restore (`cyl_restoreTabBar`, a tap on the ball). While a finger scrolls the page, and while the page glides on after it, a scroll the other way (a
 *      rubber band that springs back) neither hides nor shows the bar.
 *      `isPastEdge` true: the movement lies beyond the start or the end of the page, as the bounce at the end of a List and its way back do. It never hides the bar, never brings it back, and is not part of the
 *      distance. A page that moves without a finger, as after a fling by code, needs it: there nothing else tells a bounce from a scroll. A movement lies beyond an edge when the page is at that edge
 *      before and after it; one that goes away from an edge and still ends at it came from beyond it too, such as the page's own correction after the bar is hidden and its visible part is higher:
 *
 *          private edge: number = -1; // -1 the start, 1 the end, 0 between them
 *          List({ scroller: this.scroller }) { ... }
 *            .onDidScroll((offset: number) => {
 *              const edge: number = this.scroller.currentOffset().yOffset <= 0 ? -1 : (this.scroller.isAtEnd() ? 1 : 0);
 *              cyl_reportScroll(offset, edge !== 0 && (edge === this.edge || offset * edge < 0));
 *              this.edge = edge;
 *            })
 *
 * [CN] 向 TabBarController 报告当前页面的滚动（List / Scroll 的 onDidScroll 偏移，vp；> 0 向下），控制器按 tabBarMinimizeBehavior 隐藏或显示 TabBar。只有页面滚动的距离超过隐藏后多出的高度
 *      （TabBar 的高度；液态玻璃为胶囊高度减去球的高度）再加 16 vp 时才隐藏，因此只比可见区域稍长的页面会保留 TabBar。请报告页面的每次滚动：距离按隐藏 TabBar 的方向由它们累加得出，每次切换 Tab 以及每次恢复 TabBar（`cyl_restoreTabBar`、点击球）时从 0 开始。
 *      手指滚动页面时，以及抬起后页面惯性滑行时，方向相反的滚动（回弹）既不隐藏也不显示 TabBar。
 *      `isPastEdge` 为 true：该移动位于页面起始或末尾之外，例如 List 在末尾的越界与回弹。它不会隐藏 TabBar，不会使其恢复，也不计入距离。没有手指而移动的页面（例如代码触发的惯性滚动）需要它：
 *      此时没有别的依据区分回弹与滚动。移动前后页面都位于同一边缘，即为越过边缘的移动；远离某一边缘而结束时仍位于该边缘的移动同样来自边缘之外，例如 TabBar 隐藏、可见部分变高之后页面自身的修正。写法见上面的示例。
 */
export function cyl_reportScroll(deltaY: number, isPastEdge?: boolean): void {
  if (isPastEdge === true) {
    return;
  }
  // [EN] A counter in the fraction keeps equal deltas distinct. [CN] 用小数部分的计数区分相同的偏移。
  cylScrollCounter = (cylScrollCounter + 1) % 1000;
  AppStorage.setOrCreate<number>(CYLScrollStorageKey, Math.round(deltaY) + (deltaY >= 0 ? 1 : -1) * cylScrollCounter / 10000);
}

let cylScrollCounter: number = 0;

/** [EN] The owner the scroll moments are reported on. [CN] 滚动时机所属的对象。 */
class CYLScrollSource {
}

let cylScrollLifecycle: LifecycleController<CYLScrollSource> | undefined = undefined;

function cylScrollController(): LifecycleController<CYLScrollSource> {
  if (cylScrollLifecycle === undefined) {
    cylScrollLifecycle = new LifecycleController<CYLScrollSource>(new CYLScrollSource());
  }
  return cylScrollLifecycle;
}

/**
 * [EN] The user starts to scroll a List / Scroll (call it from `onScrollStart`): the global observers hear
 *      `scrollWillBeginDragging`, and with `cyl_pausesAnimationsWhileUserScrolls(true)` every animated tab icon pauses.
 * [CN] 用户开始滚动 List / Scroll（在 `onScrollStart` 中调用）：全局观察者收到 `scrollWillBeginDragging`，
 *      设置 `cyl_pausesAnimationsWhileUserScrolls(true)` 后所有动画 Tab 图标暂停。
 */
export function cyl_reportScrollStarted(): void {
  cylScrollController().scrollStarted();
}

/**
 * [EN] true: every animated tab icon pauses while the user scrolls (between `cyl_reportScrollStarted()` and `cyl_reportScrollStopped()`)
 *      and resumes afterwards. Set it before the tab bar appears. [CN] 为 true 时，用户滚动期间（`cyl_reportScrollStarted()` 与
 *      `cyl_reportScrollStopped()` 之间）所有动画 Tab 图标暂停，之后恢复。请在 TabBar 出现之前设置。
 */
export function cyl_pausesAnimationsWhileUserScrolls(enabled: boolean): void {
  cylSetPausesWhileUserScrolls(enabled);
}

/** [EN] The scroll stopped (call it from `onScrollStop`): `scrollDidEndScrolling`, the icons resume. [CN] 滚动停止（在 `onScrollStop` 中调用）：恢复图标动画。 */
export function cyl_reportScrollStopped(): void {
  cylScrollController().scrollStopped();
}

/**
 * [EN] The lifecycle of the tab bar controller that is on screen (the newest one that appeared and has not disappeared), so an app
 *      can register a dealloc callback on it without a reference to the component (iOS `cylWillDealloc`; the example's
 *      "Release the tab bar controller" row counts the callbacks that ran).
 * [CN] 当前显示的 TabBarController 的生命周期（最新出现且尚未消失的那个），使 App 无需持有组件引用即可在其上登记 dealloc 回调
 *      （对应 iOS 的 `cylWillDealloc`；示例的「Release the tab bar controller」行统计已执行的回调数）。
 */
let cylActiveLifecycle: LifecycleController<CYLTabBarController> | undefined = undefined;
/**
 * [EN] The live controllers with `drawsPagesUnderTabBar` true and the value each last reported for `CYLBottomOverlayInsetStorageKey`, 0 included (see
 *      `cylInsetOwnersNote` / `cylInsetOwnersRelease`), so the key goes to the value of the newest surviving owner, or to 0, when the owner of its value goes
 *      away or switches to the default mode. Module level, like `cylActiveLifecycle`.
 * [CN] 开启 `drawsPagesUnderTabBar` 的存活控制器及各自最后一次为 `CYLBottomOverlayInsetStorageKey` 报告的值（含 0，见 `cylInsetOwnersNote` / `cylInsetOwnersRelease`），
 *      使键中值的拥有者消失或切换到默认模式时，键取仍存活的最新拥有者的值，或为 0。模块级，与 `cylActiveLifecycle` 相同。
 */
let cylInsetOwners: CYLInsetOwner[] = [];
/** [EN] The counters of the owner ids and of the report sequence numbers. [CN] 拥有者 id 与报告序号的计数器。 */
let cylInsetOwnerCounter: number = 0;
let cylInsetWriteCounter: number = 0;

/**
 * [EN] Registers a keyed dealloc callback on the tab bar controller on screen: it runs once, when the controller's page disappears
 *      (`aboutToDisappear`), through CYLDeallocBlockExecutor. Returns false when no controller is on screen. A callback with the
 *      same key replaces the earlier one.
 * [CN] 在当前显示的 TabBarController 上登记带 key 的 dealloc 回调：控制器所在页面消失（`aboutToDisappear`）时通过
 *      CYLDeallocBlockExecutor 只运行一次。没有显示中的控制器时返回 false。同 key 的回调会替换之前的回调。
 */
export function cyl_addTabBarControllerDeallocCallback(key: string, callback: () => void): boolean {
  const lifecycle = cylActiveLifecycle;
  if (lifecycle === undefined || lifecycle.isDetached) {
    return false;
  }
  lifecycle.registry.addDeallocCallback<CYLTabBarController>((owner: CYLTabBarController) => callback(), { key: key });
  return true;
}

/** [EN] AppStorage key bumped by cyl_restoreTabBar. [CN] cyl_restoreTabBar 递增的 AppStorage 键。 */
export const CYLRestoreTabBarStorageKey: string = 'cyl_restoreTabBar';
/**
 * [EN] The AppStorage key (the constant `CYLBottomOverlayInsetStorageKey`, the stored string `cyl_bottomOverlayInset`; vp): how much of a page the bar COVERS.
 *      A controller creates it with 0 when it starts and the key is absent, then updates it on every change. With `drawsPagesUnderTabBar` true and the bar shown
 *      in FlatDesign or Liquid Glass the value is the distance from the bottom of the page to the top edge of the bar: the measured height of the bar's
 *      container, the bottom safe area it expands into included (never the raised plus button's overhang; the ball's while the Liquid Glass bar is a ball). For
 *      FlatDesign that is the number the default mode keeps free at the bottom of its pages; for Liquid Glass it is larger by the bottom safe area, because only
 *      the pages under the bar reach the bottom of the screen. It is 0 when the page ends above the bar (the default mode, the Default and System styles, a
 *      hidden bar, a bar hidden by scrolling, a keyboard up in any avoid mode other than OFFSET and OFFSET_WITH_CARET).
 *      The key is one per app and holds ONE value; the last writer wins while it is alive. A controller with `drawsPagesUnderTabBar` true writes whenever the key
 *      differs from its value each time it reports, and that can be a hidden page's controller (a router stack): scrolling, restoring the bar, the keyboard and
 *      property changes make it report. When the controller whose value the key holds goes away, or switches to the default mode, the key takes the value of the
 *      surviving controller with `drawsPagesUnderTabBar` true that reported most recently (its latest report, even one that wrote nothing), or 0 when none is left; a value another controller has put there since is left alone. A
 *      controller reports 0 before its bar has been laid out; with `drawsPagesUnderTabBar` true such a report, like a hidden bar, registers an owner with the value 0. A default-mode controller
 *      creates the key with 0 when it is absent and never overwrites a value another controller put there.
 *      Padding: with `drawsPagesUnderTabBar` true the host has to pad the end of its content; without that padding the last row stays under the bar. With one tab
 *      bar controller it can take the number from this key (@StorageProp). With several controllers, pad from the
 *      `onBottomOverlayInsetChange` of your own controller, which carries only that controller's value, not from the shared key.
 *      A controller that has gone away reports nothing, writes nothing and does not register again (a flag read in the report, pinned by a source guard and a
 *      node model, without a device case). Without a device case too: rotation (the landscape case only logs without display rotation), a start with a hidden bar, and the
 *      keyboard factor of the page padding and of the reported inset (Node only).
 * [CN] AppStorage 键（常量 `CYLBottomOverlayInsetStorageKey`，存储的字符串为 `cyl_bottomOverlayInset`；单位 vp）：TabBar 覆盖页面的高度。
 *      控制器启动时若键不存在则以 0 创建它，之后每次变化都更新。`drawsPagesUnderTabBar` 为 true 且 FlatDesign 或液态玻璃的 TabBar 显示时，该值是页面底部到
 *      TabBar 上边缘的距离：TabBar 容器的实测高度，含它扩展进去的底部安全区（不含凸起加号按钮的凸出部分；液态玻璃缩小成球时为球的高度）。FlatDesign 下它就是默认
 *      模式在页面底部保留的数值；液态玻璃下它比该数值多出底部安全区，因为只有延伸到 TabBar 下方的页面才到达屏幕底部。页面止于 TabBar 之上时为 0（默认模式、默认与
 *      系统样式、TabBar 隐藏、因滚动隐藏、避让模式不是 OFFSET 与 OFFSET_WITH_CARET 时键盘弹出）。
 *      此键每个 App 只有一个，只存一个值；存活期间以最后写入者为准。开启 `drawsPagesUnderTabBar` 的控制器每次报告时，只要键与其值不同就写入，这可能是隐藏页面的控制器
 *      （路由栈）：滚动、恢复 TabBar、键盘与属性变化都会使它报告。键中值所属的控制器消失或切换到默认模式时，键取仍存活的、开启 `drawsPagesUnderTabBar` 的控制器中最近一次报告者（按其最后一次报告，即使那次没有写入任何内容）
 *      的值，没有则为 0；此后被其他控制器写入的值保持不变。控制器在 TabBar 布局之前报告 0；`drawsPagesUnderTabBar` 为 true 时，这样的报告与 TabBar 隐藏一样，以值 0 登记拥有者。默认模式的控制器在键不存在时
 *      以 0 创建它，从不覆盖其他控制器写入的值。
 *      设置内边距：`drawsPagesUnderTabBar` 为 true 时，宿主必须设置内容末尾的内边距；不设置时最后一行会留在 TabBar 下面。只有一个 TabBar 控制器时，可以用此键（@StorageProp）的数值。有多个控制器时，请用自己控制器的 `onBottomOverlayInsetChange`
 *      （它只携带该控制器自己的值），而不是共享的键。
 *      已消失的控制器不再报告、不再写入、不再登记（在报告中读取的一个标志，由源码守卫与 node 模型钉住，没有设备用例）。同样没有设备用例的情形：旋转（没有显示旋转时横屏用例只记录
 *      日志）、TabBar 隐藏时启动，以及页面内边距与报告内边距的键盘因子（只有 Node 测试）。
 */
export const CYLBottomOverlayInsetStorageKey: string = 'cyl_bottomOverlayInset';

/**
 * [EN] Shows a tab bar that scrolling hid, after an interruption (a dialog, a push and pop, the page shown again, the app
 *      back in the foreground; iOS -cyl_restoreTabBarAfterInterruption, issue #13). Scrolling right after it (a fling's
 *      inertia) does not hide the bar again, however long it lasts; only a new scroll after 600 ms does.
 * [CN] 意外情况（弹窗、push 后 pop、页面重新显示、App 回到前台）后恢复被滚动隐藏的 TabBar（issue #13）。紧随其后的滚动（惯性）
 *      无论持续多久都不会再次隐藏，600 毫秒后的新滚动才会。
 */
export function cyl_restoreTabBar(): void {
  AppStorage.setOrCreate<number>(CYLRestoreTabBarStorageKey, (AppStorage.get<number>(CYLRestoreTabBarStorageKey) ?? 0) + 1);
}

/** [EN] AppStorage key of the tab a pushed page asks to select (cyl_popSelectTabBarChildViewController...). [CN] 被 push 的页面请求选中的 Tab。 */
export const CYLSelectRequestStorageKey: string = 'cyl_selectRequest';

/**
 * [EN] -cyl_popSelectTabBarChildViewControllerAtIndex:completion:: pops the pushed pages (router.clear + back to the
 *      page of the tab bar controller) and selects the tab at `index`.
 * [CN] 退出被 push 的页面（返回 TabBarController 所在页面）并选中第 index 个 Tab。
 */
export function cyl_popSelectTabBarChildViewControllerAtIndex(index: number, completion?: () => void): void {
  AppStorage.setOrCreate<string>(CYLSelectRequestStorageKey, `${index}#${Date.now()}`);
  router.back({ url: AppStorage.get<string>('cyl_tabBarPageUrl') ?? 'pages/Index' });
  if (completion !== undefined) {
    setTimeout(completion, 0);
  }
}

/**
 * [EN] -cyl_popSelectTabBarChildViewControllerForTabBarItemIdentifier:: the same, by tab identifier.
 * [CN] 同上，按 Tab identifier。
 */
export function cyl_popSelectTabBarChildViewControllerForTabBarItemIdentifier(identifier: string, completion?: () => void): void {
  AppStorage.setOrCreate<string>(CYLSelectRequestStorageKey, `id:${identifier}#${Date.now()}`);
  router.back({ url: AppStorage.get<string>('cyl_tabBarPageUrl') ?? 'pages/Index' });
  if (completion !== undefined) {
    setTimeout(completion, 0);
  }
}

/**
 * [EN] -cyl_selectTabBarItemWithIdentifier:: selects the tab with this identifier in the tab bar controller on screen.
 * [CN] 在当前 TabBarController 中选中该 identifier 的 Tab。
 */
export function cyl_selectTabBarItemWithIdentifier(identifier: string): void {
  AppStorage.setOrCreate<string>(CYLSelectRequestStorageKey, `id:${identifier}#${Date.now()}`);
}

/**
 * [EN] -cyl_tabBarItemIdentifiers: the identifiers of the tabs, in order (the index when a tab has none).
 * [CN] 各 Tab 的 identifier，按顺序（没有时为索引）。
 */
export function cyl_tabBarItemIdentifiers(items: CYLTabBarItemAttributes[]): string[] {
  return items.map((item: CYLTabBarItemAttributes, index: number) => item.identifier ?? `${index}`);
}

/**
 * [EN] -cyl_indexOfTabBarItemWithIdentifier: (cyl_controlWithTabBarItemIdentifier, cyl_viewControllerWithTabBarItemIdentifier
 *      find the button and page at this index); -1 when none.
 * [CN] 该 identifier 的 Tab 索引（按钮与页面都在此索引）；没有时为 -1。
 */
export function cyl_indexOfTabBarItemWithIdentifier(items: CYLTabBarItemAttributes[], identifier: string): number {
  return cyl_tabBarItemIdentifiers(items).indexOf(identifier);
}

/**
 * [EN] -cyl_pushViewController:animated:: pushes a page (router url) above the tab bar, which it covers (the tab bar
 *      stays with its page, as hidesBottomBarWhenPushed).
 * [CN] 在 TabBar 之上 push 页面（router url），页面覆盖 TabBar（相当于 hidesBottomBarWhenPushed）。
 */
export function cyl_pushViewController(url: string, params?: Object): void {
  router.pushUrl({ url: url, params: params });
}

/**
 * [EN] -cyl_pushOrPopToViewController:animated:callback:: goes back to `url` when it is already in the stack, otherwise
 *      pushes it; callback(true) when it popped.
 * [CN] 若 url 已在栈中则返回到它，否则 push；返回时 callback(true)。
 */
export function cyl_pushOrPopToViewController(url: string, params?: Object, callback?: (popped: boolean) => void): void {
  const index = router.getStateByUrl(url);
  if (index.length > 0) {
    router.back({ url: url, params: params });
    callback?.(true);
  } else {
    router.pushUrl({ url: url, params: params });
    callback?.(false);
  }
}

let cylTapPlayer: media.SoundPool | undefined = undefined;
let cylTapSound: number = -1;

/**
 * [EN] Plays the tap sound (cyl_tabButtonTapSoundEnabled; cyl_tabButtonTapSoundURL: a rawfile path, the library's
 *      click by default). The file must be in the app's rawfile.
 * [CN] 播放点击音效（rawfile 路径，默认使用库的点击音）。文件需在应用的 rawfile 中。
 */
async function cylPlayTapSound(context: Context, path: string): Promise<void> {
  if (cylTapPlayer === undefined) {
    cylTapPlayer = await media.createSoundPool(2, { usage: audio.StreamUsage.STREAM_USAGE_GAME, rendererFlags: 1 });
    const fd = context.resourceManager.getRawFdSync(path);
    cylTapSound = await cylTapPlayer.load(fd.fd, fd.offset, fd.length);
    await new Promise<void>((resolve: () => void) => setTimeout(resolve, 150));
  }
  await cylTapPlayer.play(cylTapSound, { loop: 0, rate: audio.AudioRendererRate.RENDER_RATE_NORMAL, leftVolume: 0.6, rightVolume: 0.6, priority: 0 });
}

/**
 * [EN] CYLTabButtonTapAnimationType: the built-in tap animations of a tab button (cyl_tabButtonTapAnimationType).
 * [CN] Tab 按钮的内置点击动画。
 */
export enum CYLTabButtonTapAnimationType {
  None = 0,
  Scale,
  ZoomIn,
  Bounce,
  Rotation,
  Flip,
}

/**
 * [EN] The AppStorage key of the color mode the host sets ('dark' / 'light'; empty while unset, then the system dark / light mode decides); set it from
 *      UIAbility.onCreate and onConfigurationUpdate with cyl_updateColorMode (Dark Mode images, CYLTabBarItemDarkImage). A value set here always wins over the system mode.
 * [CN] 宿主设置的颜色模式的 AppStorage 键（'dark' / 'light'；未设置时为空，此时由系统深浅色决定）；在 UIAbility.onCreate 与 onConfigurationUpdate 中用
 *      cyl_updateColorMode 设置。在此设置的值始终优先于系统模式。
 */
export const CYLColorModeStorageKey: string = 'cyl_colorMode';

/**
 * [EN] Records the host color mode (ConfigurationConstant.ColorMode): 0 dark, 1 light; any other value (undefined, COLOR_MODE_NOT_SET = -1) leaves it unset, so the system mode decides.
 * [CN] 记录宿主颜色模式（ConfigurationConstant.ColorMode）：0 深色，1 浅色；其他值（undefined、COLOR_MODE_NOT_SET = -1）视为未设置，由系统模式决定。
 */
export function cyl_updateColorMode(colorMode: number | undefined): void {
  AppStorage.setOrCreate<string>(CYLColorModeStorageKey, colorMode === 0 ? 'dark' : (colorMode === 1 ? 'light' : ''));
}

/** [EN] CYLImpactFeedbackStyle (cyl_tabButtonHapticFeedbackStyle). [CN] 触感强度。 */
export enum CYLImpactFeedbackStyle {
  Light = 0,
  Medium,
  Heavy,
}

/**
 * [EN] UIEdgeInsets (vp). [CN] 边距（vp）。
 */
export interface CYLEdgeInsets {
  top: number;
  left: number;
  bottom: number;
  right: number;
}

/** [EN] The AppStorage key bumped by cyl_simulateMemoryWarning. [CN] cyl_simulateMemoryWarning 递增的 AppStorage 键。 */
export const CYLMemoryWarningStorageKey: string = 'cyl_memoryWarning';

/**
 * [EN] +[CYLTabBarController cyl_simulateMemoryWarning]: sends a memory warning to every CYLTabBarController (also for
 *      real warnings: call it from UIAbility.onMemoryLevel). Each controller with unloadsUnselectedViewsOnMemoryWarning
 *      unloads the pages of its unselected tabs (#426) and reports them to onMemoryWarning.
 * [CN] 向所有 CYLTabBarController 发送内存警告（系统内存警告时可在 UIAbility.onMemoryLevel 中调用）。开启 unloadsUnselectedViewsOnMemoryWarning
 *      的控制器卸载未选中 Tab 的页面（#426），并通过 onMemoryWarning 报告。
 */
export function cyl_simulateMemoryWarning(): void {
  AppStorage.setOrCreate<number>(CYLMemoryWarningStorageKey, (AppStorage.get<number>(CYLMemoryWarningStorageKey) ?? 0) + 1);
}

/**
 * [EN] One place of the bar: a tab (tabIndex >= 0) or the plus button (tabIndex -1).
 * [CN] TabBar 中的一个位置：Tab（tabIndex >= 0）或加号按钮（tabIndex 为 -1）。
 */
class CYLSlot {
  tabIndex: number = -1;
  key: string = '';

  constructor(tabIndex: number, key: string) {
    this.tabIndex = tabIndex;
    this.key = key;
  }
}

/** [EN] What `cylAllows` answers for a tab. [CN] `cylAllows` 对一个 Tab 的回答。 */
type CYLSelectAnswer = 'allowed' | 'refused' | 'login';

/**
 * [EN] The plus button's place among the selectable pages (its page comes after the tabs). [CN] 加号页面的索引（排在所有 Tab 之后）。
 */
export const CYLPlusButtonPageIndex: number = -1;

/** [EN] In ms: by then the keyboard has come up or gone, and the page has moved with it, but for the last vp. [CN] 毫秒：此时键盘已弹出或收起完毕，页面也已随之移动，只差最后约 1 vp。 */
const CYLKeyboardAnimationDuration: number = 400;

/**
 * [EN] CYLTabBarController for HarmonyOS: the tab bar and the pages of the tabs. Pages are built by `pageBuilder`
 *      (index, identifier) the first time their tab is selected, then kept (as iOS keeps its view controllers).
 *      Properties map the iOS library: tabBarItemsAttributes (CYLTabBarControllerTabBarItemsAttributes), plusButton
 *      (CYLTabBarControllerPlusButton), selectedIndex, badgeValues (-cyl_setBadgeValue: of each tab), tintColor
 *      (CYLTabBarItemSelectedTitleColor), unselectedColor, tabBarHeight, tabBarHidden (-setTabBarHidden:animated:),
 *      shouldSelect (-tabBarController:shouldSelectViewController:), didSelect (-tabBarController:didSelectViewController:),
 *      plusButtonAction (CYLTabBarControllerPlusButtonAction).
 * [CN] 鸿蒙版 CYLTabBarController：TabBar 与各 Tab 的页面。页面在其 Tab 第一次被选中时由 `pageBuilder`（index, identifier）
 *      创建，之后保留（与 iOS 保留视图控制器相同）。属性与 iOS 库对应，见上。
 */
@Component
export struct CYLTabBarController {
  /** [EN] CYLTabBarControllerTabBarItemsAttributes; a new array updates the tabs (-updateTabBarItemAtIndex:attributes:). [CN] 新数组即更新 Tab。 */
  @Prop @Watch('cylGlassMoveLens') tabBarItemsAttributes: CYLTabBarItemAttributes[] = [];
  /** [EN] CYLTabBarControllerPlusButton; a new object updates the plus button in place (issue list #7). [CN] 新对象即原地更新加号按钮。 */
  @Prop @Watch('cylGlassMoveLens') plusButton: CYLPlusButton | undefined = undefined;
  @Link @Watch('cylOnSelectedIndexChange') selectedIndex: number;
  /** [EN] The badge of each tab (-[UIView showBadgeValue:] on its tab button); created when unset. [CN] 每个 Tab 的角标；未设置时自动创建。 */
  @State @Watch('cylOnBadgesChange') badges: CYLBadge[] = [];
  /** [EN] The plus button's badge. [CN] 加号按钮的角标。 */
  @State plusButtonBadge: CYLBadge = new CYLBadge();
  @Prop @Watch('cylOnTabBarHiddenChange') tabBarHidden: boolean = false;
  /** [EN] -setTabBarHidden:animated:: whether hiding and showing slide (true) or jump. [CN] 隐藏与显示是否带滑动动画。 */
  @Prop tabBarHiddenAnimated: boolean = true;
  /**
   * [EN] cyl_tabBarItemSelectedTitleColor / CYLTabBarItemSelectedTitleColor: the selected tint. Empty (default): the library chooses per bar style and color mode
   *      (Classic / FlatDesign #007AFF; Liquid Glass #0091FF dark, #0088FF light); an explicit value always wins.
   * [CN] 选中标题颜色（选中着色）。为空（默认）时由库按 TabBar 样式与颜色模式选择（经典 / 扁平 #007AFF；液态玻璃深色 #0091FF、浅色 #0088FF）；明确设置的值始终优先。
   */
  @Prop tintColor: ResourceColor = '';
  /**
   * [EN] cyl_tabBarItemTitleColor / CYLTabBarItemTitleColor: the unselected tint. Empty (default): the library chooses per bar style and color mode (Classic / FlatDesign
   *      #8E8E93; Liquid Glass #EBEBF5 dark, #1C1C1E light); an explicit value always wins.
   * [CN] 未选中标题颜色（未选中着色）。为空（默认）时由库按 TabBar 样式与颜色模式选择（经典 / 扁平 #8E8E93；液态玻璃深色 #EBEBF5、浅色 #1C1C1E）；明确设置的值始终优先。
   */
  @Prop unselectedColor: ResourceColor = '';
  /**
   * [EN] CYLTabBarControllerIconColor: the unselected icon color of every tab without its own `iconColor`; undefined
   *      (default): a template static icon takes `unselectedColor`, an animated icon with `tint=title` the title color of its tab.
   *      Animated icons with `tint=title` are drawn in it when it is set.
   * [CN] 未单独设置 `iconColor` 的 Tab 的未选中图标颜色；未设置（默认）时：模板静态图标取 `unselectedColor`，`tint=title` 的动效图标取其 Tab 的标题颜色。
   *      设置后，`tint=title` 的动效图标以此颜色绘制。
   */
  @Prop iconColor: ResourceColor | undefined = undefined;
  /**
   * [EN] CYLTabBarControllerSelectedIconColor: the same for the selected icon. [CN] 选中图标的颜色。
   */
  @Prop selectedIconColor: ResourceColor | undefined = undefined;
  /**
   * [EN] CYLTabBarControllerIconRenderingMode: the static icon rendering mode ('template' / 'original' / 'automatic') of every tab without its
   *      own `iconRenderingMode`; undefined = 'automatic'. [CN] 未单独设置 `iconRenderingMode` 的 Tab 的静态图标渲染方式；未设置时为 'automatic'。
   */
  @Prop iconRenderingMode: string | undefined = undefined;
  plusButtonTitleSelectedColor?: ResourceColor;
  /**
   * [EN] cyl_tabBarBackgroundColor / CYLTabBarBackgroundColor of the classic bar. '' (default) = unset: '#F8F8F8' light, '#1C1C1E' dark, following the color
   *      mode (owner decision D3, 2026-11-27; `cylTabBarBackgroundColor`); any other value is used as it is.
   * [CN] 经典 TabBar 的背景色。''（默认）表示未设置：浅色 '#F8F8F8'、深色 '#1C1C1E'，跟随颜色模式（负责人决定 D3，2026-11-27；`cylTabBarBackgroundColor`）；其他值按原样使用。
   */
  @Prop tabBarBackgroundColor: ResourceColor = '';
  /** [EN] cyl_tabBarShadowColor / CYLTabBarShadowColor: the line on top of the bar; transparent hides it. [CN] TabBar 顶部分割线颜色；透明即隐藏。 */
  @Prop tabBarShadowColor: ResourceColor = '#1F000000';
  /**
   * [EN] tabBarHeight / CYLTabBarHeight (vp). Without it, CYLTabBarDefaultHeight (56 vp): the system tab bar's height.
   * [CN] TabBar 高度（vp）。未设置时为 CYLTabBarDefaultHeight（56 vp）：系统 TabBar 的高度。
   */
  @Prop tabBarHeight: number = CYLTabBarDefaultHeight;
  /**
   * [EN] `tabBarStyleType` (iOS CYLConstants.h): Default, System, FlatDesign or LiquidGlass (demo 7: FlatDesign).
   * [CN] TabBar 样式（iOS CYLConstants.h）：默认、系统、扁平或液态玻璃（第 7 项：扁平样式）。
   */
  @Prop @Watch('cylOnStyleChange') tabBarStyleType: CYLTabBarStyleType = CYLTabBarStyleType.Default;
  /**
   * [EN] `drawsPagesUnderTabBar`: whether the pages of the FlatDesign and Liquid Glass styles are full height under the bar,
   *      so the content scrolls behind the glass. false (default): every page ends at the bar's top edge (its bottom keeps the bar's height free; for the
   *      minimized Liquid Glass ball, the ball's height), so the bar never covers the last row of a long page (a raised plus button rises over the content) and the host needs no code. true: the pages reach under
   *      the bar, to the bottom of the screen (the Liquid Glass bar's container then expands into the bottom safe area; its capsule stays where it is; with the bar hidden the page ends at the bottom safe area again, as in FlatDesign), and the host has to pad the end of its scrollable content itself with the number reported through `CYLBottomOverlayInsetStorageKey` /
   *      `onBottomOverlayInsetChange` (for example `contentEndOffset(16 + inset)` of a List); without that padding the last row stays under the bar. The Default and System pages end above the bar in both
   *      modes. Changing it at run time lays the pages out again and reports the inset again. Neither platform library has a switch that makes these pages end above the bar.
   *      On Android the pages run behind the bar and the page pads its
   *      scroll content by the bar height; on iOS FlatDesign the scroll content is padded by the bar height (additionalSafeAreaInsets). true lets the pages run behind the bar here
   *      too and the host pads with the reported inset.
   *      With true, a Liquid Glass capsule without barTintColor is clearer in light mode (#C7FAFAFC instead of #DBFAFAFC; dark mode is unchanged). With either value the Liquid Glass bar takes the touches that start on it (the capsule with the raised part of the plus button, or the minimized ball): a click on it does not reach the page row under it and a swipe that starts on it does not scroll the page. Everything beside and below it reaches the pages.
   * [CN] `drawsPagesUnderTabBar`：FlatDesign 与液态玻璃样式的页面是否在 TabBar 下方占满全高，使内容在玻璃后面滚动。
   *      false（默认）：每个页面止于 TabBar 的上边缘（页面底部保留 TabBar 的高度；液态玻璃缩小成球时为球的高度），TabBar 不会遮住长页面的最后一行（凸起的加号按钮盖在内容之上），宿主无需任何代码。
   *      true：页面延伸到 TabBar 下方直到屏幕底部（此时液态玻璃的 TabBar 容器扩展到底部安全区，胶囊位置不变；TabBar 隐藏时页面与 FlatDesign 一样重新止于底部安全区之上），宿主用 `CYLBottomOverlayInsetStorageKey` / `onBottomOverlayInsetChange` 报告的数值自己为可滚动内容的末尾设置内边距
   *      （例如 List 的 `contentEndOffset(16 + inset)`），这是必须的：不设置时最后一行会留在 TabBar 下面。默认与系统样式的页面在两种模式下都止于 TabBar 之上。运行时改变它会重新布局页面并重新报告内边距。
   *      两个平台库都没有让这些页面止于 TabBar 之上的开关。
   *      在 Android 上页面延伸到 TabBar 之后，
   *      由页面自己按 TabBar 的高度设置滚动内容的内边距；在 iOS FlatDesign 上滚动内容按 TabBar 的高度设置内边距（additionalSafeAreaInsets）。true 让页面在这里也延伸到 TabBar 之后，
   *      宿主用报告的内边距设置内边距。
   *      为 true 时，没有设置 barTintColor 的液态玻璃胶囊在浅色模式下更清透（#C7FAFAFC，而不是 #DBFAFAFC；深色模式不变）。无论取何值，液态玻璃 TabBar 都接收从它上面开始的触摸（胶囊及加号按钮的凸出部分，或缩小后的球）：点击它不会点到其下的页面行，从它上面开始的滑动不会滚动页面；它两侧与下方的触摸仍传给页面。
   */
  @Prop @Watch('cylReportBottomOverlayInset') drawsPagesUnderTabBar: boolean = false;
  /**
   * [EN] The bar tint: the fill of the Liquid Glass capsule (it wins over the default and the clearer tint), and the colour of the FlatDesign bar in place of its blur; undefined (default) for none.
   *      A FlatDesign bar paints it twice, on the bar's container and on the row in it, so a translucent tint covers more than its own alpha says (#17203ACC: 17.2 % instead of 9.0 %); an opaque tint looks the same.
   * [CN] TabBar 的着色：液态玻璃胶囊的填充（优先于默认值与更清透的着色），以及 FlatDesign TabBar 的颜色（代替其模糊）；undefined（默认）表示不着色。
   *      FlatDesign TabBar 绘制它两次：在 TabBar 的容器上和其中的 Row 上，因此半透明着色的覆盖程度高于其自身的 alpha（#17203ACC：17.2 %，而不是 9.0 %）；不透明的着色看起来相同。
   */
  @Prop barTintColor: ResourceColor | undefined = undefined;
  /**
   * [EN] `-[CYLFlatDesignTabBar backgroundImage]`: a FlatDesign bar's image, tiled, in place of its blur; undefined for none.
   * [CN] 扁平样式 TabBar 的背景图（平铺），代替模糊；undefined 表示无。
   */
  @Prop barBackgroundImage: ResourceStr | undefined = undefined;
  /**
   * [EN] `-[CYLFlatDesignTabBar shadowImage]`: an image drawn as the bar's top line instead of the 0.5 vp shadow color.
   * [CN] 作为 TabBar 顶部线条绘制的图片，代替 0.5 vp 的阴影色。
   */
  @Prop shadowImage: ResourceStr | undefined = undefined;
  /**
   * [EN] -[CYLTabBar cyl_itemEdgeInsets]: space kept free at the two ends of the bar; the tabs and the plus button share
   *      the rest (centered items).
   * [CN] TabBar 两端留空；Tab 与加号按钮平分其余宽度（居中排列）。
   */
  @Prop itemEdgeInsets: CYLEdgeInsets = { top: 0, left: 0, bottom: 0, right: 0 };
  /** [EN] CYLTabBarControllerTitlePositionAdjustment (vp); an item's own adjustment wins. [CN] 全部标题的位置偏移；Tab 自己的偏移优先。 */
  @Prop titlePositionAdjustment: CYLTitleOffset = { horizontal: 0, vertical: 0 };
  /** [EN] unloadsUnselectedViewsOnMemoryWarning (#426). [CN] 内存警告时卸载未选中 Tab 的页面（#426）。 */
  @Prop unloadsUnselectedViewsOnMemoryWarning: boolean = false;
  /**
   * [EN] -didReceiveMemoryWarning: called after each memory warning with the tabs whose pages were unloaded and the
   *      ones still loaded (CYLSimulateMemoryWarningReport).
   * [CN] 每次内存警告后调用，参数为被卸载页面的 Tab 与仍保留的 Tab。
   */
  onMemoryWarning?: (unloaded: number[], loaded: number[]) => void;
  @StorageProp('cyl_memoryWarning') @Watch('cylOnMemoryWarning') private memoryWarning: number = 0;
  /** [EN] CYLTabBarControllerTabBarItemAnimationSpeed (Lottie). [CN] Lottie 动画速度。 */
  tabBarItemAnimationSpeed: number = 1;
  /**
   * [EN] tabBarItemAnimationLoops: the selected tab's Lottie, Rive or SVGA icon plays again after each pass until this
   *      is turned off, also while playing (docs/Animated-Item.md, the Rive loop); off by default.
   * [CN] tabBarItemAnimationLoops：选中 Tab 的 Lottie、Rive 或 SVGA 图标每次播放后再次播放，直到关闭，播放中也立即生效；默认关闭。
   */
  @Prop @Watch('cylOnLoopsChange') tabBarItemAnimationLoops: boolean = false;
  /** [EN] GIF tab images: playback, decoded frames by path, and a revision that redraws the icons. [CN] GIF Tab 图片：播放状态、按路径缓存的帧，以及触发重绘的修订号。 */
  private cylGIFPlayback: CYLGIFImagePlayback = new CYLGIFImagePlayback();
  private cylGIFFrames: Map<string, CYLGIFImageFrames> = new Map();
  private cylGIFLoading: Set<string> = new Set();
  private cylGIFDescriptors: Map<number, CYLGIFImageDescriptor> = new Map();
  @State private cylGIFRevision: number = 0;
  /** [EN] The one-colour detection of each GIF tab file (the item's detection, cached per file); the revision re-renders when a result arrives. [CN] 每个 GIF Tab 文件的单色检测结果（与条目相同的检测，按文件缓存）；结果到达时通过 revision 重新渲染。 */
  private cylGifColorKinds: Map<string, string> = new Map<string, string>();
  @State private cylGifColorKindRevision: number = 0;
  /**
   * [EN] -cyl_coverVisiableTabImageViewOrTabButton:...: an image covering a whole tab button (index -> image), as the
   *      Example's round Home cover; undefined: none.
   * [CN] 覆盖整个 Tab 按钮的图片（索引 -> 图片），如示例中的圆形首页封面；undefined 表示无。
   */
  @Prop tabCoverImages: (ResourceStr | undefined)[] = [];
  /**
   * [EN] The covers while the bar is dark ([userInterfaceStyle] first, else the app's color mode), by the same index. No entry:
   *      the light cover in both; an entry without a light one: no cover.
   * [CN] TabBar 为深色时的封面（先看 [userInterfaceStyle]，否则看 App 颜色模式），下标相同。没有该项：两种外观都用浅色封面；只有深色没有浅色：不显示封面。
   */
  @Prop tabCoverDarkImages: (ResourceStr | undefined)[] = [];
  /**
   * [EN] The skin's own interface style (iOS `CYLTabBarUserInterfaceStyle`): 'dark' or 'light' makes the bar draw that way
   *      whatever the system; '' follows the app's color mode. `CYLTabBarConfigurationResult.userInterfaceStyle` gives it. It
   *      styles the bar only, never the pages or the choice of skin.
   * [CN] 皮肤自己的界面样式（iOS `CYLTabBarUserInterfaceStyle`）：'dark' 或 'light' 使 TabBar 无论系统如何都按该样式绘制；'' 跟随 App 颜色模式。
   *      可取自 `CYLTabBarConfigurationResult.userInterfaceStyle`。只影响 TabBar，不影响页面与皮肤选择。
   */
  @Prop userInterfaceStyle: string = '';
  @State private replayTokens: number[] = [];
  imageSize: number = 26;
  /**
   * [EN] -[CYLTabBarController cyl_loginRequiredTabBarItemIdentifiers] (issue #19): tabs that need a login. While
   *      loggedIn is false, selecting one calls presentLogin instead; it is selected when the completion gets true.
   * [CN] 需要登录的 Tab（issue #19）。未登录时选中它们会调用 presentLogin；completion 传 true 后才选中。
   */
  @Prop loginRequiredTabBarItemIdentifiers: string[] = [];
  /** [EN] cyl_loggedIn. [CN] 是否已登录。 */
  @Prop loggedIn: boolean = true;
  /** [EN] cyl_presentLoginBlock: shows the login UI, then calls completion(true) when logged in. [CN] 显示登录界面，登录后调用 completion(true)。 */
  presentLogin?: (index: number, identifier: string, completion: (loggedIn: boolean) => void) => void;
  /** [EN] cyl_loggedIn setter / CYLTabBarLoginStateDidChangeNotification: the login completed. [CN] 登录状态变化。 */
  loginStateDidChange?: (loggedIn: boolean) => void;
  /** [EN] cyl_tabButtonTapAnimationType: played on the tapped tab's icon. [CN] 点击 Tab 时图标播放的动画。 */
  @Prop tapAnimationType: CYLTabButtonTapAnimationType = CYLTabButtonTapAnimationType.None;
  /** [EN] cyl_tabButtonHapticFeedbackEnabled (needs ohos.permission.VIBRATE). [CN] 点击时触感反馈（需 ohos.permission.VIBRATE）。 */
  @Prop hapticFeedbackEnabled: boolean = false;
  /** [EN] cyl_tabButtonHapticFeedbackStyle. [CN] 触感强度。 */
  @Prop hapticFeedbackStyle: CYLImpactFeedbackStyle = CYLImpactFeedbackStyle.Medium;
  /**
   * [EN] cyl_didLongPressControlBlock / -tabBarController:didLongPressControl: (issue #535): a long press on a tab (its
   *      index) or on the plus button (CYLPlusButtonPageIndex).
   * [CN] 长按 Tab（其索引）或加号按钮（CYLPlusButtonPageIndex）。
   */
  didLongPress?: (index: number, identifier: string) => void;
  /** [EN] cyl_tabBarItemLongPressDuration (ms), 500 by default. [CN] 长按时长（毫秒），默认 500。 */
  @Prop longPressDuration: number = 500;
  /** [EN] cyl_doubleTapBlock (issue #152): a second tap on a tab within doubleTapInterval. [CN] 在间隔内再次点击同一 Tab。 */
  didDoubleTap?: (index: number, identifier: string) => void;
  /** [EN] cyl_tabBarItemDoubleTapInterval (ms), 300 by default. [CN] 双击间隔（毫秒），默认 300。 */
  @Prop doubleTapInterval: number = 300;
  /** [EN] cyl_swipeToSwitchTabEnabled: swipe the page left / right for the next / previous tab. [CN] 左右滑动页面切换到下一个 / 上一个 Tab。 */
  @Prop swipeToSwitchTabEnabled: boolean = false;
  @State private tapScale: number[] = [];
  @State private tapAngle: number[] = [];
  @State private tapFlip: number[] = [];
  @State private tapOffset: number[] = [];
  /**
   * [EN] cyl_tabButtonAnimation (issue #535): a CYLTabButtonAnimation played on the tab buttons (select, deselect,
   *      reselect, press, badge change); it replaces tapAnimationType. [CN] Tab 按钮的点击动画对象；设置后替代 tapAnimationType。
   */
  tabButtonAnimation?: CYLTabButtonAnimation;
  @State private tapFlipX: number[] = [];
  @State private tapTitleOpacity: number[] = [];
  @State private tapTitleScale: number[] = [];
  @State private tapBadgeScale: number[] = [];
  @State private tapFrameImages: (ResourceStr | undefined)[] = [];
  @State private tapFireworks: number[] = [];
  @State private tapFireworkImages: (ResourceStr | undefined)[] = [];
  private lastTapIndex: number = -2;
  /** [EN] The tab whose long press was reported in this touch: its click is not a tap. [CN] 本次触摸中已报告长按的 Tab：其 click 不算点击。 */
  private cylLongPressedIndex: number = -2;
  /** [EN] One touch taps a tab once, as a drag of the lens or as a click. [CN] 一次触摸只点击一次 Tab：镜片拖动或 click 二者之一。 */
  private cylTouchOnce: CYLTouchOnce = new CYLTouchOnce();
  private lastTapTime: number = 0;
  /**
   * [EN] CYLTabBarSlideTransitionAnimator: the new page slides in from the side of its tab (duration ms; 0 off).
   * [CN] 新页面从其 Tab 所在一侧滑入（时长毫秒；0 关闭）。
   */
  @Prop slideTransitionDuration: number = 0;
  @State private slideOffset: number = 0;
  /** [EN] The color mode the host set ('dark' / 'light'); empty while the host sets none, then the system mode decides. [CN] 宿主设置的颜色模式（'dark' / 'light'）；宿主未设置时为空，此时由系统模式决定。 */
  @StorageProp('cyl_colorMode') private colorMode: string = '';
  /**
   * [EN] Registers the system color mode in AppStorage before the binding below creates the key (a key created first would hold LIGHT and never follow the system).
   * [CN] 在下方绑定创建该键之前，把系统颜色模式登记到 AppStorage（先创建的键会固定为 LIGHT，不再跟随系统）。
   */
  private cylSystemModeTracked: boolean = CYLLiquidGlass.trackSystemColorMode();
  /**
   * [EN] The mode of the host configuration (ColorMode), stored by `CYLLiquidGlass.trackSystemColorMode`; -1 until it is known. Reading it in `cylIsDarkBar` makes a system switch repaint the bar.
   * [CN] 宿主配置的模式（ColorMode），由 `CYLLiquidGlass.trackSystemColorMode` 存储；得知之前为 -1。`cylIsDarkBar` 读取它，系统切换时 TabBar 重绘。
   */
  @StorageProp('cyl_systemColorMode') private cylHostColorMode: number = -1;
  /** [EN] ArkUI's own key, for as long as the mode above is not known. [CN] ArkUI 自己的键，在得知上述模式之前使用。 */
  @StorageProp('colorMode') private cylSystemColorMode: number = ColorMode.LIGHT;
  /**
   * [EN] -tabBarController:didSelectControl:: every reported tap, with the index selected before it (a re-tap has
   *      previous === index).
   * [CN] 每次点击后调用，附点击前的选中索引（再次点击时 previous === index）。
   */
  didSelectControl?: (index: number, previous: number) => void;
  /** [EN] cyl_tabBarMinimizeBehavior (issue #13). [CN] 滚动时 TabBar 的反应。 */
  @Prop @Watch('cylRestoreFromScroll') tabBarMinimizeBehavior: CYLTabBarMinimizeBehavior = CYLTabBarMinimizeBehavior.Never;
  /** [EN] cyl_hidesTabBarOnScroll: OnScrollDown when on (Automatic means OnScrollDown here). [CN] 开启时等同 OnScrollDown。 */
  @Prop @Watch('cylRestoreFromScroll') hidesTabBarOnScroll: boolean = false;
  @State @Watch('cylReportBottomOverlayInset') private scrollHidden: boolean = false;
  /** [EN] The laid-out height of the bar's container, in vp. [CN] TabBar 容器布局后的高度（vp）。 */
  @State private cylBarHeight: number = 0;
  /** [EN] The last inset reported; -1 before the first report, so the key exists and the callback runs once with 0 at the start. [CN] 上次报告的内边距；第一次报告前为 -1，因此启动时键会存在且回调以 0 运行一次。 */
  private cylReportedBottomInset: number = -1;
  /** [EN] The id of this controller in the registry of inset owners. [CN] 本控制器在内边距拥有者注册表中的 id。 */
  private cylInsetOwnerId: number = ++cylInsetOwnerCounter;
  /** [EN] Set when the controller goes away: it reports nothing and writes nothing after that, so a late watch or area change cannot write the key or register it again. [CN] 控制器消失时设置：此后不再报告也不再写入，因此迟到的 watch 或区域变化不会写键，也不会让它再次登记。 */
  private cylInsetReleased: boolean = false;
  /**
   * [EN] Called once with 0 when the controller starts, then whenever this controller's own inset changes: how much of a page the bar covers, in vp (the measured
   *      height of the bar's container with `drawsPagesUnderTabBar` true and the bar shown in FlatDesign or Liquid Glass; 0 otherwise). It carries this
   *      controller's own value; the AppStorage key `CYLBottomOverlayInsetStorageKey` holds the value written last, so the two are equal while one controller is alive.
   *      While the Liquid Glass bar morphs into the ball and back it is called with the heights in between.
   * [CN] 控制器启动时以 0 调用一次，之后本控制器自己的内边距每次变化时调用：TabBar 覆盖页面的高度（vp）（`drawsPagesUnderTabBar` 为 true 且 FlatDesign 或液态玻璃的 TabBar
   *      显示时为 TabBar 容器的实测高度，否则为 0）。它携带本控制器自己的值；AppStorage 键 `CYLBottomOverlayInsetStorageKey` 中是最后写入的值，因此只有一个控制器存活时两者相等。
   *      液态玻璃 TabBar 变成球及恢复的过程中，以中间高度调用。
   */
  onBottomOverlayInsetChange?: (bottomOverlayInset: number) => void;
  /**
   * [EN] Liquid Glass minimized by scrolling (CYLLiquidGlass.ets): the capsule is a ball with the selected tab; scrolling the
   *      other way or tapping the ball expands it. The other styles hide the bar instead (`scrollHidden`).
   * [CN] 液态玻璃被滚动缩小（CYLLiquidGlass.ets）：胶囊变成只含选中 Tab 的球；反向滚动或点按球即展开。其他样式则隐藏 TabBar（`scrollHidden`）。
   */
  @State private glassCollapsed: boolean = false;
  /** [EN] The controller's width, for the Liquid Glass slots (vp). [CN] 控制器宽度，用于液态玻璃的槽位（vp）。 */
  @State private glassWidth: number = 0;
  /** [EN] Title widths (vp) by text, cleared when the bar's width changes. A font scale change that keeps the width does not clear them. [CN] 按文字缓存的标题宽度（vp），TabBar 宽度变化时清空；仅系统字号变化而宽度不变时不会清空。 */
  private titleWidths: Map<string, number> = new Map<string, number>();
  /** [EN] The gesture bar's height (vp), so the capsule floats 24 vp above the screen's bottom. [CN] 手势条高度（vp），使胶囊距屏幕底部 24 vp。 */
  @State private glassGestureBarHeight: number = 0;
  /**
   * [EN] The place of the capsule, or of the ball it is minimized to (vp, global), of the plus button's image, and the controller's left edge: the layers that take the touches on the
   *      bar (`cyl-glass-ball-hit`, `cyl-glass-plus-hit`) get their size and their x from them. They are pinned to the controller's bottom (`cylGlassBarBottom`), and the two y values
   *      only give the distance between them: over pages that end at the bar the container floats by `position`, which `onAreaChange` leaves out of what it reports (measured, API 21).
   * [CN] 胶囊或其缩小成的球（vp，全局）、加号按钮图片以及控制器左边缘的位置：接收 TabBar 上触摸的图层（`cyl-glass-ball-hit`、`cyl-glass-plus-hit`）据此得到尺寸与 x。图层固定在控制器的底部
   *      （`cylGlassBarBottom`），两个 y 值只用来求两者的距离：页面止于 TabBar 之上时，容器通过 `position` 悬浮，而 `onAreaChange` 报告的位置不包含它（在 API 21 上测得）。
   */
  @State private cylBallX: number = 0;
  @State private cylBallY: number = 0;
  @State private cylBallWidth: number = 0;
  @State private cylBallHeight: number = 0;
  @State private cylPlusImageX: number = 0;
  @State private cylPlusImageY: number = 0;
  @State private cylRootX: number = 0;
  /**
   * [EN] The Liquid Glass lens (iOS 26): its position in slots (fractional while it slides or follows a finger), its stretch
   *      along the motion (jelly), and how much it is lifted (pressed or dragged). Separate layers: no tab node is rebuilt.
   * [CN] 液态玻璃的镜片（iOS 26）：以槽位计的位置（滑动或跟随手指时为小数）、沿运动方向的拉伸（果冻效果）与抬起程度（按压或拖动）。
   *      独立图层：不重建任何 Tab 节点。
   */
  @State private glassLensPosition: number = -1;
  @State private glassLensStretch: number = 1;
  @State private glassLensLift: number = 0;
  /**
   * [EN] The slot row runs right to left. Starts from the app's language, then follows what ArkUI laid out (`cylMeasureLayoutDirection`).
   *      A bar forced by `direction` is handled only if ArkUI mirrors its slots; that is not verified on the emulator (a `direction` on a
   *      parent did not mirror the test bar). The lens, the drag and the minimized ball use it.
   * [CN] 槽位行按从右到左排列。初值取应用语言，之后以 ArkUI 实际排列为准（`cylMeasureLayoutDirection`）。被 `direction` 强制方向的 TabBar
   *      只有在 ArkUI 镜像其槽位时才会被处理；尚未在模拟器上验证（父组件的 `direction` 没有镜像测试用 TabBar）。镜片、拖动与缩小的球都使用它。
   */
  @State private glassRtl: boolean = cylLanguageIsRtl();
  /** [EN] The global x and width of each slot's last layout, by tab index (-1: plus button). [CN] 各槽位最近一次布局的全局 x 与宽度，按 Tab 序号（-1 为加号按钮）。 */
  private cylSlotAreas: Map<number, number[]> = new Map<number, number[]>();
  /** [EN] A direction measure is scheduled. [CN] 已安排一次方向测量。 */
  private cylMeasurePending: boolean = false;
  /** [EN] The time (ms) the running Liquid Glass morph ends, plus a margin; 0 when none ran. [CN] 正在进行的液态玻璃形变的结束时间（毫秒）加余量；没有形变时为 0。 */
  private cylMorphUntil: number = 0;
  private glassDragging: boolean = false;
  /** [EN] A finger is down on the capsule; pan updates after it lifts are ignored. [CN] 手指按在胶囊上；抬起后的拖动更新被忽略。 */
  private glassTouchActive: boolean = false;
  @StorageProp('cyl_scrollDelta') @Watch('cylOnScroll') private scrollDelta: number = 0;
  @StorageProp('cyl_restoreTabBar') @Watch('cylRestoreFromScroll') private restoreToken: number = 0;
  /** [EN] Scrolls until this time do not hide the bar (after a restore). [CN] 在此时间前的滚动不会隐藏 TabBar（恢复之后）。 */
  private cylIgnoreScrollUntil: number = 0;
  /** [EN] The page of the selected tab can scroll back by at least this much, in vp (`cylScrollLowerBound`). [CN] 选中 Tab 的页面至少还能往回滚动这么多，单位 vp（`cylScrollLowerBound`）。 */
  private cylScrolled: number = 0;
  /** [EN] Where the finger on the pages came down (vp). [CN] 页面上的手指按下的位置（vp）。 */
  private cylPagesTouchX: number = 0;
  private cylPagesTouchY: number = 0;
  private cylPagesTouchId: number = -1;
  private cylScrollFinger: CYLScrollFinger = new CYLScrollFinger();
  /**
   * [EN] Called when scrolling hides or shows the bar (true: shown), for apps and tests (iOS
   *      CYLTabBarMinimizeStateDidChangeNotification). [CN] 滚动隐藏或显示 TabBar 时调用（true 为显示）。
   */
  tabBarVisibilityDidChange?: (visible: boolean) => void;
  @StorageProp('cyl_selectRequest') @Watch('cylOnSelectRequest') private selectRequest: string = '';
  /** [EN] cyl_tabButtonTapSoundEnabled. [CN] 点击时播放音效。 */
  @Prop tapSoundEnabled: boolean = false;
  /** [EN] cyl_tabButtonTapSoundURL: a rawfile path. [CN] 音效的 rawfile 路径。 */
  @Prop tapSoundPath: string = 'cyl_tap_click.wav';
  shouldSelect?: (index: number, identifier: string) => boolean;
  didSelect?: (index: number, identifier: string) => void;
  plusButtonAction?: () => void;
  @BuilderParam pageBuilder: (index: number, identifier: string) => void = this.cylEmptyPage;
  @State private loaded: number[] = [];
  @State private plusPressed: boolean = false;
  /**
   * [EN] Issue list #31: the keyboard is up and does not move the page (KeyboardAvoidMode other than OFFSET and OFFSET_WITH_CARET). The tab bar then
   *      leaves the layout instead of riding up on top of the keyboard: like iOS, it stays where it is, behind the keyboard. RESIZE and
   *      RESIZE_WITH_CARET resize the page. NONE does neither, and is handled like them for an app that lifts the whole controller itself: such an app
   *      sets NONE (API 14), or RESIZE without its own padding on API 12 and 13.
   * [CN] 问题清单 #31：键盘弹出但不上移页面（避让模式不是 OFFSET 与 OFFSET_WITH_CARET）。此时 TabBar 退出布局，不随键盘上移：与 iOS 相同，留在原处被键盘遮住。
   *      RESIZE 与 RESIZE_WITH_CARET 会缩小页面。NONE 两者都不做，但按相同方式处理，供自行抬高整个控制器的 App 使用：这类 App 应设置 NONE（API 14），
   *      在 API 12 与 13 上则使用 RESIZE 并去掉自己的内边距。
   */
  @State @Watch('cylReportBottomOverlayInset') private keyboardCoversTabBar: boolean = false;
  /**
   * [EN] Issue list #63, #64: the bar's content is not drawn, takes no touches and is not in the accessibility tree; its place in the layout stays.
   *      It is on a node between the container and the row: a visibility change of the container runs its slide, and a change on the row writes the row's
   *      attributes again.
   * [CN] 问题清单 #63、#64：TabBar 的内容不绘制、不接收触摸，也不在无障碍树中；布局中的位置保留。它作用于容器与 Row 之间的节点：容器的可见性变化会触发其滑动动画，
   *      而 Row 上的变化会重新写入 Row 的属性。
   */
  @State private cylKeyboardHidesTabBar: boolean = false;
  /** [EN] KeyboardAvoidMode.OFFSET and OFFSET_WITH_CARET: the keyboard moves the whole page up instead of resizing it. [CN] KeyboardAvoidMode.OFFSET 与 OFFSET_WITH_CARET：键盘把整个页面上移，而不是缩小页面。 */
  @State private cylKeyboardMovesPage: boolean = true;
  private cylKeyboardTimer: number = -1;
  private cylKeyboardReadTimer: number = -1;
  private cylKeyboardWindow: window.Window | undefined = undefined;
  /**
   * [EN] CYLDeallocBlockExecutor's controller of this page (iOS: the layout block; here the keyboard listener, as a keyed
   *      dealloc callback `cyl.core.keyboardListener`, run by `aboutToDisappear()`).
   * [CN] 本控制器的 CYLDeallocBlockExecutor 控制器（iOS 用于布局 block；这里用于键盘监听，作为带 key 的 dealloc 回调
   *      `cyl.core.keyboardListener`，由 `aboutToDisappear()` 运行）。
   */
  private cylLifecycle: LifecycleController<CYLTabBarController> | undefined = undefined;
  private cylKeyboardListener: (height: number) => void = (height: number) => {
    // [EN] As iOS (restoreTabBar(for:) on UIKeyboardWillShowNotification): the keyboard coming up is an interruption that
    //      shows a scroll-hidden bar, or a minimized Liquid Glass bar, again; its going away is not.
    // [CN] 与 iOS 相同（UIKeyboardWillShowNotification）：键盘弹出是一次打断，会重新显示被滚动隐藏或缩小的液态玻璃 TabBar；键盘收起不算打断。
    if (cylKeyboardRestores(height, this.cylKeyboardShown, this.scrollHidden, this.glassCollapsed)) {
      this.cylRestoreFromScroll();
    }
    const shown = height > 0;
    this.cylKeyboardShown = shown;
    this.cylKeyboardMovesPage = this.cylReadKeyboardMovesPage();
    this.keyboardCoversTabBar = cylKeyboardCoversTabBar(height, this.cylKeyboardMovesPage);
    // [EN] A page that is moved: the bar keeps its place on the screen (expandSafeArea), so the keyboard slides over it and off it; it is hidden once
    //      it is covered and shown at once. A page that is resized: the bar would move with the page's bottom, so it is hidden at once and shown once
    //      the page has its size back.
    // [CN] 页面上移时：TabBar 留在屏幕上的原位（expandSafeArea），由键盘滑过来盖住、再滑开；被盖住后才隐藏，键盘收起时立即显示。页面缩小时：TabBar 会跟随页面底部移动，
    //      因此立即隐藏，等页面恢复大小后再显示。
    clearTimeout(this.cylKeyboardTimer);
    clearTimeout(this.cylKeyboardReadTimer);
    if (shown === this.cylKeyboardMovesPage) {
      this.cylKeyboardTimer = setTimeout(() => {
        this.cylKeyboardHidesTabBar = shown;
      }, CYLKeyboardAnimationDuration);
    } else {
      this.cylKeyboardHidesTabBar = shown;
    }
  };
  private cylKeyboardShown: boolean = false;
  /**
   * [EN] Issue list #64: on API 21 ArkUI lays out the page for the keyboard right after this event and before the frame that writes the state above, so the
   *      bar would be visible above the keyboard until then. `animateTo` writes the state at once. The closure is empty: a change of the visibility inside
   *      it would fade the bar. In the public source of API 12 to 18 the page is laid out before the event comes, and the call only saves the wait for the
   *      next frame; API 12 to 20 were not run. Only for the event: a reading of the window can come while the page is still being built.
   * [CN] 问题清单 #64：在 API 21 上，ArkUI 在此事件之后立即为键盘布局页面，早于写入上述状态的那一帧，因此 TabBar 会在此之前可见地位于键盘上方。`animateTo` 会立即写入状态。
   *      闭包为空：在其中改变可见性会使 TabBar 淡出。在 API 12 到 18 的公开源码中，页面在事件到来之前已完成布局，此调用只是省去等待下一帧；API 12 到 20 未运行验证。
   *      仅用于该事件：读取窗口时页面可能仍在构建。
   */
  private cylKeyboardHeightListener: (height: number) => void = (height: number) => {
    this.cylKeyboardListener(height);
    if (height > 0) {
      this.getUIContext().animateTo({ duration: 0 }, () => {});
    }
  };
  /**
   * [EN] The keyboard of another window (a dialog's sub-window, the other app of a split screen) sends no height event here when it goes, but its avoid
   *      area goes to 0: this is the way back. In a page that is resized the bar must not be back before the page has grown, so there it waits, and a
   *      height event comes first.
   * [CN] 其他窗口（对话框子窗口、分屏中的另一个 App）的键盘收起时不会向本窗口发送高度事件，但其避让区域会变为 0：由此恢复。若页面是缩小的，TabBar 不能先于页面恢复高度返回，因此先等待，高度事件优先。
   */
  private cylAvoidAreaListener: (options: window.AvoidAreaOptions) => void = (options: window.AvoidAreaOptions) => {
    if (options.type !== window.AvoidAreaType.TYPE_KEYBOARD || options.area.bottomRect.height > 0 || !this.cylKeyboardShown) {
      return;
    }
    if (this.cylKeyboardMovesPage) {
      // [EN] Reads the window: a late 0 may come after the keyboard has opened again. [CN] 读取窗口：迟到的 0 可能在键盘再次弹出之后才到来。
      this.cylWindowListener();
    } else {
      this.cylReadKeyboardAgain();
    }
  };
  /**
   * [EN] The keyboard can go without a `keyboardHeightChange` (the app goes to the background, the window loses the focus): reads the window and shows the bar
   *      again if there is no keyboard. It never hides the bar: when a dialog's sub-window closes, this comes while the window still reports its keyboard.
   * [CN] 键盘可能在没有 `keyboardHeightChange` 的情况下消失（App 进入后台、窗口失去焦点）：读取窗口，若已没有键盘则重新显示 TabBar。它从不隐藏 TabBar：对话框子窗口关闭时，
   *      此调用到来时窗口仍会报告该子窗口的键盘。
   */
  private cylWindowListener: () => void = () => {
    if (this.cylKeyboardShown && this.cylReadKeyboardHeight() === 0) {
      this.cylKeyboardListener(0);
    }
  };

  /** [EN] The height of the keyboard of any window on the display, as far as it covers this window. [CN] 屏幕上任意窗口的键盘覆盖本窗口的高度。 */
  private cylReadKeyboardHeight(): number {
    try {
      return this.cylKeyboardWindow?.getWindowAvoidArea(window.AvoidAreaType.TYPE_KEYBOARD).bottomRect.height ?? 0;
    } catch (error) {
      // [EN] The window is gone and sends no event that could show the bar again: no keyboard. [CN] 窗口已销毁，不会再有事件让 TabBar 重新显示：视为没有键盘。
      return 0;
    }
  }

  /** [EN] Shows the bar again if the keyboard has gone by the end of its animation; a height event before that clears the timer. [CN] 若键盘在其动画结束时已消失，则重新显示 TabBar；此前到来的高度事件会清除此定时器。 */
  private cylReadKeyboardAgain(): void {
    clearTimeout(this.cylKeyboardReadTimer);
    this.cylKeyboardReadTimer = setTimeout(this.cylWindowListener, CYLKeyboardAnimationDuration);
  }

  private cylReadKeyboardMovesPage(): boolean {
    try {
      return cylKeyboardMovesPage(this.getUIContext().getKeyboardAvoidMode());
    } catch (error) {
      return true;
    }
  }

  @Builder
  cylEmptyPage(index: number, identifier: string) {
  }

  aboutToAppear(): void {
    CYLLiquidGlass.trackSystemColorMode(this.getUIContext().getHostContext());
    // [EN] cyltabbar plays Lottie (@ohos/lottie), Rive (@ohos/rive) and SVGA (its own player): CYLAnimatedItemView draws them.
    // [CN] cyltabbar 播放 Lottie、Rive 与 SVGA（自带播放器）：由 CYLAnimatedItemView 绘制。
    this.cylLifecycle = new LifecycleController<CYLTabBarController>(this);
    this.cylLifecycle.registry.addLifecycleCallback<CYLTabBarController>('didReceiveMemoryWarning', (owner: CYLTabBarController) => owner.cylUnloadOnMemoryWarning(), { key: 'cyl.core.memoryWarning' });
    // [EN] Lottie and SVGA play through the component's engines (cylanimateditem_lottie, cylanimateditem); Rive through
    //      cyltabbar's view. [CN] Lottie 与 SVGA 通过组件的引擎播放；Rive 通过 cyltabbar 的视图播放。
    CYLAnimatedItemLottie.register();
    CYLAnimatedItemSVGA.register();
    ['Rive'].forEach((type: string) => CYLAnimatedItemEngines.register(type));
    // [EN] A HAP installed with the x86_64 debug engine kit: Rive also plays on the x86_64 emulator.
    // [CN] 安装了 x86_64 调试引擎包的 HAP：Rive 也能在 x86_64 模拟器上播放。
    CYLAnimatedItemEngines.loadX86_64DebugEngines(this.getUIContext().getHostContext());
    this.loaded = [this.selectedIndex];
    this.cylGIFPlayback.loops = this.tabBarItemAnimationLoops;
    this.cylLoadGIFImages();
    while (this.badges.length < this.tabBarItemsAttributes.length) {
      this.badges.push(new CYLBadge());
    }
    // [EN] The badges post cyl.badge.didShow / didClear to the observers of this controller and of LifecycleCenter.
    // [CN] 角标把 cyl.badge.didShow / didClear 发给本控制器与 LifecycleCenter 的观察者。
    const poster: (name: string, info: Record<string, Object>) => void = (name: string, info: Record<string, Object>): void => {
      this.cylLifecycle?.registry.postLifecycleEvent(name, info);
    };
    this.badges.forEach((badge: CYLBadge) => {
      badge.eventPoster = poster;
    });
    this.plusButtonBadge.eventPoster = poster;
    this.cylObserveKeyboard();
    // [EN] The key exists from the start: 0 until the bar covers a page. [CN] 键从一开始就存在：TabBar 覆盖页面之前为 0。
    this.cylReportBottomOverlayInset();
    // [EN] The Liquid Glass lens starts on the selected slot. [CN] 液态玻璃镜片从选中槽位开始。
    this.glassLensPosition = this.cylGlassSelectedSlot();
    this.cylLifecycle.aboutToAppear();
    cylActiveLifecycle = this.cylLifecycle;
  }

  aboutToDisappear(): void {
    // [EN] The callbacks registered through cyl_addTabBarControllerDeallocCallback run here. [CN] 通过 cyl_addTabBarControllerDeallocCallback 登记的回调在此运行。
    this.cylLifecycle?.aboutToDisappear();
    if (cylActiveLifecycle === this.cylLifecycle) {
      cylActiveLifecycle = undefined;
    }
    // [EN] Release this controller's inset, only when this controller is the owner of the key: when the key holds the value it last reported, the key goes to the newest surviving owner or to 0; otherwise it stays as it is. The callbacks of the survivors do not run.
    // [CN] 释放本控制器的内边距，仅当本控制器是该键的拥有者时：键中是它最后报告的值时，键回到仍存活的最新拥有者的值或 0；否则保持不变。存活控制器的回调不会运行。
    this.cylInsetReleased = true;
    const keyValue: number | undefined = AppStorage.has(CYLBottomOverlayInsetStorageKey) ? AppStorage.get<number>(CYLBottomOverlayInsetStorageKey) : undefined;
    const release: CYLInsetRelease = cylInsetOwnersRelease(cylInsetOwners, this.cylInsetOwnerId, keyValue);
    cylInsetOwners = release.owners;
    if (release.writeKey) {
      AppStorage.setOrCreate<number>(CYLBottomOverlayInsetStorageKey, release.value);
    }
  }

  /**
   * [EN] Removes the keyboard listener (the keyed dealloc callback `cyl.core.keyboardListener`).
   * [CN] 移除键盘监听（带 key 的 dealloc 回调 `cyl.core.keyboardListener`）。
   */
  private cylRemoveKeyboardListener(): void {
    clearTimeout(this.cylKeyboardTimer);
    clearTimeout(this.cylKeyboardReadTimer);
    try {
      this.cylKeyboardWindow?.off('keyboardHeightChange', this.cylKeyboardHeightListener);
      this.cylKeyboardWindow?.off('avoidAreaChange', this.cylAvoidAreaListener);
      this.cylKeyboardWindow?.off('windowEvent', this.cylWindowListener);
    } catch (error) {
      // [EN] The window is already gone. [CN] 窗口已销毁。
    }
    this.cylKeyboardWindow = undefined;
  }

  /**
   * [EN] The window this controller is in, by the name its UI context knows. `getLastWindow` gives the top window of the app, which is another one while a
   *      sub-window (a splash, a dialog, a login) is above this page, so it is only used when no window is found by name.
   * [CN] 本控制器所在的窗口，按其 UI 上下文中的窗口名查找。`getLastWindow` 返回的是 App 最上层的窗口：当子窗口（启动页、对话框、登录）位于本页面上方时，它是另一个窗口，因此仅在按名称找不到窗口时使用。
   */
  private async cylFindOwnWindow(context: Context): Promise<window.Window | undefined> {
    try {
      const name = this.getUIContext().getWindowName();
      if (name !== undefined) {
        return window.findWindow(name);
      }
    } catch (error) {
      // [EN] No window of that name. [CN] 没有该名称的窗口。
    }
    try {
      return await window.getLastWindow(context);
    } catch (error) {
      // [EN] No window (e.g. the previewer): the bar keeps its normal layout. [CN] 没有窗口（如预览器）：TabBar 保持普通布局。
      return undefined;
    }
  }

  /**
   * [EN] Follows the keyboard height of the window (issue list #31). [CN] 监听窗口的键盘高度（问题清单 #31）。
   */
  private cylObserveKeyboard(): void {
    this.cylKeyboardMovesPage = this.cylReadKeyboardMovesPage();
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.cylFindOwnWindow(context).then((found: window.Window | undefined) => {
      if (found === undefined) {
        return;
      }
      this.cylKeyboardWindow = found;
      found.on('keyboardHeightChange', this.cylKeyboardHeightListener);
      found.on('avoidAreaChange', this.cylAvoidAreaListener);
      found.on('windowEvent', this.cylWindowListener);
      // [EN] The keyboard can be up already. It may be the one of another window, so it is read again. [CN] 键盘可能已经弹出。它可能属于其他窗口，因此会再读取一次。
      const height = this.cylReadKeyboardHeight();
      if (height > 0) {
        this.cylKeyboardListener(height);
        this.cylReadKeyboardAgain();
      }
      // [EN] If the component already disappeared (the window came late), the page is already torn down, so a new callback would never run: remove now.
      // [CN] 若组件已消失（窗口回调较晚），此时新回调不会再执行：立即移除。
      const lifecycle = this.cylLifecycle;
      if (lifecycle === undefined || lifecycle.isDetached) {
        this.cylRemoveKeyboardListener();
      } else {
        lifecycle.registry.addDeallocCallback<CYLTabBarController>((owner: CYLTabBarController) => owner.cylRemoveKeyboardListener(), { key: 'cyl.core.keyboardListener' });
      }
      try {
        const area = found.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
        this.glassGestureBarHeight = this.getUIContext().px2vp(area.bottomRect.height);
      } catch (error) {
        this.glassGestureBarHeight = 0;
      }
    }).catch(() => {
      // [EN] The window is already gone. [CN] 窗口已销毁。
    });
  }

  /**
   * [EN] -setSelectedIndex: through the delegate: shouldSelect may refuse; didSelect follows.
   * [CN] 经过代理设置选中索引：shouldSelect 可拒绝；随后调用 didSelect。
   */
  cylOnScroll(): void {
    const behavior = this.cylScrollBehavior();
    const delta = this.scrollDelta;
    const byUser = this.cylScrollFinger.report(delta, Date.now());
    // [EN] Counted the way that hides the bar. A page that moves by itself, and a scroll that still runs after the bar was brought back, only take away: it may be the scroll of another page.
    // [CN] 按隐藏 TabBar 的方向累加。页面自行移动，以及 TabBar 恢复之后仍在进行的滚动，只减不增：后者可能是另一个页面的滚动。
    const way = behavior === CYLTabBarMinimizeBehavior.OnScrollUp ? -delta : delta;
    this.cylScrolled = cylScrollLowerBound(this.cylScrolled, byUser && this.cylScrollFinger.mayHide() ? way : Math.min(0, way));
    if (behavior === CYLTabBarMinimizeBehavior.Never || behavior === CYLTabBarMinimizeBehavior.Automatic) {
      this.scrollHidden = false;
      return;
    }
    if (!byUser || Math.abs(delta) < 2) {
      return;
    }
    const down = delta > 0;
    const hidden = behavior === CYLTabBarMinimizeBehavior.OnScrollDown ? down : !down;
    if (hidden && (Date.now() < this.cylIgnoreScrollUntil || !this.cylScrollFinger.mayHide() || !cylScrollMayHide(this.cylScrolled, this.cylHiddenGain()))) {
      return;
    }
    this.cylSetScrollHidden(hidden);
  }

  /** [EN] `tabBarMinimizeBehavior`, with `hidesTabBarOnScroll` as OnScrollDown. [CN] `tabBarMinimizeBehavior`，其中 `hidesTabBarOnScroll` 等同于 OnScrollDown。 */
  private cylScrollBehavior(): CYLTabBarMinimizeBehavior {
    const behavior = this.tabBarMinimizeBehavior;
    const unset = behavior === CYLTabBarMinimizeBehavior.Never || behavior === CYLTabBarMinimizeBehavior.Automatic;
    return unset && this.hidesTabBarOnScroll ? CYLTabBarMinimizeBehavior.OnScrollDown : behavior;
  }

  /** [EN] How much higher (vp) the visible part of a page is without the bar, or with the ball. [CN] TabBar 隐藏或缩小成球后，页面可见部分增加的高度（vp）。 */
  private cylHiddenGain(): number {
    return this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? this.cylGlassRowHeight() - CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED : this.cylBarHeight;
  }

  /**
   * [EN] A finger that moves back over the pages shows a bar that scrolling hid or minimized, also when the page does not scroll (`cylDragShowsBar`): a finger that pulls a short
   *      page past its end counts as scrolling too, and without the bar such a page has nothing left to scroll. `CYLScrollFinger` learns the direction of the finger here. It only watches:
   *      every gesture of the pages goes on as before.
   * [CN] 手指在页面上往回移动时，显示被滚动隐藏或缩小的 TabBar，即使页面没有滚动（`cylDragShowsBar`）：手指把较短的页面拉过末尾也算作滚动，而 TabBar 隐藏后这样的页面已没有内容可滚动。
   *      `CYLScrollFinger` 在这里得知手指的方向。这里只是观察：页面的所有手势照常进行。
   */
  private cylOnPagesTouch(event: TouchEvent): void {
    const finger = event.changedTouches.length > 0 ? event.changedTouches[0] : undefined;
    if (finger === undefined) {
      return;
    }
    // [EN] Another finger starts again. [CN] 换了另一根手指时重新开始。
    if (event.type === TouchType.Down || finger.id !== this.cylPagesTouchId) {
      this.cylPagesTouchId = finger.id;
      this.cylPagesTouchX = finger.windowX;
      this.cylPagesTouchY = finger.windowY;
      this.cylScrollFinger.start(finger.windowX, finger.windowY);
    }
    if (event.type === TouchType.Move) {
      this.cylScrollFinger.move(finger.windowX, finger.windowY);
    } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
      this.cylScrollFinger.end(Date.now());
    }
    if ((event.type === TouchType.Move || event.type === TouchType.Up) && (this.scrollHidden || this.cylGlassMinimized()) &&
      cylDragShowsBar(finger.windowX - this.cylPagesTouchX, finger.windowY - this.cylPagesTouchY, this.cylScrollBehavior() !== CYLTabBarMinimizeBehavior.OnScrollUp)) {
      this.cylSetScrollHidden(false);
    }
  }

  private cylSetScrollHidden(hidden: boolean): void {
    const glass = this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass;
    if (glass) {
      // [EN] Liquid Glass minimizes into a ball instead of leaving the screen (iOS 26). [CN] 液态玻璃缩小成球，而不是离开屏幕（iOS 26）。
      this.cylSetGlassCollapsed(hidden);
    }
    // [EN] So on Liquid Glass this only clears what another style left. [CN] 因此在液态玻璃上，这里只清除其他样式留下的状态。
    const leaves = hidden && !glass;
    if (this.scrollHidden === leaves) {
      return;
    }
    this.scrollHidden = leaves;
    if (this.tabBarVisibilityDidChange !== undefined) {
      this.tabBarVisibilityDidChange(!leaves);
    }
  }

  /** [EN] A new bar style starts shown and expanded, whatever scrolling did to the bar before. [CN] 新的 TabBar 样式从显示且展开的状态开始，无论此前滚动对 TabBar 做了什么。 */
  cylOnStyleChange(): void {
    this.glassCollapsed = false;
    this.cylRestoreFromScroll();
    this.cylReportBottomOverlayInset();
  }

  /**
   * [EN] The one entry of the Liquid Glass minimize morph, as the reference's setBarCollapsed: one animateTo flips
   *      glassCollapsed and every size, offset and opacity of the bar follows it. Only attributes change (no node is rebuilt),
   *      so Lottie, SVGA and Rive icons keep their views.
   * [CN] 液态玻璃缩小形变的唯一入口，与参考工程的 setBarCollapsed 相同：一个 animateTo 切换 glassCollapsed，TabBar 的尺寸、偏移与透明度
   *      都随之变化。只改变属性（不重建节点），Lottie、SVGA 与 Rive 图标保留各自的视图。
   */
  private cylSetGlassCollapsed(collapsed: boolean): void {
    if (this.glassCollapsed === collapsed) {
      return;
    }
    this.cylMorphUntil = Date.now() + CYLLiquidGlassTokens.MORPH_DURATION + 50;
    this.getUIContext().animateTo({ duration: CYLLiquidGlassTokens.MORPH_DURATION, curve: Curve.EaseInOut }, () => {
      this.glassCollapsed = collapsed;
    });
  }

  /**
   * [EN] Each slot reports where it was laid out (its own `onAreaChange`): the global x and width, by tab index (-1 for the plus button).
   *      A node of another bar with the same id can not be mixed up with these, as it can with a page-wide lookup by id. A change of
   *      direction moves every slot, so it arrives here.
   * [CN] 每个槽位通过自己的 `onAreaChange` 报告布局位置：全局 x 与宽度，按 Tab 序号保存（加号按钮为 -1）。与按 id 在整个页面查找不同，
   *      不会与其他 TabBar 中同 id 的节点混淆。排列方向改变会移动所有槽位，因此会到达这里。
   */
  private cylRecordSlotArea(tabIndex: number, area: Area): void {
    this.cylSlotAreas.set(tabIndex, [Number(area.globalPosition.x), Number(area.width)]);
    this.cylScheduleDirectionMeasure();
  }

  /**
   * [EN] Asks for one measure of the layout direction on the next tick, however many layout callbacks arrive before it (every frame of
   *      the morph, every slot). Nothing is scheduled outside Liquid Glass; while a morph runs the measure waits for it to end.
   * [CN] 请求在下一个时刻测量一次排列方向，无论之前收到多少布局回调（形变的每一帧、每个槽位）。非液态玻璃样式不安排；形变进行时等其结束。
   */
  private cylScheduleDirectionMeasure(): void {
    if (this.tabBarStyleType !== CYLTabBarStyleType.LiquidGlass || this.cylMeasurePending) {
      return;
    }
    this.cylMeasurePending = true;
    setTimeout(() => {
      this.cylMeasurePending = false;
      this.cylMeasureLayoutDirection();
    }, Math.max(0, this.cylMorphUntil - Date.now()));
  }

  /**
   * [EN] Reads the layout direction from what ArkUI drew: the first slot is right of the last slot in a right to left row (CYLGlassLensGeometry
   *      `cylIsRtlRow`). Nothing changes with fewer than two slots, minimized, during the expand morph (the selected slot is still
   *      translating) or when a slot is not laid out.
   * [CN] 从 ArkUI 实际绘制的结果读取排列方向：从右到左的行中第一个槽位在最后一个槽位的右边（CYLGlassLensGeometry 的 `cylIsRtlRow`）。
   *      少于两个槽位、已缩小、展开形变期间（选中槽位仍在平移）或槽位尚未布局时不改变。
   */
  private cylMeasureLayoutDirection(): void {
    if (this.tabBarStyleType !== CYLTabBarStyleType.LiquidGlass || this.glassCollapsed) {
      return;
    }
    if (Date.now() < this.cylMorphUntil) {
      // [EN] A morph started after this timer was set: ask again, the delay is the rest of the morph. [CN] 此定时器之后又开始了形变：重新安排，延迟为形变的剩余时间。
      this.cylScheduleDirectionMeasure();
      return;
    }
    const slots: CYLSlot[] = this.cylSlots();
    if (slots.length < 2) {
      return;
    }
    const first = this.cylSlotAreas.get(slots[0].tabIndex);
    const last = this.cylSlotAreas.get(slots[slots.length - 1].tabIndex);
    if (first === undefined || last === undefined) {
      return;
    }
    const rtl = cylIsRtlRow(first[0], first[1], last[0], last[1]);
    if (rtl !== undefined && rtl !== this.glassRtl) {
      this.glassRtl = rtl;
    }
  }

  /** [EN] The slot position of the selected tab or plus button. [CN] 选中 Tab 或加号按钮的槽位序号。 */
  private cylGlassSelectedSlot(): number {
    return Math.max(0, this.cylSlots().findIndex((slot: CYLSlot) => slot.tabIndex === this.selectedIndex));
  }

  /**
   * [EN] Slides the lens to the selected slot like liquid: it stretches along the motion at once, travels on a spring and
   *      settles back to round (iOS 26 tab bar lens).
   * [CN] 像液体一样把镜片滑到选中槽位：先沿运动方向拉伸，再以弹簧曲线移动，最后回弹成圆（iOS 26 TabBar 镜片）。
   */
  cylGlassMoveLens(): void {
    const target = this.cylGlassSelectedSlot();
    if (this.tabBarStyleType !== CYLTabBarStyleType.LiquidGlass) {
      // [EN] Not on screen: it is in its place when the glass bar comes back. [CN] 不在屏幕上：液态玻璃 TabBar 恢复时它已在正确的位置。
      this.glassLensPosition = target;
      return;
    }
    if (this.glassDragging) {
      return;
    }
    if (this.glassLensPosition < 0) {
      this.glassLensPosition = target;
      return;
    }
    const distance = Math.abs(target - this.glassLensPosition);
    if (distance < 0.01) {
      return;
    }
    const ui = this.getUIContext();
    ui.animateTo({ duration: 120, curve: Curve.EaseOut }, () => {
      this.glassLensStretch = 1 + Math.min(0.45, 0.18 * distance);
    });
    ui.animateTo({ curve: curves.interpolatingSpring(0, 1, 260, 22) }, () => {
      this.glassLensPosition = target;
    });
    setTimeout(() => {
      ui.animateTo({ curve: curves.interpolatingSpring(0, 1, 380, 14) }, () => {
        this.glassLensStretch = 1;
      });
    }, 140);
  }

  /** [EN] Lifts the lens and swells the capsule while touched (iOS 26 press). [CN] 触摸时抬起镜片并让胶囊微微膨胀（iOS 26 按压）。 */
  private cylGlassLift(lifted: boolean): void {
    this.getUIContext().animateTo({ curve: curves.interpolatingSpring(0, 1, 320, 16) }, () => {
      this.glassLensLift = lifted ? 1 : 0;
    });
  }

  /**
   * [EN] The slot under a finger at x (vp, physical, inside the capsule): in a right to left bar the point is mirrored first
   *      (CYLGlassLensGeometry.ts), so the slot is the one drawn under the finger in both directions.
   * [CN] 胶囊内 x 处（vp，物理坐标）手指下的槽位：从右到左的 TabBar 先镜像该点（CYLGlassLensGeometry.ts），因此两个方向下都是手指下所画的槽位。
   */
  private cylGlassSlotAt(x: number): number {
    return cylGlassFingerSlot(this.cylSlotWidths(), x, this.itemEdgeInsets.left, this.glassRtl);
  }

  /** [EN] The lens follows the finger, lifted, then snaps to the slot it ends on and selects it (iOS 26 drag). [CN] 镜片抬起并跟随手指，松手后吸附到所在槽位并选中（iOS 26 拖动）。 */
  private cylGlassDragUpdate(x: number): void {
    if (this.tabBarStyleType !== CYLTabBarStyleType.LiquidGlass || this.glassCollapsed || !this.glassTouchActive) {
      return;
    }
    this.glassDragging = true;
    this.glassLensPosition = this.cylGlassSlotAt(x);
  }

  /**
   * [EN] The end of a touch or pan: a lifted finger selects the tab under the lens (CYLGlassRelease.ts); a cancelled one (`cancelled`) selects nothing and the lens
   *      goes back to the selected tab.
   * [CN] 触摸或拖动结束：手指抬起时选中镜片下的 Tab（CYLGlassRelease.ts）；被取消（`cancelled`）则不选中，镜片回到已选中的 Tab。
   */
  private cylGlassDragEnd(cancelled: boolean): void {
    if (!this.glassDragging) {
      return;
    }
    this.glassDragging = false;
    this.glassTouchActive = false;
    const slot = this.cylSlots()[cylGlassReleaseSlot(this.cylSlotWidths(), this.glassLensPosition)];
    this.cylGlassLift(false);
    const target = cylGlassReleaseTab(cancelled, slot === undefined ? -1 : slot.tabIndex, this.selectedIndex, slot !== undefined && this.cylTabEnabled(slot.tabIndex), this.cylLongPressedIndex);
    if (target >= 0 && this.cylTouchOnce.take(target)) {
      this.cylTap(target);
    }
    // [EN] Always settle on the real selection (a refused or disabled tab, or the plus button, sends the lens back). [CN] 总是回到实际选中项（被拒绝的 Tab 或加号按钮会让镜片返回）。
    setTimeout(() => this.cylGlassMoveLens(), 0);
  }

  /**
   * [EN] The lens behind the selected tab: a brighter, more saturated glass pill with a bright rim, stretched along its motion
   *      and swollen while lifted; hidden when minimized (the ball is the lens then).
   * [CN] 选中 Tab 后的镜片：更亮、更饱和的玻璃胶囊，带亮色描边，沿运动方向拉伸，抬起时膨胀；缩小后隐藏（此时球即镜片）。
   */
  @Builder
  cylGlassLens() {
    Stack() {
      Row()
        // [EN] As iOS 26: a neutral, borderless lens 8 vp wider than its slot and 4 vp inside the capsule; darker glass in a
        //      light app, lighter glass in a dark one. [CN] 与 iOS 26 相同：中性无描边的镜片，比槽位宽 8 vp，距胶囊上下 4 vp；浅色 App 中偏暗，深色 App 中偏亮。
        .width(this.cylSlotWidthAt(this.glassLensPosition) + 8)
        .height(this.cylGlassRowHeight() - 8)
        .borderRadius((this.cylGlassRowHeight() - 8) / 2)
        .backgroundColor(this.cylIsDarkBar()
          ? (this.glassLensLift > 0.5 ? '#47FFFFFF' : '#33FFFFFF')
          : (this.glassLensLift > 0.5 ? '#1A000000' : '#0D000000'))
        .shadow({ radius: 8 + 10 * this.glassLensLift, color: '#1A000000', offsetY: 2 })
        .scale({
          x: this.glassLensStretch * (1 + 0.12 * this.glassLensLift),
          y: (2 - this.glassLensStretch) * (1 + 0.18 * this.glassLensLift),
        })
        .position({
          // [EN] The slot's physical left: mirrored in a right to left bar, so the lens is on the slot the row draws. [CN] 槽位的物理左边缘：从右到左的 TabBar 中经过镜像，镜片因此位于行所绘制的槽位上。
          x: this.itemEdgeInsets.left + cylGlassSlotBox(this.cylSlotWidths(), this.glassLensPosition, this.glassRtl).left - 4,
          y: 4,
        })
        .id('cyl-glass-lens')
    }
    .width('100%')
    .height('100%')
    .position({ x: 0, y: 0 })
    .opacity(this.glassCollapsed || this.glassLensPosition < 0 ? 0 : 1)
    .hitTestBehavior(HitTestMode.None)
  }

  /**
   * [EN] The capsule's light: a specular band along the top edge fading down, and a faint glow along the bottom edge, so the
   *      glass reads as a curved, refracting surface.
   * [CN] 胶囊的光：沿上边缘向下渐隐的高光带，以及下边缘的微弱反光，使玻璃呈现弯曲、折射的表面。
   */
  @Builder
  cylGlassSheen() {
    Stack()
      .width('100%')
      .height('100%')
      .borderRadius(this.cylGlassRowHeight() / 2)
      // [EN] The light is `cylanimateditem`'s (CYLLiquidGlass), the same as every tag and section card. [CN] 光来自 `cylanimateditem`（CYLLiquidGlass 的平板表面），与标签列表的分组卡片相同。
      .linearGradient({
        direction: GradientDirection.Bottom,
        colors: CYLLiquidGlassCapsuleEdge.sheen(this.cylIsDarkBar()),
      })
      // [EN] The glass rim, under the tabs. [CN] 玻璃亮边，位于 Tab 之下。
      .border({ width: CYLLiquidGlassCapsuleEdge.rimWidth(), color: CYLLiquidGlassCapsuleEdge.rim(this.cylIsDarkBar()) })
      .position({ x: 0, y: 0 })
      .hitTestBehavior(HitTestMode.None)
  }

  /**
   * [EN] Liquid Glass: how far the tab content moves down so it is centered in the capsule, as on iOS. The content is laid out
   *      for tabBarHeight from the top; the capsule is taller (61 vp), so tabs and the plus button move by the same amount and
   *      stay aligned with each other. 0 for the other styles.
   * [CN] 液态玻璃：Tab 内容下移的距离，使其在胶囊中垂直居中（与 iOS 相同）。内容按 tabBarHeight 从顶部排列，而胶囊更高（61 vp），
   *      因此 Tab 与加号按钮移动相同距离，彼此保持对齐。其他样式为 0。
   */
  private cylGlassContentDy(): number {
    if (this.tabBarStyleType !== CYLTabBarStyleType.LiquidGlass || this.glassCollapsed) {
      return 0;
    }
    return cyl_liquidGlassContentDy(this.tabBarHeight);
  }

  /** [EN] Liquid Glass, minimized into a ball. [CN] 液态玻璃，已缩小成球。 */
  private cylGlassMinimized(): boolean {
    return this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass && this.glassCollapsed;
  }

  /** [EN] The Liquid Glass capsule's height: 56 vp (or tabBarHeight if taller), 42 vp minimized. [CN] 液态玻璃胶囊高度。 */
  private cylGlassRowHeight(): number {
    return this.glassCollapsed ? CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED
      : Math.max(this.tabBarHeight, CYLLiquidGlassTokens.ROW_HEIGHT_EXPANDED);
  }

  /** [EN] The distance (vp) of the capsule, and of the ball, from the bottom of the controller. [CN] 胶囊与球到控制器底部的距离（vp）。 */
  private cylGlassBarBottom(): number {
    return Math.max(4, CYLLiquidGlassTokens.BAR_BOTTOM_MARGIN - this.glassGestureBarHeight);
  }

  /**
   * [EN] The top of the plus button's image (vp, global, like `cylBallY`) as it is drawn on the full bar: without an aligned title the image is moved by `centerYOffset` through `offset`,
   *      which `onAreaChange` leaves out too.
   * [CN] 完整 TabBar 上加号按钮图片绘制出来的顶部（vp，全局，与 `cylBallY` 相同）：标题不对齐时，图片通过 `offset` 按 `centerYOffset` 移动，而 `onAreaChange` 同样不包含它。
   */
  private cylPlusImageTop(): number {
    return this.cylPlusImageY + (this.cylPlusAlignsTitle() ? 0 : (this.plusButton?.centerYOffset ?? 0));
  }

  /** [EN] The width the slots share: the expanded capsule's, or the bar's, less the item edge insets. [CN] 各槽位共享的宽度：展开态胶囊或 TabBar 宽度减去两端留白。 */
  private cylRowWidth(): number {
    const margins = this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? 2 * CYLLiquidGlassTokens.BAR_SIDE_MARGIN : 0;
    return this.glassWidth - margins - this.itemEdgeInsets.left - this.itemEdgeInsets.right;
  }

  /** [EN] A tab title's width (vp) on one line, the wider of its two states, so selecting never moves the slots. [CN] Tab 标题单行宽度（取两种状态中较宽者，选中时槽位不移动）。 */
  private cylTabTitleWidth(index: number): number {
    const item = this.tabBarItemsAttributes[index];
    let width = 0;
    for (const title of [item?.title, item?.selectedTitle]) {
      const text = cyl_textOf(title);
      if (text.length > 0) {
        // [EN] Measured once per text: a render asks for the widths many times. [CN] 每个文字只测量一次：一次渲染会多次读取宽度。
        let measured = this.titleWidths.get(text);
        if (measured === undefined) {
          const size = this.getUIContext().getMeasureUtils().measureText({ textContent: text, fontSize: 10 });
          measured = this.getUIContext().px2vp(size);
          this.titleWidths.set(text, measured);
        }
        width = Math.max(width, measured);
      }
    }
    return width;
  }

  /** [EN] The slots' widths (CYLTabSlotWidths.ets). The slots keep them while the capsule narrows. [CN] 各槽位宽度；胶囊收窄时槽位保持此宽度。 */
  private cylSlotWidths(): number[] {
    const titles: number[] = this.cylSlots().map((slot: CYLSlot) => slot.tabIndex >= 0 ? this.cylTabTitleWidth(slot.tabIndex) : -1);
    const icons: number[] = this.cylSlots().map((slot: CYLSlot) =>
      slot.tabIndex >= 0 && !this.cylHidesIcon(slot.tabIndex) ? this.cylIconHeight(slot.tabIndex) : 0);
    return cylTabSlotWidths(titles, icons, Math.max(1, this.cylRowWidth()));
  }

  /** [EN] The width at a slot position; between two slots (a dragged lens) in proportion. [CN] 槽位位置处的宽度；两槽位之间按比例插值。 */
  private cylSlotWidthAt(position: number): number {
    return cylSlotWidthAt(this.cylSlotWidths(), position);
  }

  /** [EN] A slot's fixed width once the bar is measured; before that the slots share the row equally. [CN] TabBar 测量后槽位的固定宽度；此前各槽位等分。 */
  private cylSlotConstraint(slotTabIndex: number): ConstraintSizeOptions {
    if (this.glassWidth <= 0) {
      return { minWidth: 0, maxWidth: '100%' };
    }
    const position = this.cylSlots().findIndex((slot: CYLSlot) => slot.tabIndex === slotTabIndex);
    const width = this.cylSlotWidths()[position] ?? 0;
    return { minWidth: width, maxWidth: width };
  }

  /** [EN] Whether this is the slot the minimized ball holds. [CN] 是否为缩小后的球所容纳的槽位。 */
  private cylInBall(slotTabIndex: number): boolean {
    return this.cylGlassMinimized() && slotTabIndex === this.selectedIndex;
  }

  /**
   * [EN] The top edge, in its slot, of an icon, a cover or the plus button's image of `height` vp: `top` in the bar, and in the middle of the ball while minimized (CYLGlassLensGeometry `cylGlassBallContent`).
   * [CN] 高 `height` vp 的图标、封面图或加号按钮图片在其槽位中的上边缘：在 TabBar 中为 `top`，缩小时位于球的中央（CYLGlassLensGeometry 的 `cylGlassBallContent`）。
   */
  private cylContentTop(slotTabIndex: number, height: number, top: number): number {
    return this.cylInBall(slotTabIndex)
      ? cylGlassBallContent(height, CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED, CYLLiquidGlassTokens.COLLAPSED_CONTENT_HEIGHT).top : top;
  }

  /** [EN] The scale of the same content, around its middle: 1 in the bar. [CN] 同一内容以其中点为中心的缩放：在 TabBar 中为 1。 */
  private cylContentScale(slotTabIndex: number, height: number): ScaleOptions {
    const scale = this.cylInBall(slotTabIndex)
      ? cylGlassBallContent(height, CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED, CYLLiquidGlassTokens.COLLAPSED_CONTENT_HEIGHT).scale : 1;
    return { x: scale, y: scale, centerX: '50%', centerY: height / 2 };
  }

  /**
   * [EN] Minimized: the selected slot moves sideways from its place onto the ball, so a screen reader finds it there. What it shows moves up or down in the slot (`cylContentTop`).
   * [CN] 缩小后：选中槽位从原位横向平移到球上，读屏因此能在那里找到它。其内容在槽位内上下移动（`cylContentTop`）。
   */
  private cylGlassSlotTranslate(slotTabIndex: number): TranslateOptions {
    if (!this.cylInBall(slotTabIndex)) {
      return { x: 0, y: 0 };
    }
    const position = this.cylSlots().findIndex((slot: CYLSlot) => slot.tabIndex === slotTabIndex);
    // [EN] The slots start after the row's leading padding. [CN] 槽位从 Row 的起始内边距之后开始。
    const start = this.glassRtl ? this.itemEdgeInsets.right : this.itemEdgeInsets.left;
    return {
      x: cylGlassBallShift(this.cylSlotWidths(), position, CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED / 2 - start, this.glassRtl),
      y: 0,
    };
  }

  /** [EN] Minimized, only the selected slot shows; the others vanish at once, outside the morph. [CN] 缩小后只显示选中槽位，其他槽位立即消失。 */
  private cylGlassSlotVisible(slotTabIndex: number): boolean {
    return !this.cylGlassMinimized() || slotTabIndex === this.selectedIndex;
  }

  /** [EN] A tab change from code is an interruption too (issue #13). [CN] 代码切换 Tab 也视为意外情况。 */
  cylOnSelectedIndexChange(): void {
    // [EN] The page of the new tab is built as for a tap (`loaded`). A write of the bound selectedIndex does not ask shouldSelect, the login check or
    //      didSelect: the app decided it. [CN] 与点击一样创建新 Tab 的页面（`loaded`）。写入绑定的 selectedIndex 不会询问 shouldSelect、登录检查或
    //      didSelect：这是应用自己的决定。
    if (this.loaded.indexOf(this.selectedIndex) < 0) {
      this.loaded = this.loaded.concat([this.selectedIndex]);
    }
    this.cylGlassMoveLens();
    this.cylRestoreFromScroll();
  }

  /** [EN] setTabBarHidden(false) shows the bar, also when scrolling had hidden it. [CN] setTabBarHidden(false) 也会恢复被滚动隐藏的 TabBar。 */
  cylOnTabBarHiddenChange(): void {
    this.cylReportBottomOverlayInset();
    if (!this.tabBarHidden) {
      this.cylRestoreFromScroll();
    }
  }

  /** [EN] cyl_restoreTabBar and other interruptions: show the bar, ignore the next 600 ms of scrolling and the rest of a scroll that is running. [CN] 恢复 TabBar，忽略随后 600 毫秒的滚动，以及正在进行的滚动的剩余部分。 */
  cylRestoreFromScroll(): void {
    this.cylIgnoreScrollUntil = Date.now() + 600;
    this.cylScrolled = 0;
    this.cylScrollFinger.hold();
    this.cylSetScrollHidden(false);
  }

  cylOnSelectRequest(): void {
    const request = this.selectRequest.split('#')[0];
    if (request.length === 0) {
      return;
    }
    if (request.startsWith('id:')) {
      const identifier = request.substring(3);
      const index = this.tabBarItemsAttributes.findIndex((item: CYLTabBarItemAttributes) => item.identifier === identifier);
      if (index >= 0 && this.cylTabEnabled(index)) {
        this.cylSelect(index);
      }
    } else {
      const index = Number.parseInt(request, 10);
      if (index >= 0 && index < this.tabBarItemsAttributes.length && this.cylTabEnabled(index)) {
        this.cylSelect(index);
      }
    }
  }

  cylOnMemoryWarning(): void {
    // [EN] Through CYLDeallocBlockExecutor, as on iOS: the keyed `afterSuper` block `cyl.core.memoryWarning` does the work.
    //      `cyl_simulateMemoryWarning` and a real warning (`UIAbility.onMemoryLevel` calling it) both come here; level 2 is
    //      MEMORY_LEVEL_CRITICAL, the level the controller treats as a warning.
    // [CN] 与 iOS 相同，经由 CYLDeallocBlockExecutor：带 key 的 `afterSuper` block `cyl.core.memoryWarning` 完成工作。
    //      `cyl_simulateMemoryWarning` 与真实警告（`UIAbility.onMemoryLevel` 调用它）都经过这里；级别 2 是 MEMORY_LEVEL_CRITICAL。
    if (this.cylLifecycle === undefined) {
      this.cylUnloadOnMemoryWarning();
      return;
    }
    this.cylLifecycle.memoryLevel(2);
  }

  private cylUnloadOnMemoryWarning(): void {
    this.cylRestoreFromScroll();
    let unloaded: number[] = [];
    if (this.unloadsUnselectedViewsOnMemoryWarning) {
      unloaded = this.loaded.filter((index: number) => index !== this.selectedIndex);
      this.loaded = [this.selectedIndex];
    }
    if (this.onMemoryWarning !== undefined) {
      this.onMemoryWarning(unloaded, this.loaded.slice());
    }
  }

  /** [EN] The tap animation and the haptic of a tab button. [CN] Tab 按钮的点击动画与触感。 */
  cylTapFeedback(index: number): void {
    if (this.tapSoundEnabled) {
      cylPlayTapSound(this.getUIContext().getHostContext() as Context, this.tapSoundPath).catch(() => {});
    }
    if (this.hapticFeedbackEnabled) {
      const effects = ['haptic.clock.timer', 'haptic.effect.soft', 'haptic.effect.hard'];
      try {
        vibrator.startVibration({ type: 'preset', effectId: effects[this.hapticFeedbackStyle], count: 1 },
          { id: 0, usage: 'touch' }).catch(() => {});
      } catch (e) {
        // [EN] No vibrator or no permission. [CN] 没有振动器或没有权限。
      }
    }
    if (index < 0 || this.tapAnimationType === CYLTabButtonTapAnimationType.None || this.tabButtonAnimation !== undefined) {
      return;
    }
    const set = (values: number[], value: number): number[] => {
      const copy = values.slice();
      copy[index] = value;
      return copy;
    };
    switch (this.tapAnimationType) {
      case CYLTabButtonTapAnimationType.Scale:
        this.tapScale = set(this.tapScale, 0.6);
        animateTo({ duration: 300, curve: Curve.EaseOut }, () => { this.tapScale = set(this.tapScale, 1); });
        break;
      case CYLTabButtonTapAnimationType.ZoomIn:
        this.tapScale = set(this.tapScale, 1.4);
        animateTo({ duration: 300, curve: Curve.EaseOut }, () => { this.tapScale = set(this.tapScale, 1); });
        break;
      case CYLTabButtonTapAnimationType.Bounce:
        this.tapOffset = set(this.tapOffset, -10);
        animateTo({ duration: 400, curve: curves.springMotion(0.4, 0.4) }, () => { this.tapOffset = set(this.tapOffset, 0); });
        break;
      case CYLTabButtonTapAnimationType.Rotation:
        this.tapAngle = set(this.tapAngle, 0);
        animateTo({ duration: 400 }, () => { this.tapAngle = set(this.tapAngle, 360); });
        break;
      case CYLTabButtonTapAnimationType.Flip:
        this.tapFlip = set(this.tapFlip, 0);
        animateTo({ duration: 400 }, () => { this.tapFlip = set(this.tapFlip, 180); });
        break;
      default:
        break;
    }
  }

  private cylTapValues(property: CYLTabButtonProperty): number[] {
    switch (property) {
      case CYLTabButtonProperty.IconScale: return this.tapScale;
      case CYLTabButtonProperty.IconAngle: return this.tapAngle;
      case CYLTabButtonProperty.IconFlipY: return this.tapFlip;
      case CYLTabButtonProperty.IconFlipX: return this.tapFlipX;
      case CYLTabButtonProperty.IconOffsetY: return this.tapOffset;
      case CYLTabButtonProperty.TitleOpacity: return this.tapTitleOpacity;
      case CYLTabButtonProperty.TitleScale: return this.tapTitleScale;
      default: return this.tapBadgeScale;
    }
  }

  private cylSetTapValue(index: number, property: CYLTabButtonProperty, value: number): void {
    const copy = this.cylTapValues(property).slice();
    copy[index] = value;
    switch (property) {
      case CYLTabButtonProperty.IconScale: this.tapScale = copy; break;
      case CYLTabButtonProperty.IconAngle: this.tapAngle = copy; break;
      case CYLTabButtonProperty.IconFlipY: this.tapFlip = copy; break;
      case CYLTabButtonProperty.IconFlipX: this.tapFlipX = copy; break;
      case CYLTabButtonProperty.IconOffsetY: this.tapOffset = copy; break;
      case CYLTabButtonProperty.TitleOpacity: this.tapTitleOpacity = copy; break;
      case CYLTabButtonProperty.TitleScale: this.tapTitleScale = copy; break;
      default: this.tapBadgeScale = copy; break;
    }
  }

  /** [EN] The CYLTabButtonView of a tab, for tabButtonAnimation. [CN] Tab 的 CYLTabButtonView。 */
  cylButtonView(index: number): CYLTabButtonView {
    const neutral = (property: CYLTabButtonProperty): number =>
      property === CYLTabButtonProperty.IconScale || property === CYLTabButtonProperty.TitleOpacity ||
        property === CYLTabButtonProperty.TitleScale || property === CYLTabButtonProperty.BadgeScale ? 1 : 0;
    const ui = this.getUIContext();
    return new CYLTabButtonViewImpl(index, this.tabBarItemsAttributes[index]?.title !== undefined,
      (property: CYLTabButtonProperty): number => this.cylTapValues(property)[index] ?? neutral(property),
      (property: CYLTabButtonProperty, value: number, duration?: number, curve?: Curve): void => {
        if (duration === undefined || duration <= 0) {
          this.cylSetTapValue(index, property, value);
          return;
        }
        ui.animateTo({ duration: duration, curve: curve ?? Curve.EaseInOut }, () => this.cylSetTapValue(index, property, value));
      },
      (property: CYLTabButtonProperty, values: number[], duration: number, keyTimes?: number[]): void => {
        if (values.length === 0) {
          return;
        }
        this.cylSetTapValue(index, property, values[0]);
        const steps: KeyframeState[] = [];
        for (let i = 1; i < values.length; i++) {
          const from = keyTimes?.[i - 1] ?? (i - 1) / (values.length - 1);
          const to = keyTimes?.[i] ?? i / (values.length - 1);
          const value = values[i];
          steps.push({
            duration: Math.max(1, Math.round((to - from) * duration)),
            curve: Curve.EaseInOut,
            event: () => this.cylSetTapValue(index, property, value),
          });
        }
        if (steps.length > 0) {
          ui.keyframeAnimateTo({ iterations: 1 }, steps);
        }
      },
      (image: ResourceStr | undefined): void => {
        const copy = this.tapFrameImages.slice();
        copy[index] = image;
        this.tapFrameImages = copy;
      },
      (image?: ResourceStr): void => {
        const images = this.tapFireworkImages.slice();
        images[index] = image;
        this.tapFireworkImages = images;
        const start = this.tapFireworks.slice();
        start[index] = 0.01;
        this.tapFireworks = start;
        ui.animateTo({
          duration: 600, curve: Curve.EaseOut, onFinish: () => {
            const done = this.tapFireworks.slice();
            done[index] = 0;
            this.tapFireworks = done;
          }
        }, () => {
          const end = this.tapFireworks.slice();
          end[index] = 1;
          this.tapFireworks = end;
        });
      });
  }

  /** [EN] tabButtonAnimation on a tap: reselect, or deselect the previous tab then select this one. [CN] 点击时播放动画对象。 */
  private cylPlayTabButtonAnimation(index: number, previous: number): void {
    const animation = this.tabButtonAnimation;
    if (animation === undefined || index < 0) {
      return;
    }
    if (index === previous) {
      animation.cyl_playReselectAnimationWithTabButton(this.cylButtonView(index));
      return;
    }
    if (previous >= 0) {
      animation.cyl_toRight = index > previous;
      animation.cyl_playDeselectAnimationWithTabButton(this.cylButtonView(previous));
    }
    animation.cyl_fromLeft = previous >= 0 && previous < index;
    animation.cyl_playSelectAnimationWithTabButton(this.cylButtonView(index));
  }

  private cylLastBadgeValues: string[] = [];

  /**
   * [EN] A badge set or replaced in `badges`: tabButtonAnimation's badge-changed animation.
   * [CN] `badges` 中的角标被设置或替换时，播放动画对象的角标动画。
   */
  cylOnBadgesChange(): void {
    const values = this.badges.map((badge: CYLBadge) => `${badge?.value ?? 'none'}|${badge?.generation ?? 0}`);
    const animation = this.tabButtonAnimation;
    if (animation !== undefined) {
      values.forEach((value: string, index: number) => {
        if (this.cylLastBadgeValues[index] !== undefined && this.cylLastBadgeValues[index] !== value) {
          animation.cyl_playBadgeChangedAnimationWithTabButton(this.cylButtonView(index));
        }
      });
    }
    this.cylLastBadgeValues = values;
  }

  /** [EN] A tap on a tab button: double tap, feedback, then selection. [CN] 点击 Tab：双击检测、反馈，然后选中。 */
  cylTap(index: number): void {
    const now = Date.now();
    if (index === this.lastTapIndex && now - this.lastTapTime <= this.doubleTapInterval && this.didDoubleTap !== undefined) {
      this.lastTapIndex = -2;
      this.didDoubleTap(index, this.cylIdentifier(index));
    } else {
      this.lastTapIndex = index;
      this.lastTapTime = now;
    }
    // [EN] A tap that shouldSelect refuses, or that waits for a login, plays no feedback and no animation and reports no didSelectControl, except a refused tap on the selected
    //      tab: that is a re-tap (scroll to top), as on iOS. [CN] 被 shouldSelect 拒绝或在等待登录的点击不播放反馈与动画，也不报告 didSelectControl；但对已选中 Tab 的点击被拒绝时，与 iOS 相同，仍是一次再次点击（滚动到顶部）。
    const identifier = this.cylIdentifier(index);
    const answer = this.cylAllows(index, identifier, () => this.cylSelectFromTap(index, identifier));
    if (answer === 'allowed') {
      this.cylSelectFromTap(index, identifier);
    } else if (answer === 'refused' && index === this.selectedIndex) {
      this.cylTapFeedback(index);
      this.cylPlayTabButtonAnimation(index, index);
      this.didSelectControl?.(index, index);
    }
  }

  /**
   * [EN] What a tap does for a tab that may be selected: feedback, the button animation, the selection, then didSelectControl with the index selected
   *      before. A tap on a tab that waited for a login runs it after the login succeeded.
   * [CN] 点击一个可以选中的 Tab 所做的事：反馈、按钮动画、选中，然后以之前选中的索引调用 didSelectControl。等待登录的 Tab 在登录成功后执行同样的流程。
   */
  private cylSelectFromTap(index: number, identifier: string): void {
    this.cylTapFeedback(index);
    const previous = this.selectedIndex;
    this.cylPlayTabButtonAnimation(index, previous);
    this.cylDoSelect(index, identifier);
    if (this.didSelectControl !== undefined) {
      this.didSelectControl(index, previous);
    }
  }

  /** [EN] -cyl_selectNextTab / -cyl_selectPreviousTab (step 1 / -1), wrapping around. [CN] 选中下一个 / 上一个 Tab（循环）。 */
  cylSelectNeighbor(step: number): void {
    const count = this.tabBarItemsAttributes.length;
    if (count === 0) {
      return;
    }
    // [EN] From the plus page the step is counted from the plus button's slot (CYLSwipeNeighbor.ts).
    // [CN] 在加号页面时从加号按钮的槽位开始计算（CYLSwipeNeighbor.ts）。
    const from = cylSwipeFrom(this.selectedIndex, step, this.cylSlots().findIndex((slot: CYLSlot) => slot.tabIndex === CYLPlusButtonPageIndex));
    // [EN] A disabled tab and one that shouldSelect refuses are passed over, as on iOS: the next one in that direction is selected, or asks for its login; none when all are, and
    //      never the current tab again. [CN] 与 iOS 相同，跳过不可用的 Tab 与被 shouldSelect 拒绝的 Tab：选中该方向上的下一个（或请求其登录）；全部如此时不选中，也不会再次选中当前 Tab。
    for (let k = 1; k <= count; k++) {
      const index = (((from + step * k) % count) + count) % count;
      if (index !== this.selectedIndex && this.cylTabEnabled(index) && this.cylSelect(index) !== 'refused') {
        return;
      }
    }
  }

  /** [EN] Whether the tab is enabled (`enabled` is not false). [CN] 该 Tab 是否可用（`enabled` 不为 false）。 */
  private cylTabEnabled(index: number): boolean {
    return index >= 0 && index < this.tabBarItemsAttributes.length && this.tabBarItemsAttributes[index].enabled !== false;
  }

  /** [EN] A selection without a tap (a page swipe, a select request, the plus button's page): didSelect only, also after a login. [CN] 不经点击的选中（页面滑动、选中请求、加号按钮的页面）：只调用 didSelect，登录之后也是如此。 */
  cylSelect(index: number): CYLSelectAnswer {
    const identifier = this.cylIdentifier(index);
    const answer = this.cylAllows(index, identifier, () => this.cylDoSelect(index, identifier));
    if (answer === 'allowed') {
      this.cylDoSelect(index, identifier);
    }
    return answer;
  }

  /**
   * [EN] Whether the tab may be selected now: 'refused' by shouldSelect, 'login' when it needs one, else 'allowed'. With a login needed it presents the login and runs
   *      `afterLogin` once it succeeded.
   * [CN] 该 Tab 现在是否可以选中：被 shouldSelect 拒绝为 'refused'，需要登录为 'login'，否则为 'allowed'。需要登录时弹出登录，成功后执行 `afterLogin`。
   */
  private cylAllows(index: number, identifier: string, afterLogin: () => void): CYLSelectAnswer {
    if (this.shouldSelect !== undefined && !this.shouldSelect(index, identifier)) {
      return 'refused';
    }
    if (!this.loggedIn && this.loginRequiredTabBarItemIdentifiers.indexOf(identifier) >= 0) {
      if (this.presentLogin !== undefined) {
        this.presentLogin(index, identifier, (loggedIn: boolean) => {
          if (loggedIn) {
            if (this.loginStateDidChange !== undefined) {
              this.loginStateDidChange(true);
            }
            afterLogin();
          }
        });
      }
      return 'login';
    }
    return 'allowed';
  }

  private cylDoSelect(index: number, identifier: string): void {
    // [EN] A tab change is an interruption: the bar comes back (issue #13). [CN] 切换 Tab 视为意外情况：TabBar 恢复。
    if (index !== this.selectedIndex) {
      this.cylRestoreFromScroll();
    }
    if (this.slideTransitionDuration > 0 && index !== this.selectedIndex && index >= 0 && this.selectedIndex >= 0) {
      this.slideOffset = index > this.selectedIndex ? 100 : -100;
      animateTo({ duration: this.slideTransitionDuration, curve: Curve.EaseOut }, () => { this.slideOffset = 0; });
    }
    if (index === this.selectedIndex && index >= 0) {
      // [EN] A re-tap replays the Lottie icon (#433). [CN] 再次点击重播 Lottie 图标（#433）。
      const tokens = this.replayTokens.slice();
      tokens[index] = (tokens[index] ?? 0) + 1;
      this.replayTokens = tokens;
    }
    if (this.loaded.indexOf(index) < 0) {
      this.loaded = this.loaded.concat([index]);
    }
    const previousIndex = this.selectedIndex;
    this.selectedIndex = index;
    this.cylPlayGIFImageOnSelect(index, previousIndex);
    if (this.didSelect !== undefined) {
      this.didSelect(index, identifier);
    }
  }

  /**
   * [EN] The GIF image path of a tab (a ".gif" image URL or path, not the GIF animation keys), or undefined.
   * [CN] Tab 的 GIF 图片路径（以 ".gif" 结尾的图片 URL 或路径，不含 GIF 动画 key）；没有时为 undefined。
   */
  private cylGIFImagePath(index: number): string | undefined {
    const item = this.tabBarItemsAttributes[index];
    if (item === undefined || item.gifFilePath !== undefined) {
      return undefined;
    }
    const icon = this.cylIcon(index);
    return cylIsGIFImagePath(icon) ? icon as string : undefined;
  }

  /**
   * [EN] What a GIF tab image shows (docs/GIF-Animation.md): its first frame at rest, an animated drawable of one pass or
   *      repeating while played; undefined until it is decoded (the plain image is shown meanwhile).
   * [CN] GIF Tab 图片显示的内容：静止时为第一帧，播放时为播放一遍或重复播放的动画 Drawable；解码完成之前为 undefined（期间显示普通图片）。
   */
  private cylGIFImageSource(index: number): image.PixelMap | AnimatedDrawableDescriptor | undefined {
    const path = this.cylGIFImagePath(index);
    if (path === undefined || this.cylGIFRevision < 0) {
      return undefined;
    }
    const frames = this.cylGIFFrames.get(path);
    if (frames === undefined) {
      return undefined;
    }
    const state = this.cylGIFPlayback.stateOf(index);
    if (state === CYLGIFImageState.Resting) {
      return frames.frames[0];
    }
    // [EN] One drawable per play, so a redraw (a badge change) does not restart it. [CN] 每次播放一个 Drawable，重绘（如角标变化）不会重新开始。
    const token = this.cylGIFPlayback.tokenOf(index);
    const cached = this.cylGIFDescriptors.get(index);
    if (cached !== undefined && cached.token === token && cached.path === path) {
      return cached.descriptor;
    }
    const descriptor = new AnimatedDrawableDescriptor(frames.frames,
      { duration: frames.duration, iterations: state === CYLGIFImageState.Looping ? -1 : 1 });
    this.cylGIFDescriptors.set(index, new CYLGIFImageDescriptor(token, path, descriptor));
    return descriptor;
  }

  /** [EN] Decodes the GIF images of every tab (normal and selected). [CN] 解码所有 Tab 的 GIF 图片（普通与选中）。 */
  private cylLoadGIFImages(): void {
    this.tabBarItemsAttributes.forEach((item: CYLTabBarItemAttributes) => {
      if (item.gifFilePath !== undefined) {
        return;
      }
      const paths: (Object | undefined)[] = [item.imageURL, item.selectedImageURL, item.image, item.selectedImage,
        item.darkImage, item.darkSelectedImage];
      paths.forEach((path: Object | undefined) => {
        if (cylIsGIFImagePath(path)) {
          this.cylLoadGIFImage(path as string);
        }
      });
    });
  }

  private async cylLoadGIFImage(path: string): Promise<void> {
    if (this.cylGIFFrames.has(path) || this.cylGIFLoading.has(path)) {
      return;
    }
    this.cylGIFLoading.add(path);
    try {
      const bytes = await cylReadImageBytes(getContext(this), path);
      const source = image.createImageSource(bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength));
      let frames: image.PixelMap[] = [];
      let delays: number[] = [];
      try {
        frames = await source.createPixelMapList();
        try {
          delays = await source.getDelayTimeList();
        } catch (error) {
          // [EN] No delays: 100 ms a frame. [CN] 没有延时：每帧 100 毫秒。
        }
      } finally {
        // [EN] Also when the frames cannot be decoded (a corrupt file). [CN] 无法解码帧时（文件损坏）同样释放。
        await source.release();
      }
      if (frames.length > 0) {
        this.cylGIFFrames.set(path, new CYLGIFImageFrames(frames, cylGIFDuration(delays)));
        this.cylGIFRevision++;
      }
    } catch (error) {
      // [EN] Not decoded: the plain image stays (it animates as before). [CN] 无法解码：保留普通图片（与之前一样播放）。
      console.warn(`CYLTabBarController: the GIF image ${path} could not be decoded: ${(error as Error).message}`);
    } finally {
      this.cylGIFLoading.delete(path);
    }
  }

  /**
   * [EN] A tab was selected or tapped again: its GIF image plays (once, or repeating while looping), the previous tab's rests.
   * [CN] Tab 被选中或再次点击：播放其 GIF 图片（一次，循环开启时重复），上一个 Tab 的 GIF 回到静止。
   */
  private cylPlayGIFImageOnSelect(index: number, previousIndex: number): void {
    if (previousIndex !== index && previousIndex >= 0 && this.cylGIFPlayback.stateOf(previousIndex) !== CYLGIFImageState.Resting) {
      this.cylGIFPlayback.stop(previousIndex);
    }
    this.cylLoadGIFImages();
    const path = this.cylGIFImagePath(index);
    const frames = path === undefined ? undefined : this.cylGIFFrames.get(path);
    if (frames === undefined) {
      this.cylGIFRevision++;
      return;
    }
    const token = this.cylGIFPlayback.play(index);
    this.cylGIFRevision++;
    if (!this.cylGIFPlayback.loops) {
      setTimeout(() => {
        if (this.cylGIFPlayback.finish(index, token)) {
          this.cylGIFRevision++;
        }
      }, frames.duration);
    }
  }

  /** [EN] tabBarItemAnimationLoops changed: GIF images follow it. [CN] tabBarItemAnimationLoops 变化：GIF 图片随之变化。 */
  cylOnLoopsChange(): void {
    this.cylGIFPlayback.setLoops(this.tabBarItemAnimationLoops, this.selectedIndex, this.tabBarItemsAttributes.length);
    this.cylGIFRevision++;
  }

  /** [EN] The icon of a tab: GIF, then URL, then the images. [CN] Tab 图标：GIF 优先，其次网络图片，最后本地图片。 */
  cylIcon(index: number): ResourceStr | undefined {
    const item = this.tabBarItemsAttributes[index];
    if (item.gifFilePath !== undefined) {
      // [EN] A local file without its options ("gif/a.gif?tint=title" is gif/a.gif). [CN] 本地文件去掉选项（"gif/a.gif?tint=title" 即 gif/a.gif）。
      return item.gifFilePath.startsWith('http') ? item.gifFilePath : $rawfile(cylRiveFileAndOptions(item.gifFilePath)[0]);
    }
    const selected = this.selectedIndex === index;
    if (item.imageURL !== undefined) {
      return selected ? (item.selectedImageURL ?? item.imageURL) : item.imageURL;
    }
    return cylPickTabImage(this.cylIsDarkBar(), selected, item.image, item.selectedImage, item.darkImage, item.darkSelectedImage);
  }

  /**
   * [EN] The accessibility label of a tab: its title (the shown one) and its badge, e.g. "Messages, 99+ new messages".
   * [CN] Tab 的无障碍标签：标题与角标。
   */
  cylAccessibilityLabel(index: number): string {
    const item = this.tabBarItemsAttributes[index];
    const title = cyl_textOf(this.selectedIndex === index ? (item.selectedTitle ?? item.title) : item.title);
    const label = title.length > 0 ? title : (item.identifier ?? `${index + 1}`);
    const badge = badgeAccessibilityText(this.badges[index]);
    return badge.length > 0 ? CYLLocalizedString('%@, %@', label, badge) : label;
  }

  /** [EN] The accessibility description: role, position and the selected state. [CN] 无障碍描述：角色、位置与选中状态。 */
  cylAccessibilityDescription(index: number): string {
    const position = CYLLocalizedString('Tab, %1$@ of %2$@', index + 1, this.tabBarItemsAttributes.length);
    const state = this.selectedIndex === index ? CYLLocalizedString('%@, %@', position, CYLLocalizedString('选中')) : position;
    // [EN] A disabled tab says so (`CYLFlatDesignTabBarItem.enabled`). [CN] 不可用的 Tab 会读出「不可用」。
    return this.tabBarItemsAttributes[index].enabled === false ? CYLLocalizedString('%@, %@', state, CYLLocalizedString('Dimmed')) : state;
  }

  /**
   * [EN] `layoutCentered` with a title and no image: the icon square is left out, so the title sits in the middle.
   * [CN] `layoutCentered` 且有标题无图片时省略图标方框，使标题居中。
   */
  cylHidesIcon(index: number): boolean {
    const item = this.tabBarItemsAttributes[index];
    return item.layoutCentered === true && item.title !== undefined && item.image === undefined
      && item.lottieFilePath === undefined && item.imageURL === undefined && item.gifFilePath === undefined
      && this.cylSVGAPath(index) === undefined;
  }

  /** [EN] The plus button's label: its title or "Plus button", and its badge. [CN] 加号按钮的标签。 */
  cylPlusAccessibilityLabel(): string {
    const title = cyl_textOf(this.plusButton?.title);
    const label = title.length > 0 ? title : CYLLocalizedString('加号按钮');
    const badge = badgeAccessibilityText(this.plusButtonBadge);
    return badge.length > 0 ? CYLLocalizedString('%@, %@', label, badge) : label;
  }

  /** [EN] The height of a tab's icon (a Lottie size or the image size). [CN] Tab 图标高度。 */
  cylIconHeight(index: number): number {
    const item = this.tabBarItemsAttributes[index];
    const lottie = item.lottieFilePath !== undefined && item.gifFilePath === undefined && item.imageURL === undefined;
    if (lottie) {
      return item.lottieSize ?? this.imageSize;
    }
    if (this.cylRivePath(index) !== undefined) {
      return item.riveSize ?? this.imageSize;
    }
    // [EN] SVGA icons have their own size (issue list #11). [CN] SVGA 图标有自己的尺寸（问题 #11）。
    return this.cylSVGAPath(index) !== undefined ? (item.svgaSize ?? this.imageSize) : this.imageSize;
  }

  cylIdentifier(index: number): string {
    if (index === CYLPlusButtonPageIndex) {
      return this.plusButton?.identifier ?? 'plus';
    }
    const item = this.tabBarItemsAttributes[index];
    return item?.identifier ?? `${index}`;
  }

  cylSlots(): CYLSlot[] {
    const slots: CYLSlot[] = this.tabBarItemsAttributes.map((item: CYLTabBarItemAttributes, i: number) => new CYLSlot(i, `tab-${i}`));
    if (this.plusButton !== undefined) {
      const at = this.plusButton.index ?? Math.floor(slots.length / 2);
      slots.splice(Math.max(0, Math.min(at, slots.length)), 0, new CYLSlot(-1, 'plus'));
    }
    return slots;
  }

  cylPages(): number[] {
    const pages: number[] = this.tabBarItemsAttributes.map((item: CYLTabBarItemAttributes, i: number) => i);
    if (this.plusButton?.selectable) {
      pages.push(CYLPlusButtonPageIndex);
    }
    return pages;
  }

  /**
   * [EN] FIX: issue #415. The tabs whose SVGA file failed to load: they show their image. [CN] SVGA 文件加载失败的 Tab：它们显示图片。
   */
  @State cylSVGAFailures: number[] = [];

  /**
   * [EN] FIX: issue #415. The SVGA file of a tab (URL first, the dark variant in dark mode), or undefined when it has none,
   *      when GIF or image URL attributes win (as for Lottie), or when it failed to load.
   * [CN] FIX: issue #415。Tab 的 SVGA 文件（先取 URL，深色模式取深色版本）；没有、被 GIF 或图片 URL 属性覆盖（与 Lottie 相同）或加载失败时为 undefined。
   */
  private cylSVGAPath(index: number): string | undefined {
    const item = this.tabBarItemsAttributes[index];
    if (item.gifFilePath !== undefined || item.imageURL !== undefined || this.cylSVGAFailures.includes(index)) {
      return undefined;
    }
    const dark = this.cylIsDarkBar();
    const darkPath = dark ? (item.svgaDarkURL ?? item.svgaDarkFilePath) : undefined;
    return darkPath ?? item.svgaURL ?? item.svgaFilePath;
  }

  /**
   * [EN] The tabs whose Rive file failed to load: they show their image. [CN] Rive 文件加载失败的 Tab：它们显示图片。
   */
  @State cylRiveFailures: number[] = [];

  /**
   * [EN] The Rive file of a tab (the dark variant in dark mode), or undefined when it has none, when Lottie, GIF or image
   *      URL attributes win, or when it failed to load.
   * [CN] Tab 的 Rive 文件（深色模式取深色版本）；没有、被 Lottie、GIF 或图片 URL 属性覆盖或加载失败时为 undefined。
   */
  private cylRivePath(index: number): string | undefined {
    const item = this.tabBarItemsAttributes[index];
    // [EN] No Rive view where @ohos/rive cannot run: the image shows. [CN] @ohos/rive 无法运行时不创建 Rive 视图：显示图片。
    if (item.lottieFilePath !== undefined || item.gifFilePath !== undefined || item.imageURL !== undefined
      || this.cylRiveFailures.includes(index) || !cylRiveIsSupported()) {
      return undefined;
    }
    const dark = this.cylIsDarkBar();
    return (dark ? item.riveDarkFilePath : undefined) ?? item.riveFilePath;
  }

  /** [EN] Fireworks of tabButtonAnimation: 8 particles that burst out and fade. [CN] 烟花：8 个粒子向外散开并淡出。 */
  @Builder
  cylFireworks(index: number) {
    Stack() {
      ForEach([0, 1, 2, 3, 4, 5, 6, 7], (particle: number) => {
        if (this.tapFireworkImages[index] !== undefined) {
          Image(this.tapFireworkImages[index])
            .draggable(false)
            .width(6)
            .height(6)
            .translate({
              x: Math.cos(particle * Math.PI / 4) * 22 * (this.tapFireworks[index] ?? 0),
              y: Math.sin(particle * Math.PI / 4) * 22 * (this.tapFireworks[index] ?? 0),
            })
            .opacity(1 - (this.tapFireworks[index] ?? 0))
        } else {
          Circle()
            .width(4)
            .height(4)
            .fill(this.cylBarTintColor())
            .translate({
              x: Math.cos(particle * Math.PI / 4) * 22 * (this.tapFireworks[index] ?? 0),
              y: Math.sin(particle * Math.PI / 4) * 22 * (this.tapFireworks[index] ?? 0),
            })
            .opacity(1 - (this.tapFireworks[index] ?? 0))
        }
      }, (particle: number) => `${particle}`)
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.Transparent)
    .accessibilityLevel('no-hide-descendants')
  }

  /** [EN] The animation file of a tab (Lottie, Rive or SVGA), or undefined. [CN] Tab 的动画文件（Lottie、Rive 或 SVGA），没有时为 undefined。 */
  private cylSkinStyle(): string {
    return this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? '' : this.userInterfaceStyle;
  }

  /**
   * [EN] The selected tint of the bar: `tintColor` when the app sets one, else the library default of the bar style and color mode (`cylDefaultTintColors`).
   * [CN] TabBar 的选中着色：App 设置了 `tintColor` 时取它，否则取该 TabBar 样式与颜色模式的库默认色（`cylDefaultTintColors`）。
   */
  private cylBarTintColor(): ResourceColor {
    return this.tintColor !== '' ? this.tintColor : cylDefaultTintColors(this.tabBarStyleType, this.cylIsDarkBar()).selected;
  }

  /**
   * [EN] The unselected tint of the bar: `unselectedColor` when the app sets one, else the library default of the bar style and color mode.
   * [CN] TabBar 的未选中着色：App 设置了 `unselectedColor` 时取它，否则取该 TabBar 样式与颜色模式的库默认色。
   */
  private cylBarUnselectedColor(): ResourceColor {
    return this.unselectedColor !== '' ? this.unselectedColor : cylDefaultTintColors(this.tabBarStyleType, this.cylIsDarkBar()).unselected;
  }

  /**
   * [EN] Whether the bar is dark: the skin style first, else the color mode the host set (`cyl_updateColorMode`, always wins), else the system dark / light
   *      mode (the same resolver as cylanimateditem, `CYLLiquidGlass.resolveDark`), so a host that never sets a mode gets a dark bar in a dark system.
   * [CN] TabBar 是否为深色：先看皮肤样式，再看宿主设置的颜色模式（`cyl_updateColorMode`，始终优先），否则取系统深浅色
   *      （与 cylanimateditem 相同的解析器 `CYLLiquidGlass.resolveDark`），因此从不设置模式的宿主在深色系统中得到深色 TabBar。
   */
  private cylIsDarkBar(): boolean {
    // [EN] Like iOS, a skin's style has no effect on Liquid Glass: the app's color mode decides. [CN] 与 iOS 相同，皮肤的样式对液态玻璃不生效，由 App 颜色模式决定。
    const style = this.cylSkinStyle();
    if (style === 'dark') {
      return true;
    }
    if (style === 'light') {
      return false;
    }
    return CYLLiquidGlass.resolveDark(this.colorMode, this.cylHostColorMode >= 0 ? this.cylHostColorMode : this.cylSystemColorMode);
  }

  private cylCoverImage(index: number): ResourceStr | undefined {
    return (this.cylIsDarkBar() ? this.tabCoverDarkImages[index] : undefined) ?? this.tabCoverImages[index];
  }

  cylTabAnimationPath(index: number): string | undefined {
    const item = this.tabBarItemsAttributes[index];
    if (item.lottieFilePath !== undefined && item.gifFilePath === undefined && item.imageURL === undefined) {
      return this.cylIsDarkBar() && item.lottieDarkFilePath !== undefined ? item.lottieDarkFilePath : item.lottieFilePath;
    }
    return this.cylRivePath(index) ?? this.cylSVGAPath(index);
  }

  /**
   * [EN] A tab's `tint` or `darkTint` option in the query of `path` (`CYLTabBarAnimationOptionTint` / `CYLTabBarAnimationOptionDarkTint`),
   *      as written; '' for none. The component resolves it (`CYLAnimatedItemView.animationTint` / `animationDarkTint`).
   * [CN] `path` 查询参数中 Tab 的 `tint` 或 `darkTint` 选项（`CYLTabBarAnimationOptionTint` / `CYLTabBarAnimationOptionDarkTint`），原样返回；没有时为 ''。
   *      由组件解析（`CYLAnimatedItemView.animationTint` / `animationDarkTint`）。
   */
  cylTabTintOption(path: string | undefined, key: string): string {
    if (path === undefined) {
      return '';
    }
    return (cylRiveFileAndOptions(path)[1][key] ?? '').trim();
  }

  /**
   * [EN] The `animationRenderingMode` a tab gives its animated item (tint spec v2, section 6, changed by the owner on 2026-11-27 as iOS and Android):
   *      always 'automatic': a tab URL with no `tint` and no `renderingMode` option tints a ONE-colour Lottie / GIF with the tab color and keeps every
   *      other file's colors; a `tint` or `renderingMode=` option of the URL decides as for every animation. (It was 'alwaysOriginal' without options.)
   * [CN] Tab 交给其动效条目的 `animationRenderingMode`（着色规范 v2 第 6 节，负责人于 2026-11-27 修改，与 iOS、Android 一致）：始终为 'automatic'：没有 `tint`
   *      也没有 `renderingMode` 选项的 Tab URL 以 Tab 颜色给「单色」Lottie / GIF 着色，其他文件保持自身颜色；URL 的 `tint` 或 `renderingMode=` 选项与其他动画一样决定。
   *      （之前没有选项时为 'alwaysOriginal'。）
   */
  cylTabRenderingMode(path: string | undefined): string {
    return CYL_RENDERING_MODE_AUTOMATIC;
  }

  /**
   * [EN] The tab's icon color while unselected: the item's `iconColor`, then the controller's, then the title color. The animated item
   *      takes it as `iconColor`. [CN] Tab 未选中时的图标颜色：先 Tab 的 `iconColor`，再控制器的，最后标题颜色。动效条目以此作为 `iconColor`。
   */
  cylTabNormalIconColor(index: number): ResourceColor {
    const item = this.tabBarItemsAttributes[index];
    return item.iconColor ?? this.iconColor ?? item.titleColor ?? this.cylBarUnselectedColor();
  }

  /**
   * [EN] The tab's icon color while selected: the item's `selectedIconColor`, then the controller's, then the selected title color. The
   *      animated item takes it as `selectedIconColor`. [CN] Tab 选中时的图标颜色：先 Tab 的 `selectedIconColor`，再控制器的，最后选中标题颜色。
   *      动效条目以此作为 `selectedIconColor`。
   */
  cylTabSelectedIconColor(index: number): ResourceColor {
    const item = this.tabBarItemsAttributes[index];
    return item.selectedIconColor ?? this.selectedIconColor ?? item.selectedTitleColor ?? this.cylBarTintColor();
  }

  /**
   * [EN] The icon colors the animated item gets as `iconColor` / `selectedIconColor`: the tab's title-based ones when its animation path has
   *      a `tint` option, '' otherwise (an untinted item keeps its static image's own colors). [CN] 动效条目的 `iconColor` / `selectedIconColor`：
   *      动画路径有 `tint` 选项时为 Tab 基于标题的颜色，否则为 ''（未着色的条目保持静态图片自身颜色）。
   */
  cylTabItemIconColor(index: number, selected: boolean): ResourceColor {
    if (this.cylTabTintOption(this.cylTabAnimationPath(index), CYLTabBarAnimationOptionTint) === '') {
      return '';
    }
    return selected ? this.cylTabSelectedIconColor(index) : this.cylTabNormalIconColor(index);
  }

  /**
   * [EN] The detected kind of a GIF tab file (`CYL_COLOR_COUNT_ONE`, `..._MULTI`, `..._UNKNOWN`), detected once per file in the background; unknown until the
   *      result arrives (the GIF keeps its colors meanwhile), then the bar re-renders. [CN] GIF Tab 文件的检测结果，每个文件在后台检测一次；结果到达前为 unknown
   *      （此时 GIF 保持自身颜色），之后 TabBar 重新渲染。
   */
  private cylGifColorKindOf(path: string | undefined): string {
    if (path === undefined || path === '' || this.cylGifColorKindRevision < 0) {
      return CYL_COLOR_COUNT_UNKNOWN;
    }
    const file: string = path.split('#')[0].split('?')[0];
    const known: string | undefined = this.cylGifColorKinds.get(file);
    if (known !== undefined) {
      return known;
    }
    this.cylGifColorKinds.set(file, CYL_COLOR_COUNT_UNKNOWN);
    cylAnimatedItemDetectColorKind(CYLAnimatedItemSource.parse(path), this.getUIContext().getHostContext()).then((kind: string) => {
      this.cylGifColorKinds.set(file, kind);
      this.cylGifColorKindRevision++;
    });
    return CYL_COLOR_COUNT_UNKNOWN;
  }

  /**
   * [EN] The color filter of a GIF tab icon with the `tint` option (`gifFilePath` "gif/a.gif?tint=title"): RGB = the tint,
   *      alpha = the GIF's alpha times the tint's, the same as the SRC_IN tint layer of the other engines
   *      (`CYLAnimatedItemView.animationTint`), resolved by the same `cylAnimatedItemResolveTint`, since a GIF is drawn as an Image, not an engine view. The identity
   *      matrix without a tint (or with a color that is not "#RRGGBB" / "#AARRGGBB"): the GIF keeps its own colors.
   * [CN] 带 `tint` 选项的 GIF Tab 图标（`gifFilePath` "gif/a.gif?tint=title"）的颜色滤镜：RGB = 着色，alpha = GIF 的 alpha 乘以着色的 alpha，
   *      与其他引擎的 SRC_IN 着色层（`CYLAnimatedItemView.animationTint`）相同，由同一个 `cylAnimatedItemResolveTint` 解析，因为 GIF 由 Image 绘制而不是引擎视图。没有着色（或颜色
   *      不是 "#RRGGBB" / "#AARRGGBB"）时为单位矩阵：GIF 保持自身颜色。
   */
  cylGifColorFilter(index: number): ColorFilter {
    // [EN] A GIF is an Image, not an animated item: the component's resolver, with the same inputs the item gets. [CN] GIF 是 Image 而不是
    //      动效条目：使用组件的解析函数，输入与条目相同。
    const path = this.tabBarItemsAttributes[index].gifFilePath;
    const input = new CYLAnimatedItemTintInput();
    input.optionTint = this.cylTabTintOption(path, CYLTabBarAnimationOptionTint);
    input.optionDarkTint = this.cylTabTintOption(path, CYLTabBarAnimationOptionDarkTint);
    input.selected = this.selectedIndex === index;
    input.dark = this.cylIsDarkBar();
    input.hasSelectedIconColor = true;
    // [EN] No option: automatic (owner decision 2026-11-27), so a ONE-colour GIF follows the tab color: the file's kind is detected like the item's.
    // [CN] 没有选项：automatic（负责人决定，2026-11-27），因此「单色」GIF 跟随 Tab 颜色：文件类型的检测与条目相同。
    input.renderingMode = cylAnimatedItemEffectiveRenderingMode(this.cylTabRenderingMode(path), this.cylTabTintOption(path, 'renderingMode'), '');
    input.colorKind = this.cylGifColorKindOf(path);
    const result: CYLAnimatedItemTintResult = cylAnimatedItemResolveTint(input);
    if (result.kind === 'icon') {
      return cylTintColorFilter(this.selectedIndex === index ? this.cylTabSelectedIconColor(index) : this.cylTabNormalIconColor(index));
    }
    return cylTintColorFilter(result.color);
  }

  /**
   * [EN] The color filter of tab `index`'s icon Image: a GIF's `tint` option (`cylGifColorFilter`); for a static icon the
   *      tab's icon color for its state (the item's `iconColor` / `selectedIconColor`, then the controller's), as Android
   *      tints an icon only when an icon color is set ("automatic", #787); none set: the image keeps its own colors.
   * [CN] Tab `index` 图标 Image 的颜色滤镜：GIF 用其 `tint` 选项（`cylGifColorFilter`）；静态图标用 Tab 当前状态的图标颜色（先 Tab 的
   *      `iconColor` / `selectedIconColor`，再控制器的），与 Android 一致，只有设置了图标颜色才着色（"automatic"，#787）；都未设置时保持原图颜色。
   */
  cylIconColorFilter(index: number): ColorFilter {
    const item = this.tabBarItemsAttributes[index];
    if (item.gifFilePath !== undefined) {
      return this.cylGifColorFilter(index);
    }
    return cylTintColorFilter(this.cylStaticTintOf(index));
  }

  /** [EN] The tint of a static tab icon for its state ('' none). [CN] 静态 Tab 图标在其状态下的着色（'' 为无）。 */
  private cylStaticTintOf(index: number): ResourceColor {
    const item = this.tabBarItemsAttributes[index];
    const selected = this.selectedIndex === index;
    const explicit = selected ? (item.selectedIconColor ?? this.selectedIconColor) : (item.iconColor ?? this.iconColor);
    const fallback = selected ? this.cylBarTintColor() : this.cylBarUnselectedColor();
    // [EN] FlatDesign (owner decision D2, 2026-11-27): an unselected icon without an icon color takes the unselected tint, as iOS flat and Android.
    // [CN] 扁平样式（负责人决定 D2，2026-11-27）：没有图标颜色的未选中图标取未选中着色，与 iOS 扁平样式、Android 一致。
    const flatUnselected: boolean = !selected && this.tabBarStyleType === CYLTabBarStyleType.FlatDesign;
    return cylStaticIconTintColor(item.iconRenderingMode ?? this.iconRenderingMode, explicit, fallback, flatUnselected);
  }

  /**
   * [EN] The fill color of a tab icon Image (Image.fillColor): the static icon's tint, so an SVG whose shapes use fill attributes is tinted
   *      too (colorFilter alone left it untouched); undefined (no fill color) for a GIF and for an untinted icon, which keep their colors.
   * [CN] Tab 图标 Image 的填充色（Image.fillColor）：静态图标的着色，使用 fill 属性的 SVG 也被着色（只用 colorFilter 时不着色）；
   *      GIF 与未着色的图标为 undefined（不设置），保持原色。
   */
  cylIconFillColor(index: number): ResourceColor | undefined {
    if (this.tabBarItemsAttributes[index].gifFilePath !== undefined) {
      return undefined;
    }
    return cylIconFillColorOf(this.cylStaticTintOf(index));
  }

  cylTabAnimationSize(index: number): number {
    const item = this.tabBarItemsAttributes[index];
    if (item.lottieFilePath !== undefined && item.gifFilePath === undefined && item.imageURL === undefined) {
      return item.lottieSize ?? this.imageSize;
    }
    if (this.cylRivePath(index) !== undefined) {
      return item.riveSize ?? this.imageSize;
    }
    return item.svgaSize ?? this.imageSize;
  }

  /**
   * [EN] A Lottie tab (the first branch of `cylTabEngine`): played by cylanimateditem_lottie through the component.
   * [CN] Lottie Tab（`cylTabEngine` 的第一个分支）：由 cylanimateditem_lottie 经组件播放。
   */
  cylTabIsLottie(index: number): boolean {
    const item = this.tabBarItemsAttributes[index];
    return item.lottieFilePath !== undefined && item.gifFilePath === undefined && item.imageURL === undefined;
  }

  /**
   * [EN] A tab played by an engine of the component (Lottie, or SVGA: the third branch of `cylTabEngine`).
   * [CN] 由组件引擎播放的 Tab（Lottie，或 SVGA：`cylTabEngine` 的第三个分支）。
   */
  cylTabUsesEngine(index: number): boolean {
    return this.cylTabIsLottie(index) || (this.cylRivePath(index) === undefined && this.cylSVGAPath(index) !== undefined);
  }

  /** [EN] The engine view CYLAnimatedItemView shows for a tab. [CN] CYLAnimatedItemView 为 Tab 显示的引擎视图。 */
  @Builder
  cylTabEngine(index: number, context: CYLAnimatedItemAnimationContext) {
    if (this.tabBarItemsAttributes[index].lottieFilePath !== undefined
      && this.tabBarItemsAttributes[index].gifFilePath === undefined
      && this.tabBarItemsAttributes[index].imageURL === undefined) {
      CYLLottieIcon({
        path: cylRiveFileAndOptions(this.cylTabAnimationPath(index) ?? '')[0],
        iconSize: this.cylTabAnimationSize(index),
        speed: context.speed,
        selected: this.selectedIndex === index,
        replayToken: context.restartToken,
        loops: context.loops,
        registerReplay: (replay: () => void) => context.setRestartHandler(replay),
        onLoaded: () => context.onLoaded(),
        onEnded: () => context.onEnded(),
        onLoadError: (_message: string) => context.onFailed(),
      })
    } else if (this.cylRivePath(index) !== undefined) {
      CYLRiveIcon({
        path: this.cylRivePath(index),
        iconSize: this.cylTabAnimationSize(index),
        selected: this.selectedIndex === index,
        replayToken: context.restartToken,
        loops: context.loops,
        registerReplay: (replay: () => void) => context.setRestartHandler(replay),
        onLoaded: () => context.onLoaded(),
        onEnded: () => context.onEnded(),
        onLoadError: (_message: string) => {
          context.onFailed();
          this.cylRiveFailures = this.cylRiveFailures.concat([index]);
        },
      })
    } else if (this.cylSVGAPath(index) !== undefined) {
      CYLSVGAView({
        // [EN] The file without its options: "svga/a.svga?tint=title" failed to load, and the tab fell back to its untinted
        //      image. [CN] 不带选项的文件："svga/a.svga?tint=title" 加载失败，Tab 退回未着色的图片。
        path: cylRiveFileAndOptions(this.cylSVGAPath(index) ?? '')[0],
        iconSize: this.cylTabAnimationSize(index),
        selected: this.selectedIndex === index,
        replayToken: context.restartToken,
        loops: context.loops,
        registerReplay: (replay: () => void) => context.setRestartHandler(replay),
        onLoaded: () => context.onLoaded(),
        onEnded: () => context.onEnded(),
        onLoadError: (_message: string) => {
          context.onFailed();
          this.cylSVGAFailures = this.cylSVGAFailures.concat([index]);
        },
      })
    }
  }

  /**
   * [EN] The picture of a static or GIF tab icon. A tinted static icon is drawn as it is, and the tint is painted over its alpha (source
   *      in), as CYLAnimatedItemView does: fill, stroke and bitmap icons all take the color and their transparent parts stay transparent.
   *      Image.fillColor is not used: it filled the fill="none" inside of an outline SVG, and `fillColor(undefined)` painted untinted
   *      SVGs with the theme foreground color. A GIF keeps its color filter.
   * [CN] 静态或 GIF Tab 图标的画面。需要着色的静态图标按原样绘制，再把颜色绘制在其透明度之上（source in），与 CYLAnimatedItemView 一致：
   *      填充、线条与位图图标都能着色，透明部分保持透明。不使用 Image.fillColor：它会填实线条 SVG 的 fill="none" 内部，而
   *      `fillColor(undefined)` 会用主题前景色绘制未着色的 SVG。GIF 继续使用颜色滤镜。
   */
  @Builder
  cylTabIconImage(index: number) {
    if (this.cylIconFillColor(index) === undefined) {
      // [EN] ArkUI lets an image be dragged by default, here and in every image of the bar: a long press on it would then lift the image, and the tab would get no click and no drag of the lens.
      // [CN] ArkUI 默认允许拖动图片，此处与 TabBar 的所有图片都是如此：长按图片会将其提起，Tab 就收不到点击，也收不到镜片的拖动。
      Image(this.tapFrameImages[index] ?? this.cylGIFImageSource(index) ?? this.cylIcon(index))
        .draggable(false)
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Contain)
        // [EN] A GIF's `tint` option (identity otherwise). [CN] GIF 的 `tint` 选项（否则为单位矩阵）。
        .colorFilter(this.cylIconColorFilter(index))
    } else {
      Stack() {
        Image(this.tapFrameImages[index] ?? this.cylGIFImageSource(index) ?? this.cylIcon(index))
          .draggable(false)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Contain)
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.cylIconFillColor(index)!)
          .blendMode(BlendMode.SRC_IN)
      }
      .width('100%')
      .height('100%')
      .blendMode(BlendMode.SRC_OVER, BlendApplyType.OFFSCREEN)
    }
  }

  @Builder
  cylTab(index: number) {
    Column() {
      if (this.tabCoverImages[index] !== undefined) {
        Image(this.cylCoverImage(index))
          .draggable(false)
          .height(this.tabBarHeight - 4)
          .margin({ top: this.cylContentTop(index, this.tabBarHeight - 4, 2) })
          .scale(this.cylContentScale(index, this.tabBarHeight - 4))
          .objectFit(ImageFit.Contain)
          .id(`cyl-cover-${this.cylIdentifier(index)}`)
      } else {
      Stack() {
        if (this.cylTabAnimationPath(index) !== undefined) {
          // [EN] The animated icon is CYLAnimatedItemView (docs/Animated-Item.md, TODO 5): the static image (else the
          //      placeholder) until the engine view reports it is drawn, and again when it fails.
          // [CN] 动效图标由 CYLAnimatedItemView 绘制（docs/Animated-Item.md，TODO 5）：引擎视图报告绘制完成之前，以及失败之后，显示静态图片（没有时为占位图）。
          if (this.cylTabUsesEngine(index)) {
            // [EN] A Lottie or SVGA tab: the component's own engine view (no animationBuilder), with the same playback.
            // [CN] Lottie 或 SVGA Tab：组件自身的引擎视图（不传 animationBuilder），播放设置相同。
            CYLAnimatedItemView({
              userInterfaceStyle: this.cylSkinStyle(),
              isBare: true,
              // [EN] The tab bar colors its own icons. [CN] TabBar 自行为图标着色。
              tintsStaticImageAutomatically: false,
              image: this.cylIcon(index) ?? '',
              animationUrl: this.cylTabAnimationPath(index),
              iconSize: this.cylTabAnimationSize(index),
              isItemSelected: this.selectedIndex === index,
              animationTint: this.cylTabTintOption(this.cylTabAnimationPath(index), CYLTabBarAnimationOptionTint),
              animationDarkTint: this.cylTabTintOption(this.cylTabAnimationPath(index), CYLTabBarAnimationOptionDarkTint),
              iconColor: this.cylTabItemIconColor(index, false),
              selectedIconColor: this.cylTabItemIconColor(index, true),
              animationRenderingMode: this.cylTabRenderingMode(this.cylTabAnimationPath(index)),
              animationSpeed: this.tabBarItemAnimationSpeed,
              animationLoops: this.tabBarItemAnimationLoops,
              animationRestartToken: this.replayTokens[index] ?? 0,
            })
          } else {
          CYLAnimatedItemView({
            userInterfaceStyle: this.cylSkinStyle(),
            isBare: true,
            // [EN] The tab bar colors its own icons. [CN] TabBar 自行为图标着色。
            tintsStaticImageAutomatically: false,
            image: this.cylIcon(index) ?? '',
            animationUrl: this.cylTabAnimationPath(index),
            iconSize: this.cylTabAnimationSize(index),
            isItemSelected: this.selectedIndex === index,
            animationTint: this.cylTabTintOption(this.cylTabAnimationPath(index), CYLTabBarAnimationOptionTint),
            animationDarkTint: this.cylTabTintOption(this.cylTabAnimationPath(index), CYLTabBarAnimationOptionDarkTint),
            iconColor: this.cylTabItemIconColor(index, false),
            selectedIconColor: this.cylTabItemIconColor(index, true),
            animationRenderingMode: this.cylTabRenderingMode(this.cylTabAnimationPath(index)),
            // [EN] The playback goes through the component, which hands it to the engine in its context.
            // [CN] 播放设置经由组件传递，组件通过 context 交给引擎。
            animationSpeed: this.tabBarItemAnimationSpeed,
            animationLoops: this.tabBarItemAnimationLoops,
            animationRestartToken: this.replayTokens[index] ?? 0,
            animationBuilder: (context: CYLAnimatedItemAnimationContext) => {
              this.cylTabEngine(index, context)
            },
          })
          }
        } else {
        // [EN] The tap effects sit on this box, so both branches of cylTabIconImage share them. [CN] 点击动效作用在外层容器上，
        //      cylTabIconImage 的两个分支共用。
        Stack() {
          this.cylTabIconImage(index)
        }
          .width(this.imageSize)
          .height(this.imageSize)
          .scale({ x: this.tapScale[index] ?? 1, y: this.tapScale[index] ?? 1 })
          .rotate({ z: 1, angle: this.tapAngle[index] ?? 0 })
          .rotate({ y: 1, angle: this.tapFlip[index] ?? 0 })
          .rotate({ x: 1, angle: this.tapFlipX[index] ?? 0 })
          .translate({ y: this.tapOffset[index] ?? 0 })
          .padding(this.tabBarItemsAttributes[index].imageInsets ?? 0)
          .overlay((this.tapFireworks[index] ?? 0) > 0 ? this.cylFireworks(index) : undefined)
        }
        CYLBadgeView({ badge: this.badges[index], anchorWidth: this.cylIconHeight(index) })
          .scale({ x: this.tapBadgeScale[index] ?? 1, y: this.tapBadgeScale[index] ?? 1 })
      }
      // [EN] No fixed width in the bar: the badge is measured with the free width, so text badges grow with their text (issue list
      //      #1). In the ball the width of the icon: a text badge wider than the icon would widen this box, and the icon at its start would leave the middle of the ball; the badge sets its own size and place.
      //      The icon sits right above the title, whose top is at tabBarHeight - 17 like the plus title (#2).
      // [CN] 在 TabBar 中不固定宽度：角标按剩余宽度测量，文字角标随文字变宽（问题 #1）。在球中取图标的宽度：比图标宽的文字角标会撑宽此容器，位于其起始端的图标便会偏离球心；角标自行设置其尺寸与位置。
      //      图标紧贴标题上方，标题顶部与加号标题同在 tabBarHeight - 17（#2）。
      .alignContent(Alignment.TopStart)
      .width(this.cylInBall(index) ? this.cylIconHeight(index) : undefined)
      .margin({ top: this.cylContentTop(index, this.cylIconHeight(index), Math.max(0, this.tabBarHeight - 17 - 3 - this.cylIconHeight(index))) })
      .scale(this.cylContentScale(index, this.cylIconHeight(index)))
      .offset({
        x: this.cylInBall(index) ? 0 : (this.tabBarItemsAttributes[index].imagePositionAdjustment?.horizontal ?? 0),
        y: this.cylInBall(index) ? 0 : (this.tabBarItemsAttributes[index].imagePositionAdjustment?.vertical ?? 0),
      })
      .visibility(this.cylHidesIcon(index) ? Visibility.None : Visibility.Visible)
      .id(`cyl-icon-${this.cylIdentifier(index)}`)

      if (this.tabBarItemsAttributes[index].title !== undefined) {
        Text(this.selectedIndex === index
          ? (this.tabBarItemsAttributes[index].selectedTitle ?? this.tabBarItemsAttributes[index].title)
          : this.tabBarItemsAttributes[index].title)
          .fontSize(10)
          // [EN] One line as on iOS: a title longer than its slot ends with an ellipsis; wrapped, it reached past the bar.
          // [CN] 与 iOS 相同为单行：超出槽位的标题以省略号结尾；换行时会超出 TabBar。
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 3 })
          // [EN] Liquid Glass minimized: the title fades out with the morph. [CN] 液态玻璃缩小时标题随形变淡出。
          .opacity(this.cylGlassMinimized() ? 0 : (this.tapTitleOpacity[index] ?? 1))
          .scale({ x: this.tapTitleScale[index] ?? 1, y: this.tapTitleScale[index] ?? 1 })
          .fontColor(this.selectedIndex === index
            ? (this.tabBarItemsAttributes[index].selectedTitleColor ?? this.cylBarTintColor())
            : (this.tabBarItemsAttributes[index].titleColor ?? this.cylBarUnselectedColor()))
          .offset({
            x: (this.tabBarItemsAttributes[index].titlePositionAdjustment ?? this.titlePositionAdjustment).horizontal,
            y: (this.tabBarItemsAttributes[index].titlePositionAdjustment ?? this.titlePositionAdjustment).vertical,
          })
      }
      }
    }
    .layoutWeight(1)
    .padding({ top: this.cylGlassContentDy() })
    // [EN] Liquid Glass: each slot keeps the expanded width while the capsule narrows into a ball (CYLLiquidGlass.ets).
    // [CN] 液态玻璃：胶囊收窄成球时，每个槽位保持展开时的宽度（CYLLiquidGlass.ets）。
    .constraintSize(this.cylSlotConstraint(index))
    .translate(this.cylGlassSlotTranslate(index))
    .visibility(this.cylGlassSlotVisible(index) ? Visibility.Visible : Visibility.Hidden)
    // [EN] The ball takes the touches then, not the slot, which is wider. [CN] 此时由球接收触摸，而不是更宽的槽位。
    .hitTestBehavior(this.cylGlassMinimized() ? HitTestMode.None : HitTestMode.Default)
    .height('100%')
    .justifyContent(FlexAlign.Start)
    // [EN] Liquid Glass: the selection is a capsule inside the rounded bar (issue list #6). [CN] 液态玻璃：选中背景为圆角胶囊（问题 #6）。
    .borderRadius(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? this.tabBarHeight / 2 : 0)
    .opacity(this.tabBarItemsAttributes[index].enabled === false ? 0.4 : 1)
    .enabled(this.tabBarItemsAttributes[index].enabled !== false)
    .backgroundColor(this.selectedIndex === index
      ? (this.tabBarItemsAttributes[index].selectedBackgroundColor ?? Color.Transparent)
      : (this.tabBarItemsAttributes[index].backgroundColor ?? Color.Transparent))
    // [EN] One accessibility element per tab: icon, cover, Lottie and badge are read through it. [CN] 每个 Tab 一个无障碍元素。
    .accessibilityGroup(true)
    .accessibilityText(this.cylAccessibilityLabel(index))
    .accessibilityDescription(this.cylAccessibilityDescription(index))
    .id(`cyl-tab-${this.cylIdentifier(index)}`)
    .onAreaChange((_old: Area, area: Area) => this.cylRecordSlotArea(index, area))
    // [EN] Taps through onClick, the long press in parallel: an exclusive long-press + tap group could drop the first tap
    //      right after a page push (issue list #14). [CN] 点击走 onClick，长按为并行手势：长按 + 点击的互斥组合可能丢失 push 后的第一次点击（问题 #14）。
    .onClick(() => {
      if (this.cylLongPressedIndex === index) {
        // [EN] The end of a drag inside this tab may still follow: it is no tap either. [CN] 在此 Tab 内的拖动结束可能随后才到：同样不算点击。
        this.cylTouchOnce.take(index);
        this.cylLongPressedIndex = -2;
        return;
      }
      // [EN] Liquid Glass minimized: a screen reader clicks the slot; a finger, the ball (`cyl-tab-bar`). Both only expand the bar. [CN] 液态玻璃缩小时，读屏点击的是槽位，手指点击的是球（`cyl-tab-bar`）。两者都只展开 TabBar。
      if (this.cylGlassMinimized()) {
        this.cylRestoreFromScroll();
        return;
      }
      if (this.cylTouchOnce.take(index)) {
        this.cylTap(index);
      }
    })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.cylLongPressedIndex = -2;
      }
      const animation = this.tabButtonAnimation;
      if (animation === undefined) {
        return;
      }
      if (event.type === TouchType.Down) {
        animation.cyl_playHighlightAnimationWithTabButton(this.cylButtonView(index));
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        animation.cyl_playDehighlightAnimationWithTabButton(this.cylButtonView(index));
      }
    })
    .parallelGesture(LongPressGesture({ duration: this.longPressDuration }).onAction(() => {
      if (this.didLongPress !== undefined) {
        this.cylLongPressedIndex = index;
        this.didLongPress(index, this.cylIdentifier(index));
      }
    }))
  }

  /**
   * [EN] Issue #91: the touchable area, scaled around the center by touchableAreaScale, then grown by touchableAreaOutsets.
   * [CN] Issue #91：可点击区域，先按 touchableAreaScale 绕中心缩放，再按 touchableAreaOutsets 扩大。
   */
  cylPlusResponseRegion(): Rectangle {
    const scale = Math.max(0.1, this.plusButton?.touchableAreaScale ?? 1);
    const extra = (scale - 1) / 2;
    return {
      x: `${-extra * 100}%`, y: `${-extra * 100}%`, width: `${scale * 100}%`, height: `${scale * 100}%`,
    };
  }

  @Builder
  cylTouchableArea() {
    Column()
      .width(`${Math.max(0.1, this.plusButton?.touchableAreaScale ?? 1) * 100}%`)
      .height(`${Math.max(0.1, this.plusButton?.touchableAreaScale ?? 1) * 100}%`)
      .backgroundColor(this.plusButton?.touchableAreaColor ?? '#4DFF0000')
      .hitTestBehavior(HitTestMode.Transparent)
      .accessibilityLevel('no')
      .id('cyl-plus-touchable-area')
  }

  cylPlusAlignsTitle(): boolean {
    return this.plusButton?.title !== undefined && this.plusButton?.alignsTitle !== false;
  }

  /** [EN] The plus button has a title and shows neither an image nor a background image. [CN] 加号按钮有标题，且没有显示图片或背景图。 */
  private cylPlusBadgeIsOnTitle(): boolean {
    const image = this.plusPressed || this.selectedIndex === CYLPlusButtonPageIndex
      ? (this.plusButton?.selectedImage ?? this.plusButton?.image) : this.plusButton?.image;
    return this.plusButton?.title !== undefined && image === undefined && this.plusButton?.backgroundImage === undefined;
  }

  @Builder
  cylPlusTitle() {
    Text(this.plusButton?.title ?? '')
      .fontSize(10)
      .fontColor(this.selectedIndex === CYLPlusButtonPageIndex
        ? (this.plusButtonTitleSelectedColor ?? this.cylBarTintColor()) : this.cylBarUnselectedColor())
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .textAlign(TextAlign.Center)
  }

  @Builder
  cylPlus() {
    Column() {
      Stack() {
        // [EN] The image and its badge in a box of the image's size: the badge is placed from the image's top-left, as iOS
        //      places it on the plus button (center at its top-right corner plus cylBadgeCenterOffset), not from the slot,
        //      which is wider than the image (the badge was 8 to 15 vp inside the image).
        // [CN] 图片与角标放在与图片等大的盒子中：角标以图片左上角为原点定位，与 iOS 在加号按钮上的位置相同（中心位于右上角再加
        //      cylBadgeCenterOffset），而不是以比图片更宽的槽位为原点（此前角标落在图片内侧 8 到 15 vp）。
        Stack() {
          if (this.plusButton?.backgroundImage !== undefined) {
            Image(this.plusButton.backgroundImage)
              .draggable(false)
              .width(this.plusButton?.imageSize ?? 54)
              .height(this.plusButton?.imageSize ?? 54)
              .objectFit(ImageFit.Contain)
          }
          // [EN] Item 31: no image yet keeps the layout (the slot stays). [CN] 第 31 项：尚无图片时布局不变。
          Image(this.plusPressed || this.selectedIndex === CYLPlusButtonPageIndex
            ? (this.plusButton?.selectedImage ?? this.plusButton?.image) : this.plusButton?.image)
            .draggable(false)
            .width(this.plusButton?.imageSize ?? 54)
            .height(this.plusButton?.imageSize ?? 54)
            .objectFit(ImageFit.Contain)
          if (!this.cylPlusBadgeIsOnTitle()) {
            CYLBadgeView({ badge: this.plusButtonBadge, anchorWidth: this.plusButton?.imageSize ?? 54 })
          }
        }
        .width(this.plusButton?.imageSize ?? 54)
        .height(this.plusButton?.imageSize ?? 54)
        .scale(this.cylContentScale(CYLPlusButtonPageIndex, this.plusButton?.imageSize ?? 54))
        .id('cyl-plus-image')
        .onAreaChange((_old: Area, area: Area) => {
          this.cylPlusImageX = Number(area.globalPosition.x);
          this.cylPlusImageY = Number(area.globalPosition.y);
        })
      }
      // [EN] As CYLPlusButton.kt: with an aligned title the image sits right above the title (item 4); otherwise it is
      //      centred and moved by centerYOffset. [CN] 与 CYLPlusButton.kt 相同：标题对齐时图片紧贴标题上方（第 4 项）；否则居中并按 centerYOffset 移动。
      .position(this.cylPlusAlignsTitle() || this.cylInBall(CYLPlusButtonPageIndex)
        ? { x: 0, y: this.cylContentTop(CYLPlusButtonPageIndex, this.plusButton?.imageSize ?? 54, this.cylGlassContentDy() + this.tabBarHeight - 17 - (this.plusButton?.imageSize ?? 54)) } : undefined)
      .width(this.cylPlusAlignsTitle() || this.cylInBall(CYLPlusButtonPageIndex) ? '100%' : undefined)
      // [EN] In the ball, which is lower than the image, a box without a height of its own is cut to the height of the ball, and the image in it moves up by half the difference.
      // [CN] 球比图片矮：没有自身高度的容器会被截到球的高度，其中的图片随之上移差值的一半。
      .height(this.cylInBall(CYLPlusButtonPageIndex) ? (this.plusButton?.imageSize ?? 54) : undefined)
      .offset({ y: this.cylPlusAlignsTitle() || this.cylInBall(CYLPlusButtonPageIndex) ? 0 : (this.plusButton?.centerYOffset ?? 0) })

      if (this.plusButton?.title !== undefined) {
        if (this.cylPlusBadgeIsOnTitle()) {
          // [EN] The one badge rule: no icon, so the badge sits on the title's top trailing corner, through a 1 vp anchor there (as
          //      CYLAnimatedItemView). The title takes the width of its text, centred in the slot.
          // [CN] 单一角标规则：没有图标，角标通过位于标题尾部上角的 1 vp 锚点显示在该角上（与 CYLAnimatedItemView 相同）。标题取文字宽度，在槽位中居中。
          Row() {
            Stack() {
              this.cylPlusTitle()
              Stack() {
                CYLBadgeView({ badge: this.plusButtonBadge, anchorWidth: 1, mirrorsInRightToLeft: true })
              }
              .width(1)
              .height(1)
            }
            .alignContent(Alignment.TopEnd)
          }
          .justifyContent(FlexAlign.Center)
          .position(this.plusButton?.alignsTitle === false ? undefined : { x: 0, y: this.cylGlassContentDy() + this.tabBarHeight - 17 })
          .width('100%')
          .opacity(this.cylGlassMinimized() ? 0 : 1)
          .zIndex(1)
        } else {
          Row() {
            this.cylPlusTitle()
          }
          .justifyContent(FlexAlign.Center)
          .position(this.plusButton?.alignsTitle === false ? undefined : { x: 0, y: this.cylGlassContentDy() + this.tabBarHeight - 17 })
          .width('100%')
          // [EN] In the ball the title is gone, as a tab's. [CN] 在球内标题消失，与 Tab 相同。
          .opacity(this.cylGlassMinimized() ? 0 : 1)
        }
      }
    }
    .layoutWeight(1)
    .constraintSize(this.cylSlotConstraint(CYLPlusButtonPageIndex))
    .translate(this.cylGlassSlotTranslate(CYLPlusButtonPageIndex))
    .visibility(this.cylGlassSlotVisible(CYLPlusButtonPageIndex) ? Visibility.Visible : Visibility.Hidden)
    .hitTestBehavior(this.cylGlassMinimized() ? HitTestMode.None : HitTestMode.Default)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .accessibilityGroup(true)
    .accessibilityText(this.cylPlusAccessibilityLabel())
    .accessibilityDescription(this.selectedIndex === CYLPlusButtonPageIndex ? CYLLocalizedString('选中') : CYLLocalizedString('Double tap to open'))
    .responseRegion(this.cylPlusResponseRegion())
    .overlay(this.plusButton?.showsTouchableArea ? this.cylTouchableArea : undefined)
    .id('cyl-plus-button')
    .onAreaChange((_old: Area, area: Area) => this.cylRecordSlotArea(-1, area))
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.plusPressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.plusPressed = false;
      }
    })
    .gesture(LongPressGesture({ duration: this.longPressDuration }).onAction(() => {
      if (this.didLongPress !== undefined) {
        this.didLongPress(CYLPlusButtonPageIndex, this.cylIdentifier(CYLPlusButtonPageIndex));
      }
    }))
    .onClick(() => {
      // [EN] Liquid Glass minimized: the click of a screen reader only expands the bar, as for a tab. [CN] 液态玻璃缩小时，读屏的点击只展开 TabBar，与 Tab 相同。
      if (this.cylGlassMinimized()) {
        this.cylRestoreFromScroll();
        return;
      }
      this.cylTapFeedback(CYLPlusButtonPageIndex);
      if (this.plusButton?.selectable) {
        this.cylSelect(CYLPlusButtonPageIndex);
      }
      if (this.plusButtonAction !== undefined) {
        this.plusButtonAction();
      }
    })
  }

  /**
   * [EN] `shadowImage` as the bar's top line, stretched to the width. [CN] 作为 TabBar 顶部线条的 `shadowImage`，横向拉伸。
   */
  @Builder
  cylShadowImage() {
    Image(this.shadowImage)
      .draggable(false)
      .width('100%')
      .height(1)
      .objectFit(ImageFit.Fill)
      .accessibilityLevel('no')
      .hitTestBehavior(HitTestMode.Transparent)
  }

  /**
   * [EN] The classic / FlatDesign top line (0.5 vp of the shadow color, or `shadowImage`), as the row's first child placed
   *      at its top: the tabs and the raised plus button are drawn after it, so it never crosses them (HarmonyOS issue
   *      list #52). As the row's border or overlay, ArkUI painted it over the children.
   * [CN] 经典 / 扁平样式的顶部线条（0.5 vp 的阴影色，或 `shadowImage`），作为 Row 的第一个子节点放在顶部：Tab 与凸起的加号按钮在其后绘制，
   *      线条不会横穿它们（鸿蒙问题列表 #52）。作为 Row 的描边或 overlay 时，ArkUI 会把它画在子节点之上。
   */
  @Builder
  cylTopLine() {
    if (this.shadowImage !== undefined) {
      this.cylShadowImage()
    } else {
      Row()
        .width('100%')
        .height(0.5)
        .backgroundColor(this.tabBarShadowColor)
        .accessibilityLevel('no')
        .hitTestBehavior(HitTestMode.Transparent)
    }
  }

  /** [EN] Whether the bar lies over the pages (FlatDesign, Liquid Glass): the default mode then keeps its height free at the bottom of each page; with `drawsPagesUnderTabBar` the pages run under it. [CN] TabBar 是否覆盖在页面之上（FlatDesign、液态玻璃）：默认模式下每个页面在底部保留它的高度；开启 `drawsPagesUnderTabBar` 时页面延伸到它下方。 */
  private cylPagesUnderTabBar(): boolean {
    return this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass || this.tabBarStyleType === CYLTabBarStyleType.FlatDesign;
  }

  /**
   * [EN] The bottom height (vp) every page keeps free, in the default mode (`drawsPagesUnderTabBar` false): the bar's height while the bar lies over the pages (FlatDesign, Liquid Glass; the
   *      Default and System pages already end above it); 0 while the bar is hidden. The raised plus button takes no part (it rises over the content
   *      above the bar), so the last row of a long Scroll, List, Grid or WaterFlow stops at the bar's top edge. With `drawsPagesUnderTabBar` true it is 0: the
   *      pages are full height under the bar and the host pads with the reported inset.
   * [CN] 每个页面底部保留的高度（vp），默认模式（`drawsPagesUnderTabBar` 为 false）下：TabBar 覆盖在页面之上时（FlatDesign、液态玻璃；默认与系统样式的页面本来就止于 TabBar 之上）为 TabBar 的高度；
   *      TabBar 隐藏时为 0。凸起的加号按钮不参与（它盖在 TabBar 上方的内容之上），因此很长的 Scroll、List、Grid 或 WaterFlow
   *      的最后一行止于 TabBar 的上边缘。`drawsPagesUnderTabBar` 为 true 时为 0：页面在 TabBar 下方占满全高，宿主用报告的内边距设置内边距。
   */
  private cylPagesBottomPadding(): number {
    if (this.drawsPagesUnderTabBar) {
      return 0;
    }
    return cylPagesBottomInset(this.cylBarVisible(), this.cylPagesUnderTabBar(), this.cylBarHeight);
  }

  // [EN] The capsule tint: the app's `barTintColor` wins; else, with pages under the bar, a clearer glass (CYLLiquidGlassTint.ts); else undefined (the default glass).
  // [CN] 胶囊着色：应用的 `barTintColor` 优先；否则页面在栏下方时用更通透的玻璃（CYLLiquidGlassTint.ts）；否则为 undefined（默认玻璃）。
  private cylGlassTintColor(): ResourceColor | undefined {
    const tint = cylGlassCapsuleTint(this.cylIsDarkBar(), this.drawsPagesUnderTabBar, this.barTintColor !== undefined);
    return tint !== undefined ? tint : this.barTintColor;
  }

  /**
   * [EN] Whether the bar is shown (not hidden, not hidden by scrolling, not out of the layout because of the keyboard). The three inputs are read together on purpose:
   *      the render depends on all of them, whichever is set.
   * [CN] TabBar 是否显示（未隐藏、未因滚动隐藏、未因键盘退出布局）。三个输入有意一起读取：无论哪个被设置，渲染都依赖全部三者。
   */
  private cylBarVisible(): boolean {
    return cylBarShown(this.tabBarHidden, this.scrollHidden, this.keyboardCoversTabBar);
  }

  /**
   * [EN] Whether the bar's container floats: Liquid Glass in the default mode. With `drawsPagesUnderTabBar` it stays in the column like FlatDesign's and
   *      expands into the bottom safe area, so the pages reach the bottom of the screen. `ignoreLayoutSafeArea` is not used: it needs API 20 (the project is
   *      compatible with 12), and `expandSafeArea` (API 10) is enough.
   * [CN] TabBar 容器是否悬浮：默认模式下的液态玻璃。开启 `drawsPagesUnderTabBar` 时它与 FlatDesign 一样留在 Column 布局中并扩展到底部安全区，使页面到达屏幕底部。不使用 `ignoreLayoutSafeArea`：它需要 API 20（项目兼容到 12），而 `expandSafeArea`（API 10）已经足够。
   */
  private cylGlassFloats(): boolean {
    return this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass && !this.drawsPagesUnderTabBar;
  }

  /**
   * [EN] Every bar that does not float (`cylGlassFloats`) reaches under the gesture bar. With SafeAreaType.KEYBOARD a node keeps its place on the screen while the keyboard
   *      moves the page (issue list #63); in a page that is resized it would grow under the keyboard instead, so it is left out there.
   * [CN] 除悬浮的 TabBar（`cylGlassFloats`）外，其余都延伸到手势条下方。使用 SafeAreaType.KEYBOARD 时，键盘上移页面期间节点留在屏幕上的原位（问题清单 #63）；若页面是缩小的，节点会改为向键盘下方延伸，因此不使用。
   */
  private cylContainerSafeAreaTypes(): SafeAreaType[] {
    const types: SafeAreaType[] = this.cylGlassFloats() ? [] : [SafeAreaType.SYSTEM];
    if (this.cylKeyboardMovesPage) {
      types.push(SafeAreaType.KEYBOARD);
    }
    return types;
  }

  /**
   * [EN] Reports the inset the bar covers (`cylCoveredBottomInset`): the callback `onBottomOverlayInsetChange` when the controller's own value changed (and once at the
   *      start), the key `CYLBottomOverlayInsetStorageKey` as `cylBottomInsetPlan` decides (a default-mode controller never overwrites a value another controller wrote).
   * [CN] 报告 TabBar 覆盖的内边距（`cylCoveredBottomInset`）：控制器自己的值变化时（以及启动时一次）调用回调 `onBottomOverlayInsetChange`，
   *      键 `CYLBottomOverlayInsetStorageKey` 的写入由 `cylBottomInsetPlan` 决定（默认模式的控制器从不覆盖其他控制器写入的值）。
   */
  cylReportBottomOverlayInset(): void {
    if (this.cylInsetReleased) {
      return;
    }
    const inset = cylCoveredBottomInset(this.drawsPagesUnderTabBar, this.cylBarVisible(), this.cylPagesUnderTabBar(), this.cylBarHeight);
    const keyValue: number | undefined = AppStorage.has(CYLBottomOverlayInsetStorageKey) ? AppStorage.get<number>(CYLBottomOverlayInsetStorageKey) : undefined;
    const wasOwner: boolean = cylInsetOwners.some((owner: CYLInsetOwner): boolean => owner.id === this.cylInsetOwnerId);
    const plan = cylBottomInsetPlan(this.drawsPagesUnderTabBar, this.cylReportedBottomInset, keyValue, inset, wasOwner);
    this.cylReportedBottomInset = inset;
    cylInsetWriteCounter++;
    cylInsetOwners = cylInsetOwnersNote(cylInsetOwners, this.cylInsetOwnerId, inset, cylInsetWriteCounter, this.drawsPagesUnderTabBar);
    if (plan.writeKey) {
      AppStorage.setOrCreate<number>(CYLBottomOverlayInsetStorageKey, cylInsetKeyValue(this.drawsPagesUnderTabBar, keyValue, inset, cylInsetOwners));
    }
    if (plan.callCallback) {
      this.onBottomOverlayInsetChange?.(inset);
    }
  }

  build() {
    Column() {
      Stack() {
        ForEach(this.cylPages(), (index: number) => {
          if (this.loaded.indexOf(index) >= 0) {
            Column() {
              this.pageBuilder(index, this.cylIdentifier(index))
            }
            .width('100%')
            .height('100%')
            .padding({ bottom: this.cylPagesBottomPadding() })
            .translate({ x: this.selectedIndex === index ? `${this.slideOffset}%` : 0 })
            .visibility(this.selectedIndex === index ? Visibility.Visible : Visibility.Hidden)
          }
        }, (index: number) => `page-${index}`)
      }
      .layoutWeight(1)
      .width('100%')
      .gesture(PanGesture({ direction: PanDirection.Horizontal, distance: 40 })
        .onActionEnd((event: GestureEvent) => {
          if (this.swipeToSwitchTabEnabled && Math.abs(event.offsetX) > 60) {
            this.cylSelectNeighbor(event.offsetX < 0 ? 1 : -1);
          }
        }), GestureMask.Normal)
      .onTouch((event: TouchEvent) => this.cylOnPagesTouch(event))

      if (!this.tabBarHidden && !this.scrollHidden) {
        // [EN] Liquid Glass: a layer under the (touch-transparent) container, as large as the capsule or the ball, takes the touches that start on it, so a click on a tab does not tap the page row under it and a
        //      swipe there does not scroll the page (iOS-like); a second one does it for the part of the plus button above the capsule, which lies over the last row also when the pages end at the bar. A finger
        //      on the bar is therefore never one of the pages (`cylOnPagesTouch`). Everything else reaches the pages; the bar above the layers keeps its own gestures. `HitTestMode.Default` keeps the touch from
        //      the pages, which are siblings of the layers, and leaves it to the containers around the controller; `Block` would take it from those too.
        // [CN] 液态玻璃：在（触摸穿透的）容器之下放一个与胶囊或球同大的图层，接收从它上面开始的触摸，因此点击 Tab 不会点到其下的页面行，在那里滑动也不会滚动页面（与 iOS 相同）；第二个图层用于加号按钮高出胶囊的部分，
        //      即使页面止于 TabBar 之上，该部分也盖在最后一行之上。因此 TabBar 上的手指从不算作页面上的手指（`cylOnPagesTouch`）。其余触摸都传给页面；图层之上的 TabBar 保持自己的手势。
        //      `HitTestMode.Default` 使作为图层同级节点的页面收不到该触摸，而控制器外层的容器仍能收到；`Block` 会让外层容器也收不到。
        if (this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass) {
          Column()
            .width(this.cylBallWidth)
            .height(this.cylBallHeight)
            .position({ left: this.cylBallX - this.cylRootX, bottom: this.cylGlassBarBottom() })
            .hitTestBehavior(HitTestMode.Default)
            .visibility(this.cylKeyboardHidesTabBar ? Visibility.None : Visibility.Visible)
            .id('cyl-glass-ball-hit')
          if (this.plusButton !== undefined && !this.glassCollapsed) {
            Column()
              .width(this.plusButton.imageSize ?? 54)
              .height(cylRaisedHeight(this.cylBallY, this.cylPlusImageTop(), this.plusButton.imageSize ?? 54))
              .position({
                left: this.cylPlusImageX - this.cylRootX,
                bottom: this.cylGlassBarBottom() + this.cylBallHeight + Math.max(0, this.cylBallY - this.cylPlusImageTop() - (this.plusButton.imageSize ?? 54)),
              })
              .hitTestBehavior(HitTestMode.Default)
              .visibility(this.cylKeyboardHidesTabBar ? Visibility.None : Visibility.Visible)
              .id('cyl-glass-plus-hit')
          }
        }
        // [EN] A container that insets the floating Liquid Glass capsule (16 vp at the sides, 8 vp above the gesture bar);
        //      the classic and FlatDesign bars fill it and reach under the gesture bar.
        // [CN] 容器：为悬浮的液态玻璃胶囊留出边距（两侧 16 vp，距手势条 8 vp）；经典与扁平样式铺满并延伸到手势条下方。
        Column() {
        // [EN] As large as the row: it hides the row for the keyboard (cylKeyboardHidesTabBar). [CN] 与 Row 同大小：在键盘弹出时隐藏 Row（cylKeyboardHidesTabBar）。
        Column() {
        Row() {
          // [EN] Liquid Glass: the lens under the tabs and the sheen over them are real children placed absolutely, so they
          //      follow state like any node and leave the tabs' layout and keys alone.
          // [CN] 液态玻璃：Tab 下方的镜片与上方的光泽是绝对定位的真实子节点，随状态更新，且不影响 Tab 的布局与 key。
          // [EN] Glass light first, then the lens, then the tabs: the raised plus button and the badges are drawn over the
          //      glass, as on iOS, with no band of light across them.
          // [CN] 先画玻璃的光，再画镜片，最后画 Tab：凸起的加号按钮与角标画在玻璃之上，与 iOS 相同，不会被光带横穿。
          if (this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass) {
            this.cylGlassSheen()
            this.cylGlassLens()
          } else {
            // [EN] The top line first, under the tabs and the plus button (issue list #52).
            // [CN] 先画顶部线条，位于 Tab 与加号按钮之下（问题列表 #52）。
            Stack() {
              this.cylTopLine()
            }
            .width('100%')
            .position({ x: 0, y: 0 })
            .hitTestBehavior(HitTestMode.Transparent)
          }
          ForEach(this.cylSlots(), (slot: CYLSlot) => {
            if (slot.tabIndex >= 0) {
              this.cylTab(slot.tabIndex)
            } else {
              this.cylPlus()
            }
          }, (slot: CYLSlot) => slot.key)
        }
        // [EN] Liquid Glass: the capsule narrows into a ball when minimized; its slots keep their width and stay where they are, from the leading edge (cylGlassSlotTranslate moves the selected one into the ball).
        // [CN] 液态玻璃：缩小时胶囊收窄成球；槽位保持宽度，并从起始边起保持原位（cylGlassSlotTranslate 把选中的槽位移入球内）。
        .width(this.cylGlassMinimized() ? CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED : '100%')
        .height(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? this.cylGlassRowHeight() : this.tabBarHeight)
        .justifyContent(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass && !this.glassCollapsed ? FlexAlign.Center : FlexAlign.Start)
        // [EN] The Row's background has one writer, its attribute modifier (below). A second one in this chain wrote Transparent again whenever the chain re-ran (a tap, minimizing), and ArkUI then skipped the
        //      modifier's unchanged colour, so the glass capsule lost its fill. Classic and System bar: the container paints the bar color once (a translucent theme color such as #17203ACC is the same above and under
        //      the gesture bar) and the Row stays Transparent (CYLTransparentBarModifier). FlatDesign: its modifier writes the Row's own fill (the app tint, or the blur material with its fill) on top of what the container paints.
        // [CN] Row 的背景只有一个写入者：下面的属性 modifier。此链中的第二个写入者会在链重新执行（点击、缩小）时再次写入 Transparent，ArkUI 随后跳过 modifier 未变化的颜色，玻璃胶囊因此失去填充。
        //      经典与 System 样式：由容器统一绘制 TabBar 颜色（半透明主题色如 #17203ACC 在手势条上下一致），Row 保持 Transparent（CYLTransparentBarModifier）。扁平样式：其 modifier 在容器所绘颜色之上写入 Row 自己的填充（App 着色，或模糊材质及其填充）。
        // [EN] Liquid Glass: no border on the row (ArkUI paints a border over the children, a line across the raised plus
        //      button); the glass rim is drawn by cylGlassSheen, under the tabs. The classic top line would also leave the
        //      other edges black after a re-render.
        // [CN] 液态玻璃：Row 不设描边（ArkUI 把描边画在子节点之上，会在凸起的加号按钮上留下一条线）；玻璃亮边由 cylGlassSheen 画在 Tab 之下。
        // [EN] No border and no overlay in any style: both are painted over the children. The classic / FlatDesign top line
        //      is cylTopLine, the row's first child (issue list #52).
        // [CN] 任何样式都不用描边与 overlay：两者都画在子节点之上。经典 / 扁平样式的顶部线条是 Row 的第一个子节点 cylTopLine（问题列表 #52）。
        .border({ width: 0 })
        // [EN] Liquid Glass: the lens slides behind the tabs; touching lifts it, dragging moves it (iOS 26).
        // [CN] 液态玻璃：镜片在 Tab 后滑动；触摸时抬起，拖动时跟随（iOS 26）。
        .scale({ x: 1 + 0.02 * this.glassLensLift, y: 1 + 0.02 * this.glassLensLift })
        .onTouch((event: TouchEvent) => {
          if (event.type === TouchType.Down) {
            this.cylTouchOnce.start();
            this.cylLongPressedIndex = -2;
            if (this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass && !this.glassCollapsed) {
              this.glassTouchActive = true;
              this.cylGlassLift(true);
            }
          } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
            // [EN] Whatever the bar is by now: another finger on the page can minimize it while this one rests on it. [CN] 无论 TabBar 此时处于何种状态：此手指停在其上时，页面上的另一根手指可能使它缩小。
            if (this.glassDragging) {
              this.cylGlassDragEnd(event.type === TouchType.Cancel);
            } else if (this.glassTouchActive) {
              this.glassTouchActive = false;
              this.cylGlassLift(false);
            }
          }
        })
        .parallelGesture(PanGesture({ direction: PanDirection.Horizontal, distance: 6 })
          .onActionUpdate((event: GestureEvent) => {
            const finger = event.fingerList.length > 0 ? event.fingerList[0] : undefined;
            if (finger !== undefined) {
              this.cylGlassDragUpdate(finger.localX);
            }
          })
          .onActionEnd(() => this.cylGlassDragEnd(false))
          .onActionCancel(() => this.cylGlassDragEnd(true)))
        // [EN] Liquid Glass: the glass capsule of CYLLiquidGlass.ets (blur, tint barTintColor or a light glass, shadow, rim).
        // [CN] 液态玻璃：CYLLiquidGlass.ets 的玻璃胶囊（模糊、barTintColor 或浅色玻璃着色、阴影、描边）。
        .attributeModifier(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass
          ? new CYLLiquidGlassCapsuleModifier(this.cylGlassTintColor(), this.cylGlassRowHeight(), 3, this.cylIsDarkBar())
          : this.tabBarStyleType === CYLTabBarStyleType.FlatDesign ? cyl_tabBarStyleModifier(this.tabBarStyleType, this.barTintColor, this.tabBarHeight, this.barBackgroundImage, this.cylIsDarkBar()) : new CYLTransparentBarModifier())
        .padding({ left: this.itemEdgeInsets.left, right: this.itemEdgeInsets.right })
        .expandSafeArea(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? [] : [SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
        .onAreaChange((_old: Area, area: Area) => {
          this.cylBallX = Number(area.globalPosition.x);
          this.cylBallY = Number(area.globalPosition.y);
          this.cylBallWidth = Number(area.width);
          this.cylBallHeight = Number(area.height);
          // [EN] Liquid Glass: read the layout direction once the row is laid out. [CN] 液态玻璃：行布局完成后读取排列方向。
          this.cylScheduleDirectionMeasure();
        })
        // [EN] The tap on the ball: exactly the ball, whatever tab it holds, a disabled one too. On the row itself, whose pan runs beside its own click: on a node around it the pan would take the tap of a finger that
        //      moves 6 vp. A tap on the full bar goes to the tabs. A screen reader does not stop here: it has the slot.
        // [CN] 对球的点击：范围恰好是球，无论其中是哪个 Tab，包括不可用的 Tab。它写在 Row 自身上，Row 的拖动与自身的点击并行：写在外层节点上时，手指移动 6 vp 的点击会被拖动取走。
        //      完整 TabBar 上的点击由各 Tab 处理。读屏不在此停留：它使用槽位。
        .onClick(() => {
          if (this.cylGlassMinimized()) {
            this.cylRestoreFromScroll();
          }
        })
        .accessibilityLevel('no')
        .id('cyl-tab-bar')
        }
        // [EN] Issue list #63, #64: the row holds the tabs, the plus button, the capsule and the minimized ball of every style.
        // [CN] 问题清单 #63、#64：各样式的 Tab、加号按钮、胶囊与缩小后的球都在此 Row 内。
        .visibility(this.cylKeyboardHidesTabBar ? Visibility.Hidden : Visibility.Visible)
        }
        .width('100%')
        // [EN] Liquid Glass (reference geometry): 11 vp at the sides, 24 vp above the screen's bottom (gesture bar included);
        //      minimized, the ball sits 22 vp from the leading edge.
        // [CN] 液态玻璃（参考工程的几何）：两侧 11 vp，距屏幕底部 24 vp（含手势条）；缩小后球距起始边 22 vp。
        .padding(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? {
          left: this.glassCollapsed ? CYLLiquidGlassTokens.COLLAPSED_EDGE_MARGIN : CYLLiquidGlassTokens.BAR_SIDE_MARGIN,
          right: CYLLiquidGlassTokens.BAR_SIDE_MARGIN,
          bottom: this.cylGlassBarBottom(),
        } : 0)
        .alignItems(this.cylGlassMinimized() ? HorizontalAlign.Start : HorizontalAlign.Center)
        .attributeModifier(new CYLLiquidGlassContainerModifier(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass, this.cylGlassFloats()))
        // [EN] The bar color continues under the gesture bar (classic and FlatDesign); clear around the Liquid Glass capsule.
        // [CN] 经典与扁平样式的 TabBar 颜色延伸到手势条下方；液态玻璃胶囊四周透明。
        .backgroundColor(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass || this.cylKeyboardHidesTabBar ? Color.Transparent
          : (this.tabBarStyleType === CYLTabBarStyleType.FlatDesign ? (this.barTintColor ?? (this.cylIsDarkBar() ? CYLFlatDesignDarkBackgroundColor : '#F9F9F9'))
            : cylTabBarBackgroundColor(this.tabBarBackgroundColor, this.cylIsDarkBar())))
        .expandSafeArea(this.cylContainerSafeAreaTypes(), [SafeAreaEdge.BOTTOM])
        // [EN] Issue list #31: out of the layout while a keyboard is up that does not move the page (cylKeyboardCoversTabBar), so it never moves above the keyboard.
        // [CN] 问题清单 #31：键盘弹出且不上移页面（cylKeyboardCoversTabBar）时退出布局，因此不会移到键盘上方。
        .visibility(this.keyboardCoversTabBar ? Visibility.None : Visibility.Visible)
        .transition(TransitionEffect.move(TransitionEdge.BOTTOM)
          .animation({ duration: this.tabBarHiddenAnimated ? 250 : 0 }))
        .id('cyl-tab-bar-container')
        // [EN] A negative top margin lays the bar over the pages, which then take the whole height (measured on the emulator with the opt-out: the page ends at the container's bottom, the bar's top is its height above it). [CN] 负的上外边距使 TabBar 覆盖页面，页面占满全高（模拟器上开启 `drawsPagesUnderTabBar` 时实测：页面止于容器底部，TabBar 顶部在其上方一个 TabBar 高度处）。
        .margin({ top: this.cylPagesUnderTabBar() && !this.keyboardCoversTabBar ? -this.cylBarHeight : 0 })
        .onAreaChange((_old: Area, area: Area) => {
          this.cylBarHeight = Number(area.height);
          this.cylReportBottomOverlayInset();
        })
      }
    }
    .width('100%')
    .height('100%')
    .onAreaChange((_old: Area, area: Area) => {
      this.cylRootX = Number(area.globalPosition.x);
      if (this.glassWidth !== Number(area.width)) {
        this.titleWidths.clear();
      }
      this.glassWidth = Number(area.width);
    })
  }
}

/**
 * [EN] The app's language is written right to left (Arabic, Hebrew, ...): the first guess of the layout direction of a Liquid Glass bar.
 * [CN] 应用语言是否从右到左书写（阿拉伯语、希伯来语等）：液态玻璃 TabBar 排列方向的初始判断。
 */
function cylLanguageIsRtl(): boolean {
  try {
    return i18n.isRTL(i18n.System.getAppPreferredLanguage());
  } catch (e) {
    return false;
  }
}

/**
 * [EN] The rendering mode of a static tab icon: 'template' or 'original' (case-insensitive), any other value acts as 'automatic'.
 * [CN] 静态 Tab 图标的渲染方式：'template' 或 'original'（不区分大小写），其他值按 'automatic' 处理。
 */
export function cylIconRenderingMode(mode: string | undefined): string {
  const lower = (mode ?? '').toLowerCase();
  return lower === 'template' || lower === 'original' ? lower : 'automatic';
}

/**
 * [EN] The classic bar's background: `color` when set (not ''), else '#F8F8F8' light / '#1C1C1E' dark (owner decision D3, 2026-11-27, as Android).
 * [CN] 经典 TabBar 的背景：设置了（不是 ''）时为 `color`，否则浅色 '#F8F8F8' / 深色 '#1C1C1E'（负责人决定 D3，2026-11-27，与 Android 一致）。
 */
export function cylTabBarBackgroundColor(color: ResourceColor, dark: boolean): ResourceColor {
  if (color !== '') {
    return color;
  }
  return dark ? CYLFlatDesignDarkBackgroundColor : '#F8F8F8';
}

/**
 * [EN] The tint of a static tab icon for its state: 'original' none (''), 'template' the explicit icon color, else `fallback` (the bar's selected / unselected tint,
 *      `tintColor` / `unselectedColor` or their library defaults, not a title color of the tab), 'automatic' the explicit icon color only ('' without one: the image keeps
 *      its colors), except with `fallsBackWhenUnset` (an unselected FlatDesign icon, owner decision D2): then `fallback` too.
 * [CN] 静态 Tab 图标在其状态下的着色：'original' 无（''），'template' 为显式图标颜色，否则用 `fallback`（TabBar 的选中 / 未选中着色：`tintColor` / `unselectedColor`
 *      或其库默认色，不是 Tab 的标题颜色）；'automatic' 只用显式图标颜色（没有则为 ''：图片保持原色），但 `fallsBackWhenUnset`（扁平样式的未选中图标，负责人决定 D2）时同样用 `fallback`。
 */
export function cylStaticIconTintColor(mode: string | undefined, explicit: ResourceColor | undefined, fallback: ResourceColor,
  fallsBackWhenUnset: boolean = false): ResourceColor {
  const resolved = cylIconRenderingMode(mode);
  if (resolved === 'original') {
    return '';
  }
  return explicit ?? (resolved === 'template' || fallsBackWhenUnset ? fallback : '');
}

/**
 * [EN] The Image.fillColor for a static icon tint: the tint itself, undefined for '' (an untinted icon keeps its colors).
 * [CN] 静态图标着色对应的 Image.fillColor：着色本身；'' 为 undefined（未着色的图标保持原色）。
 */
export function cylIconFillColorOf(tint: ResourceColor): ResourceColor | undefined {
  return tint === '' ? undefined : tint;
}

/**
 * [EN] An SRC_IN color filter for `tint`: RGB = the tint, alpha = the image's alpha times the tint's. "#RRGGBB" /
 *      "#AARRGGBB" strings and 0xAARRGGBB numbers; anything else (none, '', a resource) gives the identity matrix.
 * [CN] `tint` 的 SRC_IN 颜色滤镜：RGB = 着色，alpha = 图像的 alpha 乘以着色的 alpha。支持 "#RRGGBB" / "#AARRGGBB" 字符串与 0xAARRGGBB
 *      数字；其他（无、''、资源）为单位矩阵。
 */
export function cylTintColorFilter(tint: ResourceColor): ColorFilter {
  const identity: number[] = [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0];
  let hex: string;
  if (typeof tint === 'number') {
    hex = (tint >>> 0).toString(16).padStart(8, '0');
    if (tint >>> 0 <= 0xFFFFFF) {
      hex = 'FF' + hex.substring(2);
    }
  } else if (typeof tint === 'string' && /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(tint)) {
    hex = tint.substring(1);
  } else {
    return new ColorFilter(identity);
  }
  const argb = hex.length === 8 ? hex : 'FF' + hex;
  const a = parseInt(argb.substring(0, 2), 16) / 255;
  const r = parseInt(argb.substring(2, 4), 16) / 255;
  const g = parseInt(argb.substring(4, 6), 16) / 255;
  const b = parseInt(argb.substring(6, 8), 16) / 255;
  return new ColorFilter([0, 0, 0, 0, r, 0, 0, 0, 0, g, 0, 0, 0, 0, b, 0, 0, 0, a, 0]);
}

/** [EN] The decoded frames of a GIF tab image and its play time (ms). [CN] GIF Tab 图片解码后的帧与播放时长（毫秒）。 */
class CYLGIFImageFrames {
  frames: image.PixelMap[];
  duration: number;

  constructor(frames: image.PixelMap[], duration: number) {
    this.frames = frames;
    this.duration = duration;
  }
}

/** [EN] The animated drawable of one play of a tab's GIF image. [CN] 某个 Tab 的 GIF 图片一次播放的动画 Drawable。 */
class CYLGIFImageDescriptor {
  token: number;
  path: string;
  descriptor: AnimatedDrawableDescriptor;

  constructor(token: number, path: string, descriptor: AnimatedDrawableDescriptor) {
    this.token = token;
    this.path = path;
    this.descriptor = descriptor;
  }
}

/**
 * [EN] The bytes of an image: an http(s) URL (the app needs ohos.permission.INTERNET), else "resource://rawfile/..." or a
 *      rawfile path.
 * [CN] 图片的字节：http(s) 地址（App 需要 ohos.permission.INTERNET），否则为 "resource://rawfile/..." 或 rawfile 路径。
 */
async function cylReadImageBytes(context: Context, path: string): Promise<Uint8Array> {
  if (/^https?:\/\//.test(path)) {
    const request = http.createHttp();
    try {
      const response = await request.request(path, { expectDataType: http.HttpDataType.ARRAY_BUFFER });
      if (response.responseCode < 200 || response.responseCode >= 300) {
        throw new Error(`HTTP status ${response.responseCode}`);
      }
      return new Uint8Array(response.result as ArrayBuffer);
    } finally {
      request.destroy();
    }
  }
  const prefix = 'resource://rawfile/';
  const rawfile = path.startsWith(prefix) ? path.substring(prefix.length) : path.replace(/^\/+/, '');
  return await context.resourceManager.getRawFileContent(rawfile);
}
