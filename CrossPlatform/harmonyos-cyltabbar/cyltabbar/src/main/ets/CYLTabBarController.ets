import { CYLTabBarStyleType, cyl_tabBarStyleModifier, CYLFlatDesignDarkBackgroundColor } from './CYLFlatDesignTabBar';
import { CYLTabBarDefaultHeight } from './CYLConstants';
import { CYLLiquidGlassTokens, CYLLiquidGlassCapsuleModifier, CYLLiquidGlassContainerModifier, CYLLiquidGlassCapsuleEdge } from './CYLLiquidGlass';
import { curves, window, KeyboardAvoidMode } from '@kit.ArkUI';
import { ApplicationStateChangeCallback } from '@kit.AbilityKit';
import { i18n } from '@kit.LocalizationKit';
import { CYLTabBarItemAttributes, CYLTitleOffset } from './CYLTabBarItem';
import { CYLSymbolTabBarItemAttributes } from './CYLTabBarItemSymbolImages';
import { CYLPlusButton, cyl_liquidGlassContentDy, cyl_plusButtonOverhang } from './CYLPlusButton';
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
import { cylFindTab,
  CYL_MORE_SLOT, CYL_PLUS_SLOT, CYLBarSlots, cylBarSlots, cylMirroredInputs, cylPlusSymmetryLayout, cylShownSelection,
  cylTabIndexes,
  cylPlusCentered, cylRowStillPaths, cylSwipeStep, cylSwipeTarget
} from './CYLPlusSymmetry';
import { CYLMoreItem } from './CYLMoreItem';
import { CYLCardFrame, CYLCardInsets, CYLCardRect, cylCardFrame, cylCardRowHeight, cylCardSpace,
  cylAvoidEdges, cylBarHoles, cylBarMoved,
  cylBarShift, cylCardShift, cylBallOverhang } from './CYLTabCard';
import { CYLCardCloser } from './CYLCardCloser';
import { CYLTabCardItem } from './CYLTabCardItem';
import { CYLConfiguredTabBarItem } from './CYLTabBarConfiguration';
import { CYLMoreSheet, CYLMoreSheetTab } from './CYLMoreSheet';
import { cylMoreSheetDecode, cylMoreSheetEligible, cylSheetRowState } from './CYLMoreSheetOrder';
import { cylResetMeans, cylResetTarget, CYL_DEFAULT_TAB_ORDER_STORAGE_KEY, CYLTabOrderStore, cylClearTabOrder, cylCommitTabOrder } from './CYLTabOrderStore';
import { CYLTabOrderPreferences } from './CYLTabOrderPreferences';
import { CYLTabCardSession, CYLTabCardView } from './CYLTabCardView';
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
 *      controller, which hides or shows the bar by tabBarMinimizeBehavior (cyl_hidesTabBarOnScroll).
 * [CN] 向 TabBarController 报告当前页面的滚动（List / Scroll 的 onDidScroll 偏移，vp；> 0 向下），控制器按 tabBarMinimizeBehavior 隐藏或显示 TabBar。
 */
export function cyl_reportScroll(delta: number): void {
  // [EN] A counter in the fraction keeps equal deltas distinct. [CN] 用小数部分的计数区分相同的偏移。
  cylScrollCounter = (cylScrollCounter + 1) % 1000;
  AppStorage.setOrCreate<number>(CYLScrollStorageKey, Math.round(delta) + (delta >= 0 ? 1 : -1) * cylScrollCounter / 10000);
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

const CYL_RESET_TAB_ORDER_STORAGE_KEY: string = 'cyl_resetTabOrder';
const CYL_RESET_TAB_ORDER_TARGET_STORAGE_KEY: string = 'cyl_resetTabOrderTarget';

/** [EN] The card has a layer of its own above the bar, which owns Back; false: an overlay of the pages and the bar. [CN] 卡片位于 TabBar 之上的独立图层（接管返回键）；false：页面与 TabBar 的覆盖层。 */
const CYL_CARD_IN_OWN_LAYER: boolean = true;

/**
 * [EN] -cyl_resetTabOrder: tab bar controllers clear their saved order and show the app's own (docs/More-Sheet.md): every
 *      one on screen without an argument, only those whose `tabOrderStorageKey` is `storageKey` with one. With its sheet
 *      open the saved order is cleared at once, and the bar follows after it closes.
 * [CN] -cyl_resetTabOrder：TabBarController 清除保存的顺序并显示 App 自身顺序（docs/More-Sheet.md）：无参数时为所有存在的控制器，
 *      有参数时只有 `tabOrderStorageKey` 等于 `storageKey` 的控制器。面板打开时立即清除，TabBar 在面板关闭后更新。
 */
export function cyl_resetTabOrder(storageKey?: string): void {
  AppStorage.setOrCreate<string>(CYL_RESET_TAB_ORDER_TARGET_STORAGE_KEY, cylResetTarget(storageKey));
  AppStorage.setOrCreate<number>(CYL_RESET_TAB_ORDER_STORAGE_KEY,
    (AppStorage.get<number>(CYL_RESET_TAB_ORDER_STORAGE_KEY) ?? 0) + 1);
}
/**
 * [EN] UNVERIFIED (static, 2026-12-05). AppStorage key: how much of a page the tab bar covers, in vp (`onBottomOverlayInsetChange`).
 * [CN] 未验证（静态编写，2026-12-05）。AppStorage 键：TabBar 覆盖页面的高度（vp）。
 */
export const CYLBottomOverlayInsetStorageKey: string = 'cyl_bottomOverlayInset';

/**
 * [EN] Shows a tab bar that scrolling hid, after an interruption (a dialog, a push and pop, the page shown again, the app
 *      back in the foreground; iOS -cyl_restoreTabBarAfterInterruption, issue #13). Scrolling right after it (a fling's
 *      inertia) does not hide the bar again; only a new scroll after 600 ms does.
 * [CN] 意外情况（弹窗、push 后 pop、页面重新显示、App 回到前台）后恢复被滚动隐藏的 TabBar（issue #13）。紧随其后的滚动（惯性）
 *      不会再次隐藏，600 毫秒后的新滚动才会。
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
 * [EN] The AppStorage key of the system color mode ('dark' / 'light'); set it from UIAbility.onCreate and
 *      onConfigurationUpdate with cyl_updateColorMode (Dark Mode images, CYLTabBarItemDarkImage).
 * [CN] 系统颜色模式的 AppStorage 键（'dark' / 'light'）；在 UIAbility.onCreate 与 onConfigurationUpdate 中用 cyl_updateColorMode 设置。
 */
export const CYLColorModeStorageKey: string = 'cyl_colorMode';

/** [EN] Records the color mode (ConfigurationConstant.ColorMode: 0 dark, 1 light). [CN] 记录颜色模式（0 深色，1 浅色）。 */
export function cyl_updateColorMode(colorMode: number | undefined): void {
  AppStorage.setOrCreate<string>(CYLColorModeStorageKey, colorMode === 0 ? 'dark' : 'light');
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
 * [EN] One place of the bar: a tab (tabIndex >= 0), the plus button (tabIndex -1) or "More" (CYL_MORE_SLOT).
 * [CN] TabBar 中的一个位置：Tab（tabIndex >= 0）、加号按钮（tabIndex 为 -1）或「更多」（CYL_MORE_SLOT）。
 */
class CYLSlot {
  tabIndex: number = -1;
  key: string = '';

  constructor(tabIndex: number, key: string) {
    this.tabIndex = tabIndex;
    this.key = key;
  }
}

/**
 * [EN] The plus button's place among the selectable pages (its page comes after the tabs). [CN] 加号页面的索引（排在所有 Tab 之后）。
 */
export const CYLPlusButtonPageIndex: number = -1;

/** [EN] The value of `KeyboardAvoidMode.OFFSET_WITH_CARET`: the name is API 14, this module supports 12. [CN] `KeyboardAvoidMode.OFFSET_WITH_CARET` 的值：该名称自 API 14 起提供，而本模块支持 12。 */
const CYLKeyboardAvoidModeOffsetWithCaret: number = 2;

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
  /**
   * [EN] The key of the saved order; '' stores nothing. Declared before the tabs: when both are set together, the tabs' watch
   *      then reads the new key.
   * [CN] 保存顺序的 key；'' 不存储。声明在 Tab 之前：两者同时设置时，Tab 的监听读到的是新 key。
   */
  @Prop @Watch('cylOnOrderKeyChange') tabOrderStorageKey: string = CYL_DEFAULT_TAB_ORDER_STORAGE_KEY;
  /** [EN] CYLTabBarControllerTabBarItemsAttributes; a new array updates the tabs (-updateTabBarItemAtIndex:attributes:). [CN] 新数组即更新 Tab。 */
  @Prop @Watch('cylOnTabsChanged') tabBarItemsAttributes: CYLTabBarItemAttributes[] = [];
  /** [EN] CYLTabBarControllerPlusButton; a new object updates the plus button in place (issue list #7). [CN] 新对象即原地更新加号按钮。 */
  @Prop @Watch('cylOnPlusButtonChange') plusButton: CYLPlusButton | undefined = undefined;
  @Link @Watch('cylOnSelectedIndexChange') selectedIndex: number;
  /**
   * [EN] The rows of the long-press card of a tab (docs/Tab-Card.md); the PlusButton is index -1. Asked at every long press,
   *      after `didLongPress`; an empty list, null or undefined shows no card. While set, lifting the finger of a long press
   *      never selects. "More" has its own rows (the folded tabs) and does not ask.
   * [CN] 某 Tab 长按卡片的各行（docs/Tab-Card.md）；PlusButton 的 index 为 -1。每次长按时在 `didLongPress` 之后询问；空列表、null 或
   *      undefined 不显示卡片。设置后长按抬手不会选中。「更多」使用自己的行（被折叠的 Tab），不询问。
   */
  itemsForLongPress?: (index: number, identifier: string) => CYLTabCardItem[] | null | undefined;
  @State private cylCard: CYLTabCardSession | undefined = undefined;
  // [EN] The card is fading out: it stays, and takes every touch, for 150 ms. [CN] 卡片正在淡出：保留 150 ms 并接收所有触摸。
  @State private cylCardClosing: boolean = false;
  private cylCloser: CYLCardCloser = new CYLCardCloser((task: () => void, delay: number): number => setTimeout(task, delay),
    (timer: number): void => clearTimeout(timer));
  private cylNavSwitch?: () => void;
  private cylUnnamedTitles: string = '';
  /**
   * [EN] Whether the More sheet can reorder (docs/More-Sheet.md); false: it lists the folded tabs and the bar shows the app's
   *      order. Reordering also needs an identifier of its own on every tab.
   * [CN] 「更多」面板是否可重排（docs/More-Sheet.md）；false：只列出被折叠的 Tab，TabBar 显示 App 顺序。重排还要求每个 Tab 有自己的标识。
   */
  @Prop @Watch('cylOnOrderSettingsChange') moreSheetReorderingEnabled: boolean = true;
  /** [EN] Once after each change of the order. [CN] 每次顺序变化后回调一次。 */
  didReorderTabs?: (identifiers: string[]) => void;
  @StorageProp('cyl_resetTabOrder') @Watch('cylOnResetTabOrder') private cylResetToken: number = 0;
  // [EN] The tab indexes in the order shown; empty: the app's order. [CN] 显示顺序中的 Tab 下标；空：App 顺序。
  @State private cylShownTabs: number[] = [];
  @State private cylSheetShown: boolean = false;
  private cylOrderStore: CYLTabOrderStore | undefined = undefined;
  // [EN] From opening the sheet to its finishing step: another one does not open meanwhile. [CN] 从打开面板到收尾完成期间不再打开。
  private cylSheetBusy: boolean = false;
  private cylSheetAppeared: boolean = false;
  // [EN] While the sheet is up: the identifiers it shows, and the row chosen in it. [CN] 面板打开期间：其显示顺序与选中行。
  private cylSheetOrder: string[] = [];
  private cylSheetChosen: string = '';
  private cylSheetChosenIndex: number = -1;
  // [EN] What the watches compare: a parent's re-render hands over equal objects. [CN] 监听时比较的内容：父组件重绘会传入等值的新对象。
  private cylTabsSignature: string = '';
  private cylPlusSignature: string = '';
  // [EN] The pages' place in the window, the status bar's height (vp), and whether the PlusButton's click follows a long press.
  // [CN] 页面区域在窗口中的位置、状态栏高度（vp），以及 PlusButton 的点击是否紧随长按。
  private cylPagesLeft: number = 0;
  private cylPagesTop: number = 0;
  private cylPagesWidth: number = 0;
  private cylPagesHeight: number = 0;
  private cylStatusBarHeight: number = 0;
  private cylPlusLongPressed: boolean = false;
  private cylMoreLongPressed: boolean = false;
  // [EN] This touch fired a long press: its lift then selects nothing while a card supplier is set. [CN] 本次触摸触发过长按：设置了卡片行时抬手不选中。
  private cylTouchLongPressed: boolean = false;
  // [EN] State: an open card's veil follows the bar as it moves. [CN] 状态变量：打开的卡片的蒙层随 TabBar 变化。
  @State private cylBarArea: CYLCardRect = { x: 0, y: 0, width: 0, height: 0 };
  @State private cylRowArea: CYLCardRect = { x: 0, y: 0, width: 0, height: 0 };
  @State private cylPlusArea: CYLCardRect = { x: 0, y: 0, width: 0, height: 0 };
  private cylAppStateCallback: ApplicationStateChangeCallback | undefined = undefined;
  /** [EN] The badge of each tab (-[UIView showBadgeValue:] on its tab button); created when unset. [CN] 每个 Tab 的角标；未设置时自动创建。 */
  @State @Watch('cylOnBadgesChange') badges: CYLBadge[] = [];
  /** [EN] The plus button's badge. [CN] 加号按钮的角标。 */
  @State plusButtonBadge: CYLBadge = new CYLBadge();
  @Prop @Watch('cylOnTabBarHiddenChange') tabBarHidden: boolean = false;
  /** [EN] -setTabBarHidden:animated:: whether hiding and showing slide (true) or jump. [CN] 隐藏与显示是否带滑动动画。 */
  @Prop tabBarHiddenAnimated: boolean = true;
  /** [EN] cyl_tabBarItemSelectedTitleColor / CYLTabBarItemSelectedTitleColor. [CN] 选中标题颜色。 */
  @Prop tintColor: ResourceColor = '#FF8000';
  /** [EN] cyl_tabBarItemTitleColor / CYLTabBarItemTitleColor. [CN] 未选中标题颜色。 */
  @Prop unselectedColor: ResourceColor = '#808080';
  /**
   * [EN] CYLTabBarControllerIconColor: the unselected icon color of every tab without its own `iconColor`; undefined
   *      (default) = the title color. Animated icons with `tint=title` are drawn in it.
   * [CN] 未单独设置 `iconColor` 的 Tab 的未选中图标颜色；未设置（默认）时用标题颜色。`tint=title` 的动效图标以此颜色绘制。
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
  @Prop @Watch('cylReportBottomOverlayInset') tabBarStyleType: CYLTabBarStyleType = CYLTabBarStyleType.Default;
  /**
   * [EN] `-[CYLFlatDesignTabBar barTintColor]`: the FlatDesign bar's tint over its blur; undefined (default) for none.
   * [CN] 扁平样式 TabBar 模糊之上的着色；undefined（默认）表示不着色。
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
  // [EN] First frames of `gifFilePath` files, for rows; files that could not be decoded are not read again.
  // [CN] `gifFilePath` 文件的首帧（供行图标）；无法解码的文件不再重复读取。
  private cylGIFStills: Map<string, image.PixelMap> = new Map();
  private cylGIFFailed: Set<string> = new Set();
  private cylGIFStillLoading: Set<string> = new Set();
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
  /**
   * [EN] The tab selected at launch shows the last frame of its animation instead of playing it (iOS #389); -1 after the first
   *      selection change. A re-tap still plays. Not in FlatDesign, where iOS plays the launch tab. No emulator case checks this.
   * [CN] 启动时选中的 Tab 显示动画最后一帧而不播放（iOS #389）；第一次切换选中后为 -1。再次点击仍会播放。扁平样式除外：iOS 会播放启动时选中的 Tab。没有模拟器用例检查此项。
   */
  @State private cylLaunchIndex: number = -1;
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
   *      index) or on the plus button (CYLPlusButtonPageIndex). "More" reports CYLPlusButtonPageIndex with an empty identifier.
   * [CN] 长按 Tab（其索引）或加号按钮（CYLPlusButtonPageIndex）。「更多」上报 CYLPlusButtonPageIndex 与空标识。
   */
  didLongPress?: (index: number, identifier: string) => void;
  /** [EN] cyl_tabBarItemLongPressDuration (ms), 500 by default. [CN] 长按时长（毫秒），默认 500。 */
  @Prop longPressDuration: number = 500;
  /** [EN] cyl_doubleTapBlock (issue #152): a second tap on a tab within doubleTapInterval. [CN] 在间隔内再次点击同一 Tab。 */
  didDoubleTap?: (index: number, identifier: string) => void;
  /** [EN] cyl_tabBarItemDoubleTapInterval (ms), 300 by default. [CN] 双击间隔（毫秒），默认 300。 */
  @Prop doubleTapInterval: number = 300;
  /** [EN] cyl_swipeToSwitchTabEnabled: swipe the page left / right for the next / previous tab; in right to left the two change places, as iOS. [CN] 左右滑动页面切换到下一个 / 上一个 Tab；右到左布局时两者对调，与 iOS 一致。 */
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
  /** [EN] The tab whose long press just fired: its click is not a tap. [CN] 刚触发长按的 Tab：其 click 不算点击。 */
  private cylLongPressedIndex: number = -2;
  // [EN] A finger is on a bar control: only its long press is followed by a click to ignore. [CN] 手指按在 TabBar 控件上：只有其长按后会跟随需忽略的点击。
  private cylFingerDown: boolean = false;
  private lastTapTime: number = 0;
  /**
   * [EN] CYLTabBarSlideTransitionAnimator: the new page slides in from the side of its tab (duration ms; 0 off).
   * [CN] 新页面从其 Tab 所在一侧滑入（时长毫秒；0 关闭）。
   */
  @Prop slideTransitionDuration: number = 0;
  @State private slideOffset: number = 0;
  @StorageProp('cyl_colorMode') private colorMode: string = 'light';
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
  private cylReportedBottomInset: number = 0;
  /**
   * [EN] UNVERIFIED (static, 2026-12-05). With FlatDesign and Liquid Glass the pages reach under the bar (as Android's
   *      `drawsPagesUnderTabBar`); this reports `bottomOverlayInset`, how much of a page the bar covers in vp (0 with the classic
   *      style or while the bar is hidden). Use it as the bottom padding of a list's content.
   * [CN] 未验证（静态编写，2026-12-05）。扁平样式与液态玻璃下页面延伸到 TabBar 下方（与 Android 的 `drawsPagesUnderTabBar` 一致）；
   *      回调 `bottomOverlayInset`：TabBar 覆盖页面的高度（vp；经典样式或 TabBar 隐藏时为 0）。用作列表内容的底部内边距。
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
   * [EN] The Liquid Glass lens (iOS 26): its position in slots (fractional while it slides or follows a finger), its stretch
   *      along the motion (jelly), and how much it is lifted (pressed or dragged). Separate layers: no tab node is rebuilt.
   * [CN] 液态玻璃的镜片（iOS 26）：以槽位计的位置（滑动或跟随手指时为小数）、沿运动方向的拉伸（果冻效果）与抬起程度（按压或拖动）。
   *      独立图层：不重建任何 Tab 节点。
   */
  @State private glassLensPosition: number = -1;
  @State private glassLensStretch: number = 1;
  @State private glassLensLift: number = 0;
  private glassDragging: boolean = false;
  /** [EN] A finger is down on the capsule; pan updates after it lifts are ignored. [CN] 手指按在胶囊上；抬起后的拖动更新被忽略。 */
  private glassTouchActive: boolean = false;
  @StorageProp('cyl_scrollDelta') @Watch('cylOnScroll') private scrollDelta: number = 0;
  @StorageProp('cyl_restoreTabBar') @Watch('cylRestoreFromScroll') private restoreToken: number = 0;
  /** [EN] Scrolls until this time do not hide the bar (after a restore). [CN] 在此时间前的滚动不会隐藏 TabBar（恢复之后）。 */
  private cylIgnoreScrollUntil: number = 0;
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
   *      attributes again, which takes the fill from the Liquid Glass capsule.
   * [CN] 问题清单 #63、#64：TabBar 的内容不绘制、不接收触摸，也不在无障碍树中；布局中的位置保留。它作用于容器与 Row 之间的节点：容器的可见性变化会触发其滑动动画，
   *      而 Row 上的变化会重新写入 Row 的属性，使液态玻璃胶囊失去填充色。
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
    //      shows a scroll-hidden bar again; its going away is not.
    // [CN] 与 iOS 相同（UIKeyboardWillShowNotification）：键盘弹出是一次打断，会重新显示被滚动隐藏的 TabBar；键盘收起不算打断。
    if (height > 0 && !this.cylKeyboardShown && this.scrollHidden) {
      this.cylRestoreFromScroll();
    }
    const shown = height > 0;
    // [EN] The card is anchored on the bar, which the keyboard hides: it closes, and so does the sheet (its order is still applied).
    // [CN] 卡片以 TabBar 定位，而键盘会隐藏 TabBar：卡片关闭，面板同样关闭（其顺序仍会应用）。
    if (shown && !this.cylKeyboardShown) {
      this.cylCloseCard();
      this.cylHideSheet();
    }
    this.cylKeyboardShown = shown;
    this.cylKeyboardMovesPage = this.cylReadKeyboardMovesPage();
    this.keyboardCoversTabBar = shown && !this.cylKeyboardMovesPage;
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
      const mode: number = this.getUIContext().getKeyboardAvoidMode();
      return mode === KeyboardAvoidMode.OFFSET || mode === CYLKeyboardAvoidModeOffsetWithCaret;
    } catch (error) {
      return true;
    }
  }

  @Builder
  cylEmptyPage(index: number, identifier: string) {
  }

  aboutToAppear(): void {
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
    this.cylLaunchIndex = this.tabBarStyleType === CYLTabBarStyleType.FlatDesign ? -1 : this.selectedIndex;
    this.cylGIFPlayback.loops = this.tabBarItemAnimationLoops;
    this.cylLoadGIFImages();
    this.cylAddMissingBadges();
    this.plusButtonBadge.eventPoster = (name: string, info: Record<string, Object>): void => {
      this.cylLifecycle?.registry.postLifecycleEvent(name, info);
    };
    this.cylObserveKeyboard();
    this.cylObserveCardSurroundings();
    this.cylTabsSignature = this.cylSignatureOfTabs();
    this.cylUnnamedTitles = this.cylTitlesWithoutIdentifier();
    this.cylPlusSignature = this.cylSignatureOfPlusButton();
    const orderContext = this.getUIContext().getHostContext();
    if (orderContext !== undefined) {
      this.cylOrderStore = new CYLTabOrderStore(new CYLTabOrderPreferences(orderContext));
    }
    // [EN] The saved order is in place before the first layout. [CN] 首次布局前应用保存的顺序。
    this.cylLoadOrder();
    // [EN] The Liquid Glass lens starts on the selected slot. [CN] 液态玻璃镜片从选中槽位开始。
    this.glassLensPosition = this.cylGlassSelectedSlot();
    this.cylLifecycle.aboutToAppear();
    cylActiveLifecycle = this.cylLifecycle;
  }

  aboutToDisappear(): void {
    // [EN] The callbacks registered through cyl_addTabBarControllerDeallocCallback run here. [CN] 通过 cyl_addTabBarControllerDeallocCallback 登记的回调在此运行。
    this.cylCloser.dispose();
    this.cylStopObservingCardSurroundings();
    this.cylLifecycle?.aboutToDisappear();
    if (cylActiveLifecycle === this.cylLifecycle) {
      cylActiveLifecycle = undefined;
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
    let behavior = this.tabBarMinimizeBehavior;
    if (this.hidesTabBarOnScroll && (behavior === CYLTabBarMinimizeBehavior.Never || behavior === CYLTabBarMinimizeBehavior.Automatic)) {
      behavior = CYLTabBarMinimizeBehavior.OnScrollDown;
    }
    if (behavior === CYLTabBarMinimizeBehavior.Never || behavior === CYLTabBarMinimizeBehavior.Automatic) {
      this.scrollHidden = false;
      return;
    }
    const delta = this.scrollDelta;
    if (Math.abs(delta) < 2) {
      return;
    }
    const down = delta > 0;
    const hidden = behavior === CYLTabBarMinimizeBehavior.OnScrollDown ? down : !down;
    if (hidden && Date.now() < this.cylIgnoreScrollUntil) {
      return;
    }
    this.cylSetScrollHidden(hidden);
  }

  private cylSetScrollHidden(hidden: boolean): void {
    if (this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass) {
      // [EN] Liquid Glass minimizes into a ball instead of leaving the screen (iOS 26). [CN] 液态玻璃缩小成球，而不是离开屏幕（iOS 26）。
      this.cylSetGlassCollapsed(hidden);
      return;
    }
    if (this.scrollHidden === hidden) {
      return;
    }
    // [EN] As for tabBarHidden and the keyboard: no card over a bar that leaves the screen. [CN] 与 tabBarHidden 和键盘相同：TabBar 离开屏幕时不保留卡片。
    if (hidden) {
      this.cylCloseCard();
    }
    this.scrollHidden = hidden;
    if (this.tabBarVisibilityDidChange !== undefined) {
      this.tabBarVisibilityDidChange(!hidden);
    }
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
    this.getUIContext().animateTo({ duration: CYLLiquidGlassTokens.MORPH_DURATION, curve: Curve.EaseInOut }, () => {
      this.glassCollapsed = collapsed;
    });
  }

  /** [EN] The slot position of the selected tab or plus button. [CN] 选中 Tab 或加号按钮的槽位序号。 */
  private cylGlassSelectedSlot(): number {
    return Math.max(0, this.cylSlots().findIndex((slot: CYLSlot) => slot.tabIndex === this.cylShownSelected()));
  }

  /**
   * [EN] Slides the lens to the selected slot like liquid: it stretches along the motion at once, travels on a spring and
   *      settles back to round (iOS 26 tab bar lens).
   * [CN] 像液体一样把镜片滑到选中槽位：先沿运动方向拉伸，再以弹簧曲线移动，最后回弹成圆（iOS 26 TabBar 镜片）。
   */
  private cylGlassMoveLens(): void {
    if (this.tabBarStyleType !== CYLTabBarStyleType.LiquidGlass || this.glassDragging) {
      return;
    }
    const target = this.cylGlassSelectedSlot();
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

  /** [EN] The slot under a finger at x (vp, inside the capsule). [CN] 胶囊内 x 处（vp）手指下的槽位。 */
  private cylGlassSlotAt(x: number): number {
    const widths = this.cylSlotWidths();
    const inRow = x - this.cylEdgeInsets().left;
    let center = (widths[0] ?? 0) / 2;
    for (let i = 0; i + 1 < widths.length; i++) {
      const next = center + (widths[i] + widths[i + 1]) / 2;
      if (inRow < next) {
        return Math.max(0, i + (inRow - center) / Math.max(1, next - center));
      }
      center = next;
    }
    return Math.max(0, widths.length - 1);
  }

  /** [EN] The lens follows the finger, lifted, then snaps to the slot it ends on and selects it (iOS 26 drag). [CN] 镜片抬起并跟随手指，松手后吸附到所在槽位并选中（iOS 26 拖动）。 */
  private cylGlassDragUpdate(x: number): void {
    if (this.tabBarStyleType !== CYLTabBarStyleType.LiquidGlass || this.glassCollapsed || !this.glassTouchActive) {
      return;
    }
    this.glassDragging = true;
    this.glassLensPosition = this.cylGlassSlotAt(x);
  }

  private cylGlassDragEnd(): void {
    if (!this.glassDragging) {
      return;
    }
    this.glassDragging = false;
    this.glassTouchActive = false;
    const slot = this.cylSlots()[Math.round(this.glassLensPosition)];
    this.cylGlassLift(false);
    const heldForRows = this.itemsForLongPress !== undefined && this.cylTouchLongPressed;
    if (!heldForRows && this.cylCard === undefined && !this.cylSheetShown && slot !== undefined && slot.tabIndex >= 0 && slot.tabIndex !== this.selectedIndex
      && this.tabBarItemsAttributes[slot.tabIndex].enabled !== false) {
      this.cylTap(slot.tabIndex);
    }
    // [EN] Always settle on the real selection (a refused tab, or the plus button, sends the lens back). [CN] 总是回到实际选中项（被拒绝的 Tab 或加号按钮会让镜片返回）。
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
          x: this.cylEdgeInsets().left + this.cylSlotLeftAt(this.glassLensPosition) - 4,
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

  /** [EN] `itemEdgeInsets`, both sides the larger while the PlusButton is centered. [CN] `itemEdgeInsets`；PlusButton 居中时两侧取较大值。 */
  private cylEdgeInsets(): CYLEdgeInsets {
    const insets = this.itemEdgeInsets;
    const larger = Math.max(insets.left, insets.right);
    return this.cylKeepsItemsSymmetric() && cylPlusCentered(this.cylBar().slots) ? { top: insets.top, left: larger, bottom: insets.bottom, right: larger } : insets;
  }

  /** [EN] The width the slots share: the expanded capsule's, or the bar's, less the item edge insets. [CN] 各槽位共享的宽度：展开态胶囊或 TabBar 宽度减去两端留白。 */
  private cylRowWidth(): number {
    const margins = this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? 2 * CYLLiquidGlassTokens.BAR_SIDE_MARGIN : 0;
    const insets = this.cylEdgeInsets();
    return this.glassWidth - margins - insets.left - insets.right;
  }

  /** [EN] A tab title's width (vp) on one line, the wider of its two states, so selecting never moves the slots. [CN] Tab 标题单行宽度（取两种状态中较宽者，选中时槽位不移动）。 */
  private cylTabTitleWidth(index: number): number {
    const item = this.tabBarItemsAttributes[index];
    return this.cylTitlesWidth([item?.title, item?.selectedTitle]);
  }

  private cylTitlesWidth(titles: (ResourceStr | undefined)[]): number {
    let width = 0;
    for (const title of titles) {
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
    let titles: number[] = this.cylSlots().map((slot: CYLSlot) => {
      if (slot.tabIndex === CYL_MORE_SLOT) {
        return this.cylTitlesWidth([CYLLocalizedString('更多')]);
      }
      return slot.tabIndex >= 0 ? this.cylTabTitleWidth(slot.tabIndex) : -1;
    });
    let icons: number[] = this.cylSlots().map((slot: CYLSlot) => {
      if (slot.tabIndex === CYL_MORE_SLOT) {
        return this.imageSize;
      }
      return slot.tabIndex >= 0 && !this.cylHidesIcon(slot.tabIndex) ? this.cylIconHeight(slot.tabIndex) : 0;
    });
    // [EN] A centered PlusButton: both sides get the same widths. [CN] PlusButton 居中时两侧宽度相同。
    if (this.cylKeepsItemsSymmetric()) {
      const slots: number[] = this.cylSlots().map((slot: CYLSlot) => slot.tabIndex);
      titles = cylMirroredInputs(titles, slots);
      icons = cylMirroredInputs(icons, slots);
    }
    return cylTabSlotWidths(titles, icons, Math.max(1, this.cylRowWidth()));
  }

  /** [EN] The width at a slot position; between two slots (a dragged lens) in proportion. [CN] 槽位位置处的宽度；两槽位之间按比例插值。 */
  private cylSlotWidthAt(position: number): number {
    const widths = this.cylSlotWidths();
    const at = Math.max(0, Math.min(widths.length - 1, position));
    const low = Math.floor(at);
    const high = Math.min(widths.length - 1, low + 1);
    return (widths[low] ?? 0) + ((widths[high] ?? 0) - (widths[low] ?? 0)) * (at - low);
  }

  /** [EN] The left edge of a slot position, from the row's start. [CN] 槽位位置相对行起点的左边缘。 */
  private cylSlotLeftAt(position: number): number {
    const widths = this.cylSlotWidths();
    const at = Math.max(0, Math.min(widths.length - 1, position));
    const low = Math.floor(at);
    let left = 0;
    for (let i = 0; i < low; i++) {
      left += widths[i];
    }
    return left + (widths[low] ?? 0) * (at - low);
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

  /**
   * [EN] Minimized: the selected slot moves from its place to the capsule's center (the row stays centered on the capsule),
   *      and down by half a title line once the title has faded. [CN] 缩小后：选中槽位从原位平移到胶囊中心，标题淡出后再下移半个标题行高。
   */
  private cylGlassSlotTranslate(slotTabIndex: number): TranslateOptions {
    if (!this.cylGlassMinimized() || slotTabIndex !== this.cylShownSelected()) {
      return { x: 0, y: 0 };
    }
    const position = this.cylSlots().findIndex((slot: CYLSlot) => slot.tabIndex === slotTabIndex);
    let total = 0;
    this.cylSlotWidths().forEach((width: number) => {
      total += width;
    });
    return {
      x: total / 2 - this.cylSlotLeftAt(position) - this.cylSlotWidthAt(position) / 2,
      y: CYLLiquidGlassTokens.COLLAPSED_ICON_DY,
    };
  }

  /** [EN] Minimized, only the selected slot shows; the others vanish at once, outside the morph. [CN] 缩小后只显示选中槽位，其他槽位立即消失。 */
  private cylGlassSlotVisible(slotTabIndex: number): boolean {
    return !this.cylGlassMinimized() || slotTabIndex === this.cylShownSelected();
  }

  /** [EN] A tab change from code is an interruption too (issue #13). [CN] 代码切换 Tab 也视为意外情况。 */
  cylOnSelectedIndexChange(): void {
    this.cylLaunchIndex = -1;
    this.cylGlassMoveLens();
    this.cylRestoreFromScroll();
  }

  /** [EN] setTabBarHidden(false) shows the bar, also when scrolling had hidden it. [CN] setTabBarHidden(false) 也会恢复被滚动隐藏的 TabBar。 */
  cylOnTabBarHiddenChange(): void {
    this.cylCloseCard();
    this.cylReportBottomOverlayInset();
    if (!this.tabBarHidden) {
      this.cylRestoreFromScroll();
    }
  }

  /** [EN] cyl_restoreTabBar and other interruptions: show the bar, ignore the next 600 ms of scrolling. [CN] 恢复 TabBar。 */
  cylRestoreFromScroll(): void {
    this.cylIgnoreScrollUntil = Date.now() + 600;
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
      if (index >= 0) {
        this.cylSelect(index);
      }
    } else {
      const index = Number.parseInt(request, 10);
      if (index >= 0 && index < this.tabBarItemsAttributes.length) {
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
    this.cylHaptic();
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
    const order = this.cylOrderNow();
    if (previous >= 0) {
      animation.cyl_toRight = order.indexOf(index) > order.indexOf(previous);
      animation.cyl_playDeselectAnimationWithTabButton(this.cylButtonView(previous));
    }
    animation.cyl_fromLeft = previous >= 0 && order.indexOf(previous) < order.indexOf(index);
    animation.cyl_playSelectAnimationWithTabButton(this.cylButtonView(index));
  }

  private cylLastBadgeValues: string[] = [];

  /**
   * [EN] A badge for every tab, also for tabs added later; each posts cyl.badge.didShow / didClear to the observers of this
   *      controller and of LifecycleCenter. [CN] 每个 Tab（含后来添加的）都有角标，并向本控制器与 LifecycleCenter 的观察者发送事件。
   */
  private cylAddMissingBadges(): void {
    while (this.badges.length < this.tabBarItemsAttributes.length) {
      this.badges.push(new CYLBadge());
    }
    const poster: (name: string, info: Record<string, Object>) => void = (name: string, info: Record<string, Object>): void => {
      this.cylLifecycle?.registry.postLifecycleEvent(name, info);
    };
    this.badges.forEach((badge: CYLBadge) => {
      badge.eventPoster = poster;
    });
  }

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
    this.cylTapFeedback(index);
    const previous = this.selectedIndex;
    this.cylPlayTabButtonAnimation(index, previous);
    this.cylSelect(index);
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
    const order = this.cylOrderNow();
    const from = Math.max(0, order.indexOf(this.selectedIndex));
    this.cylSelect(order[(from + step + count) % count]);
  }

  cylSelect(index: number): void {
    // [EN] A later choice wins over a row the closing sheet still holds. [CN] 之后的选择优先于正在关闭的面板中待选的行。
    this.cylSheetChosenIndex = -1;
    const identifier = this.cylIdentifier(index);
    if (this.shouldSelect !== undefined && !this.shouldSelect(index, identifier)) {
      return;
    }
    if (!this.loggedIn && this.loginRequiredTabBarItemIdentifiers.indexOf(identifier) >= 0) {
      if (this.presentLogin !== undefined) {
        this.presentLogin(index, identifier, (loggedIn: boolean) => {
          if (loggedIn) {
            if (this.loginStateDidChange !== undefined) {
              this.loginStateDidChange(true);
            }
            this.cylTakeParentUpdate();
            // [EN] The tab is looked up again, as the app may have changed the tabs; -1, the PlusButton, has no place to look up. [CN] App 可能已修改 Tab，重新查找；-1（PlusButton）无需查找。
            const at = index >= 0 ? cylFindTab(this.cylAppIdentifiers(), index, identifier) : index;
            if (index < 0 || at >= 0) {
              this.cylDoSelect(at, identifier);
            }
          }
        });
      }
      return;
    }
    this.cylDoSelect(index, identifier);
  }

  /**
   * [EN] After a login: the app may set new tabs in the same task as completion(true) or in loginStateDidChange. `animateTo`
   *      takes the parent's state into this controller's properties at once, so the lookup that follows reads the new tabs.
   * [CN] 登录之后：App 可能在调用 completion(true) 的同一任务或 loginStateDidChange 中设置新的 Tab。`animateTo` 立即将父组件状态写入本控制器的属性，随后的查找读到新的 Tab。
   */
  private cylTakeParentUpdate(): void {
    this.getUIContext().animateTo({ duration: 0 }, () => {});
  }

  /**
   * [EN] Right to left of the app: its language, or the system language when the app follows it ('default').
   * [CN] 应用是否为右到左：取应用语言；应用跟随系统（'default'）时取系统语言。
   */
  private cylRightToLeft(): boolean {
    try {
      const preferred = i18n.System.getAppPreferredLanguage();
      return i18n.isRTL(preferred === 'default' ? i18n.System.getSystemLanguage() : preferred);
    } catch (error) {
      return false;
    }
  }

  private cylDoSelect(index: number, identifier: string): void {
    // [EN] A tab change is an interruption: the bar comes back (issue #13). [CN] 切换 Tab 视为意外情况：TabBar 恢复。
    if (index !== this.selectedIndex) {
      this.cylRestoreFromScroll();
    }
    if (this.slideTransitionDuration > 0 && index !== this.selectedIndex && index >= 0 && this.selectedIndex >= 0) {
      const order = this.cylOrderNow();
      // [EN] The new page comes in from the side the swipe moves toward: the other side in right to left, as iOS. [CN] 新页面从滑动的方向一侧进入：右到左布局时为另一侧，与 iOS 一致。
      this.slideOffset = (order.indexOf(index) > order.indexOf(this.selectedIndex)) !== this.cylRightToLeft() ? 100 : -100;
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

  /** [EN] A local `gifFilePath` without its options. [CN] 本地 `gifFilePath` 去掉选项。 */
  private cylGIFFile(path: string): string {
    return path.startsWith('http') ? path : cylRiveFileAndOptions(path)[0];
  }

  /** [EN] Decodes the GIF images of every tab (normal and selected). [CN] 解码所有 Tab 的 GIF 图片（普通与选中）。 */
  private cylLoadGIFImages(): void {
    cylRowStillPaths(this.tabBarItemsAttributes.map((item: CYLTabBarItemAttributes) => item.gifFilePath === undefined
      ? undefined : this.cylGIFFile(item.gifFilePath)), this.cylFolds()).forEach((path: string) => {
      this.cylLoadGIFStill(path);
    });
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

  /** [EN] Decodes the first frame only. [CN] 只解码首帧。 */
  private async cylLoadGIFStill(path: string): Promise<void> {
    if (this.cylGIFStills.has(path) || this.cylGIFFailed.has(path) || this.cylGIFStillLoading.has(path)) {
      return;
    }
    this.cylGIFStillLoading.add(path);
    try {
      const bytes = await cylReadImageBytes(getContext(this), path);
      const source = image.createImageSource(bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength));
      let still: image.PixelMap | undefined = undefined;
      try {
        try {
          still = await source.createPixelMap();
        } finally {
          // [EN] Also when the still cannot be decoded (a corrupt file). [CN] 无法解码静态图时（文件损坏）同样释放。
          await source.release();
        }
      } catch (error) {
        // [EN] A still that was decoded before the failure is not kept. [CN] 失败前已解码的静态图不保留。
        still?.release();
        throw error as Error;
      }
      this.cylGIFStills.set(path, still);
      this.cylGIFRevision++;
    } catch (error) {
      this.cylGIFFailed.add(path);
      console.warn(`CYLTabBarController: the GIF image ${path} could not be decoded: ${(error as Error).message}`);
    } finally {
      this.cylGIFStillLoading.delete(path);
    }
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
      } catch (error) {
        // [EN] Frames decoded before the failure are not kept. [CN] 失败前已解码的帧不保留。
        for (const frame of frames) {
          try {
            await frame.release();
          } catch (releaseError) {
            // [EN] Best effort: keep releasing the rest. [CN] 尽力释放：继续释放其余帧。
          }
        }
        throw error as Error;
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
    if (this.cylIsDarkBar()) {
      if (selected && item.darkSelectedImage !== undefined) {
        return item.darkSelectedImage;
      }
      if (!selected && item.darkImage !== undefined) {
        return item.darkImage;
      }
    }
    return selected ? (item.selectedImage ?? item.image) : item.image;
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
    const position = this.cylShownPosition(index, index);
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
    return this.cylBar().slots.map((index: number) => {
      if (index === CYL_PLUS_SLOT) {
        return new CYLSlot(index, 'plus');
      }
      return new CYLSlot(index, index === CYL_MORE_SLOT ? 'more' : `tab-${index}`);
    });
  }

  private cylKeepsItemsSymmetric(): boolean {
    return this.plusButton !== undefined && this.plusButton.keepsItemsSymmetric !== false;
  }

  /** [EN] The slots and the tabs under "More" (CYLPlusSymmetry.ts). [CN] 槽位与「更多」下的 Tab。 */
  private cylBar(): CYLBarSlots {
    return cylBarSlots(this.cylOrderNow(), this.plusButton !== undefined,
      this.cylKeepsItemsSymmetric(), this.plusButton?.index);
  }

  /** [EN] A saved order shows only on a bar that folds. [CN] 仅在有折叠的 TabBar 上使用保存的顺序。 */
  private cylOrderNow(): number[] {
    const count = this.tabBarItemsAttributes.length;
    if (this.cylShownTabs.length !== count || !this.cylFolds()) {
      return cylTabIndexes(count);
    }
    return this.cylShownTabs;
  }

  private cylFolds(): boolean {
    return this.cylKeepsItemsSymmetric() && cylPlusSymmetryLayout(this.tabBarItemsAttributes.length, null).more.length > 0;
  }

  private cylAppIdentifiers(): string[] {
    return this.tabBarItemsAttributes.map((item: CYLTabBarItemAttributes, i: number) => this.cylIdentifier(i));
  }

  /** [EN] Every tab has an identifier the app gave, none repeated. [CN] 每个 Tab 都有 App 提供且不重复的标识。 */
  private cylReorderable(): boolean {
    return this.moreSheetReorderingEnabled && cylMoreSheetEligible(this.tabBarItemsAttributes.map(
      (item: CYLTabBarItemAttributes) => (item as CYLConfiguredTabBarItem).cylIdentifierFilled ? undefined : item.identifier));
  }

  private cylLoadOrder(): void {
    if (!this.cylReorderable()) {
      this.cylShownTabs = [];
      this.cylGlassMoveLens();
      return;
    }
    const app = this.cylAppIdentifiers();
    // [EN] With no key only the bar holds the order, so tabs set again show the app's own. [CN] 无 key 时重新设置 Tab 即显示 App 顺序。
    this.cylShowOrder(this.tabOrderStorageKey.length > 0
      ? cylMoreSheetDecode(this.cylOrderStore?.savedOrder(this.tabOrderStorageKey), app, 1) : app);
  }

  private cylShowOrder(identifiers: string[]): void {
    const app = this.cylAppIdentifiers();
    this.cylShownTabs = identifiers.map((identifier: string) => app.indexOf(identifier));
    this.cylGlassMoveLens();
  }

  private cylShownIdentifiers(): string[] {
    const app = this.cylAppIdentifiers();
    return this.cylShownTabs.length === app.length ? this.cylShownTabs.map((index: number) => app[index]) : app;
  }

  private cylSignatureOfTabs(): string {
    return JSON.stringify(this.tabBarItemsAttributes.map((item: CYLTabBarItemAttributes, i: number) =>
      [this.cylIdentifier(i), (item as CYLConfiguredTabBarItem).cylIdentifierFilled === true]));
  }

  private cylSignatureOfPlusButton(): string {
    const plus = this.plusButton;
    return plus === undefined ? '' : `${plus.keepsItemsSymmetric !== false}|${plus.index}`;
  }

  private cylTitlesWithoutIdentifier(): string {
    return JSON.stringify(this.tabBarItemsAttributes.map((item: CYLTabBarItemAttributes) =>
      (item as CYLConfiguredTabBarItem).cylIdentifierFilled || item.identifier === undefined ? cyl_textOf(item.title) : ''));
  }

  /** [EN] Only other tabs (their count or identifiers) close anything, and for tabs without identifiers a new title closes the "More" card; new titles and images just show. [CN] 仅当 Tab 数量或标识变化时关闭，无标识的 Tab 换标题时关闭「更多」卡片；新标题与图片直接显示。 */
  cylOnTabsChanged(): void {
    this.cylAddMissingBadges();
    this.cylLoadGIFImages();
    const signature = this.cylSignatureOfTabs();
    // [EN] Without identifiers, other titles mean other tabs: the "More" card's rows are those tabs and fixed, so it closes.
    // [CN] 无标识时标题变化即视为换了 Tab：「更多」卡片的行即这些 Tab 且固定不变，因此关闭。
    const titles = this.cylTitlesWithoutIdentifier();
    if (titles !== this.cylUnnamedTitles) {
      this.cylUnnamedTitles = titles;
      if (this.cylCard?.onMore ?? false) {
        this.cylCloseCard();
      }
    }
    if (signature === this.cylTabsSignature) {
      return;
    }
    this.cylTabsSignature = signature;
    this.cylCloseCard();
    this.cylDropSheet();
    this.cylLoadOrder();
  }

  /** [EN] The sheet's reorder is still applied: the tabs did not change. [CN] 面板中的重排仍会应用：Tab 未变化。 */
  cylOnPlusButtonChange(): void {
    const signature = this.cylSignatureOfPlusButton();
    if (signature === this.cylPlusSignature) {
      return;
    }
    this.cylPlusSignature = signature;
    this.cylCloseCard();
    this.cylHideSheet();
    this.cylLoadGIFImages();
    this.cylGlassMoveLens();
  }

  cylOnOrderSettingsChange(): void {
    this.cylCloseCard();
    this.cylDropSheet();
    this.cylLoadOrder();
  }

  /** [EN] An empty key only stops the saving: the bar keeps the order it shows. [CN] 空 key 只停止保存：TabBar 保持当前顺序。 */
  cylOnOrderKeyChange(): void {
    if (this.tabOrderStorageKey.length > 0) {
      this.cylOnOrderSettingsChange();
    }
  }

  /** [EN] Closes the sheet without applying its order; a row already chosen is still selected. [CN] 关闭面板且不应用其顺序；已选中的行仍会选中。 */
  private cylDropSheet(): void {
    this.cylSheetOrder = [];
    this.cylHideSheet();
  }

  /**
   * [EN] Closes the sheet. One that was never built (shown and hidden within a frame) reports no `onDisappear`: finish here.
   * [CN] 关闭面板。从未构建的面板（同一帧内显示又隐藏）不会回调 `onDisappear`：在此收尾。
   */
  private cylHideSheet(): void {
    this.cylSheetShown = false;
    if (this.cylSheetBusy && !this.cylSheetAppeared) {
      this.cylFinishSheet();
    }
  }

  private cylReportOrder(identifiers: string[]): void {
    if (this.didReorderTabs !== undefined) {
      this.didReorderTabs(identifiers);
    }
  }

  cylOnResetTabOrder(): void {
    if (cylResetMeans(AppStorage.get<string>(CYL_RESET_TAB_ORDER_TARGET_STORAGE_KEY) ?? '', this.tabOrderStorageKey)) {
      this.cyl_resetTabOrder();
    }
  }

  cyl_resetTabOrder(): void {
    this.cylCloseCard();
    const app = this.cylAppIdentifiers();
    const eligible = cylMoreSheetEligible(this.tabBarItemsAttributes.map(
      (item: CYLTabBarItemAttributes) => (item as CYLConfiguredTabBarItem).cylIdentifierFilled ? undefined : item.identifier));
    const store = this.cylOrderStore;
    if (store === undefined) {
      return;
    }
    const shown = this.cylSheetBusy && this.cylSheetOrder.length > 0 ? this.cylSheetOrder : this.cylShownIdentifiers();
    if (!eligible) {
      store.save(null, this.tabOrderStorageKey);
      return;
    }
    const busy = this.cylSheetBusy;
    // [EN] The order is in place before the report: a reset made inside `didReorderTabs` then finds nothing to do.
    // [CN] 上报前先应用顺序：`didReorderTabs` 内发起的还原因此无事可做。
    cylClearTabOrder(store, this.tabOrderStorageKey, shown, app, (identifiers: string[]) => {
      if (busy) {
        this.cylSheetOrder = identifiers;
      } else {
        this.cylShowOrder(identifiers);
      }
    }, (identifiers: string[]) => this.cylReportOrder(identifiers));
    if (busy) {
      // [EN] The sheet closes, and the bar follows after it is gone. [CN] 面板关闭，消失后 TabBar 更新。
      this.cylHideSheet();
    }
  }

  private cylOpenSheet(): void {
    if (this.cylSheetBusy || this.cylKeyboardShown || !this.cylFolds()) {
      return;
    }
    if (!this.cylReorderable()) {
      console.debug(`CYLTabBarController: the More sheet is a plain list: ${this.moreSheetReorderingEnabled
        ? 'a tab has no identifier of its own, or two share one' : 'moreSheetReorderingEnabled is false'}`);
    }
    this.cylSheetBusy = true;
    this.cylSheetChosen = '';
    this.cylSheetChosenIndex = -1;
    this.cylSheetOrder = this.cylShownIdentifiers();
    this.cylSheetShown = true;
  }

  /** [EN] A row's title: the tab's, else the identifier the app gave. [CN] 行标题：Tab 标题，否则 App 提供的标识。 */
  private cylRowTitle(index: number): string {
    const item = this.tabBarItemsAttributes[index];
    const title = cyl_textOf(item.title);
    return title.length > 0 ? title : ((item as CYLConfiguredTabBarItem).cylIdentifierFilled ? '' : (item.identifier ?? ''));
  }

  /** [EN] What the reader says for a row without a title. [CN] 无标题行的朗读名称。 */
  private cylRowSpokenName(index: number): string {
    return CYLLocalizedString('Tab, %1$@ of %2$@', index + 1, this.tabBarItemsAttributes.length);
  }

  /** [EN] A row's icon; a GIF shows its first frame. [CN] 行图标；GIF 显示第一帧。 */
  private cylRowImage(index: number): ResourceStr | PixelMap | undefined {
    const item = this.tabBarItemsAttributes[index];
    const path: ResourceStr | undefined = item.gifFilePath ?? item.imageURL ?? item.image;
    if (item.gifFilePath === undefined && !cylIsGIFImagePath(path)) {
      return path;
    }
    return item.gifFilePath === undefined ? this.cylGIFFrames.get(path as string)?.frames[0]
      : this.cylGIFStills.get(this.cylGIFFile(item.gifFilePath));
  }

  private cylSheetTabs(): CYLMoreSheetTab[] {
    return this.tabBarItemsAttributes.map((item: CYLTabBarItemAttributes, i: number) => {
      const tab = new CYLMoreSheetTab();
      tab.index = i;
      tab.identifier = this.cylIdentifier(i);
      tab.title = this.cylRowTitle(i);
      tab.spokenName = this.cylRowSpokenName(i);
      tab.image = this.cylRowImage(i);
      tab.showsDot = this.badges[i]?.isShowBadge() ?? false;
      tab.badgeText = badgeAccessibilityText(this.badges[i]);
      tab.enabled = item.enabled !== false;
      tab.badge = this.badges[i];
      tab.imageKey = `${JSON.stringify(item.gifFilePath ?? item.imageURL ?? item.image)}${tab.image === undefined ? '' : '+'}`;
      return tab;
    });
  }

  /** [EN] Changes whenever a row of the open sheet would look different. [CN] 打开的面板中任一行外观变化时随之变化。 */
  private cylSheetRevision(): string {
    // [EN] Read so that a decoded first frame redraws too. [CN] 读取它使解码出首帧后也重绘。
    const decoded = this.cylGIFRevision;
    return `${decoded} ${this.cylSheetTabs().map((tab: CYLMoreSheetTab) => cylSheetRowState(tab.title, tab.spokenName, tab.imageKey,
      tab.showsDot, tab.badgeText, tab.enabled)).join()}`;
  }

  private cylSheetMoved(next: string[]): void {
    const store = this.cylOrderStore;
    // [EN] A sheet that is closing takes no more moves: its tabs or key may be gone. [CN] 正在关闭的面板不再接受移动：Tab 或 key 可能已变化。
    if (store === undefined || !this.cylSheetShown) {
      return;
    }
    // [EN] Taken before the report: a reset made inside `didReorderTabs` stays. [CN] 上报前先记录：`didReorderTabs` 内的还原保持有效。
    cylCommitTabOrder(store, this.tabOrderStorageKey, this.cylSheetOrder, next, this.cylAppIdentifiers(),
      (identifiers: string[]) => {
        this.cylSheetOrder = identifiers.slice();
        this.cylReportOrder(identifiers);
      });
  }

  /**
   * [EN] The one finishing step, however the sheet closed, once it is gone: the bar takes the new order, then a chosen row is
   *      selected as a folded tab is (no `didSelectControl`: no tab button was tapped).
   * [CN] 无论以何种方式关闭，面板消失后只执行一次的收尾步骤：TabBar 应用新顺序，然后像选中折叠 Tab 一样选中所选行（不回调
   *      `didSelectControl`：没有点击 Tab 按钮）。
   */
  private cylFinishSheet(): void {
    if (!this.cylSheetBusy) {
      return;
    }
    const order = this.cylSheetOrder;
    const chosen = this.cylSheetChosen;
    const chosenIndex = this.cylSheetChosenIndex;
    this.cylSheetOrder = [];
    this.cylSheetChosen = '';
    this.cylSheetChosenIndex = -1;
    this.cylSheetShown = false;
    this.cylSheetBusy = false;
    this.cylSheetAppeared = false;
    if (order.length === this.tabBarItemsAttributes.length && this.cylReorderable()) {
      this.cylShowOrder(order);
    }
    if (chosenIndex >= 0) {
      this.cylSelectRow(chosenIndex, chosen);
    }
  }

  @Builder
  cylMoreSheetContent() {
    // [EN] A container as the root: the sheet of 5.0.0 keeps only the first frame node, which would drop the component.
    // [CN] 根节点为容器：5.0.0 的面板只保留第一个帧节点，否则组件会被丢弃。
    Column() {
      CYLMoreSheet({
        tabsNow: (): CYLMoreSheetTab[] => this.cylSheetTabs(),
        revision: this.cylSheetRevision(),
        order: this.cylSheetOrder,
        slots: cylPlusSymmetryLayout(this.tabBarItemsAttributes.length, null).visible.length,
        locked: 1,
        reorderable: this.cylReorderable(),
        folded: this.cylBar().folded,
        selected: this.selectedIndex,
        dark: this.colorMode === 'dark',
        tint: this.tintColor,
        iconFilter: (color: string) => cylTintColorFilter(color),
        onOrder: (next: string[]) => this.cylSheetMoved(next),
        onRestore: () => this.cylSheetMoved(this.cylAppIdentifiers()),
        onChoose: (index: number, identifier: string) => {
          this.cylSheetChosenIndex = index;
          this.cylSheetChosen = identifier;
          this.cylSheetShown = false;
        },
        onDone: () => {
          this.cylSheetShown = false;
        },
      })
    }
    .width('100%')
    .height('100%')
  }



  /** [EN] The slot that looks selected. [CN] 显示为选中的槽位。 */
  private cylShownSelected(): number {
    return cylShownSelection(this.selectedIndex, this.cylBar().folded);
  }

  /** [EN] "Tab, k of m" among the items the bar shows, the PlusButton not counted. [CN] 按 TabBar 显示的项目计数（不含 PlusButton）。 */
  private cylShownPosition(slot: number, fallback: number): string {
    const items = this.cylBar().slots.filter((index: number) => index !== CYL_PLUS_SLOT);
    const at = items.indexOf(slot);
    return CYLLocalizedString('Tab, %1$@ of %2$@', at >= 0 ? at + 1 : fallback + 1, items.length);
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
            .fill(this.tintColor)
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

  private cylIsDarkBar(): boolean {
    // [EN] Like iOS, a skin's style has no effect on Liquid Glass: the app's color mode decides. [CN] 与 iOS 相同，皮肤的样式对液态玻璃不生效，由 App 颜色模式决定。
    const style = this.cylSkinStyle();
    return style === 'dark' || (style !== 'light' && this.colorMode === 'dark');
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
    return item.iconColor ?? this.iconColor ?? item.titleColor ?? this.unselectedColor;
  }

  /**
   * [EN] The tab's icon color while selected: the item's `selectedIconColor`, then the controller's, then the selected title color. The
   *      animated item takes it as `selectedIconColor`. [CN] Tab 选中时的图标颜色：先 Tab 的 `selectedIconColor`，再控制器的，最后选中标题颜色。
   *      动效条目以此作为 `selectedIconColor`。
   */
  cylTabSelectedIconColor(index: number): ResourceColor {
    const item = this.tabBarItemsAttributes[index];
    return item.selectedIconColor ?? this.selectedIconColor ?? item.selectedTitleColor ?? this.tintColor;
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
   * [EN] The color filter of a GIF tab icon with the `tint` option (`gifFilePath` "gif/a.gif?tint=title"): RGB = the tint,
   *      alpha = the GIF's alpha times the tint's, the same as the SRC_IN tint layer of the other engines
   *      (`CYLAnimatedItemView.animationTint`), resolved by the same `cylAnimatedItemResolveTint`, since a GIF is drawn as an Image, not an engine view. The identity
   *      matrix without a tint (or with a color that is not "#RRGGBB" / "#AARRGGBB"): the GIF keeps its own colors.
   * [CN] 带 `tint` 选项的 GIF Tab 图标（`gifFilePath` "gif/a.gif?tint=title"）的颜色滤镜：RGB = 着色，alpha = GIF 的 alpha 乘以着色的 alpha，
   *      与其他引擎的 SRC_IN 着色层（`CYLAnimatedItemView.animationTint`）相同，由同一个 `cylAnimatedItemResolveTint` 解析，因为 GIF 由 Image 绘制而不是引擎视图。没有着色（或颜色
   *      不是 "#RRGGBB" / "#AARRGGBB"）时为单位矩阵：GIF 保持自身颜色。
   */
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
   *      tint of `cylStaticTintOf`; none: the image keeps its own colors.
   * [CN] Tab `index` 图标 Image 的颜色滤镜：GIF 用其 `tint` 选项（`cylGifColorFilter`）；静态图标用 `cylStaticTintOf` 的着色；
   *      没有时保持原图颜色。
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
    // [EN] A URL icon (imageURL, or an http(s) image) is never tinted, in any mode (iOS draws it `alwaysOriginal`).
    // [CN] 网络图标（imageURL，或 http(s) 图片）在任何模式下都不着色（iOS 按 `alwaysOriginal` 绘制）。
    const shown = this.cylIcon(index);
    if (item.imageURL !== undefined || (typeof shown === 'string' && /^https?:\/\//i.test(shown))) {
      return '';
    }
    const selected = this.selectedIndex === index;
    const explicit = selected ? (item.selectedIconColor ?? this.selectedIconColor) : (item.iconColor ?? this.iconColor);
    const fallback = selected ? this.cylTabSelectedIconColor(index) : this.cylTabNormalIconColor(index);
    // [EN] Each state follows the image it shows: a dark image shown by `cylIcon` is judged by itself, as iOS keeps the rendering
    //      mode of each appearance; the "system:" records belong to the light images only.
    // [CN] 每种状态按其显示的图片判定：`cylIcon` 显示的深色图片按其自身判定（与 iOS 按外观分别保留渲染方式一致）；"system:" 记录只属于浅色图片。
    const darkImage = this.cylIsDarkBar() ? (selected ? item.darkSelectedImage : item.darkImage) : undefined;
    const image = darkImage ?? (selected ? (item.selectedImage ?? item.image) : item.image);
    const symbols = item as CYLSymbolTabBarItemAttributes;
    const recorded = selected && item.selectedImage !== undefined ? symbols.cylSelectedImageIsSystem : symbols.cylImageIsSystem;
    const isTemplateImage: boolean = (darkImage === undefined && recorded === true)
      || (typeof image === 'string' && image.startsWith('system:'));
    return cylBarStaticIconTintColor(item.iconRenderingMode ?? this.iconRenderingMode, explicit, fallback, isTemplateImage);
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
        // [EN] The launch tab rests instead of playing: Rive has no progress to show a last frame with (iOS #389).
        // [CN] 启动 Tab 静止而不播放：Rive 没有可用于显示最后一帧的进度（iOS #389）。
        registerHold: (hold: (progress: number) => void) => {
          if (this.cylLaunchIndex === index) {
            hold(1);
          }
        },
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
      Image(this.tapFrameImages[index] ?? this.cylGIFImageSource(index) ?? this.cylIcon(index))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Contain)
        // [EN] A GIF's `tint` option (identity otherwise). [CN] GIF 的 `tint` 选项（否则为单位矩阵）。
        .colorFilter(this.cylIconColorFilter(index))
    } else {
      Stack() {
        Image(this.tapFrameImages[index] ?? this.cylGIFImageSource(index) ?? this.cylIcon(index))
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
          .height(this.tabBarHeight - 4)
          .margin({ top: 2 })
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
              showsLastFrameWhenSelected: this.cylLaunchIndex === index,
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
            showsLastFrameWhenSelected: this.cylLaunchIndex === index,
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
      // [EN] No fixed width: the badge is measured with the free width, so text badges grow with their text (issue list
      //      #1). The icon sits right above the title, whose top is at tabBarHeight - 17 like the plus title (#2).
      // [CN] 不固定宽度：角标按剩余宽度测量，文字角标随文字变宽（问题 #1）。图标紧贴标题上方，标题顶部与加号标题同在 tabBarHeight - 17（#2）。
      .alignContent(Alignment.TopStart)
      .margin({ top: Math.max(0, this.tabBarHeight - 17 - 3 - this.cylIconHeight(index)) })
      .offset({
        x: this.tabBarItemsAttributes[index].imagePositionAdjustment?.horizontal ?? 0,
        y: this.tabBarItemsAttributes[index].imagePositionAdjustment?.vertical ?? 0,
      })
      .visibility(this.cylHidesIcon(index) ? Visibility.None : Visibility.Visible)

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
            ? (this.tabBarItemsAttributes[index].selectedTitleColor ?? this.tintColor)
            : (this.tabBarItemsAttributes[index].titleColor ?? this.unselectedColor))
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
    // [EN] Taps through onClick, the long press in parallel: an exclusive long-press + tap group could drop the first tap
    //      right after a page push (issue list #14). [CN] 点击走 onClick，长按为并行手势：长按 + 点击的互斥组合可能丢失 push 后的第一次点击（问题 #14）。
    .onClick(() => {
      if (this.cylLongPressedIndex === index) {
        this.cylLongPressedIndex = -2;
        return;
      }
      // [EN] A finger that rested on the bar while the sheet opened selects nothing. [CN] 面板打开时停留在 TabBar 上的手指不选中任何项。
      if (this.cylSheetShown) {
        this.cylSheetShown = false;
        return;
      }
      // [EN] While a card is open, a tap on the bar only closes it. [CN] 卡片打开时，点击 TabBar 只关闭卡片。
      if (this.cylCard !== undefined) {
        this.cylCloseCard();
        return;
      }
      // [EN] Liquid Glass minimized: the first tap on the ball only expands it, as the reference. [CN] 液态玻璃缩小时，点按球只展开，与参考工程相同。
      if (this.cylGlassMinimized()) {
        this.cylSetGlassCollapsed(false);
        return;
      }
      this.cylTap(index);
    })
    .onTouch((event: TouchEvent) => {
      // [EN] A long press lifted outside the tab left its mark; a new touch starts clean. [CN] 长按后在 Tab 外抬手会残留标记；新触摸时清除。
      this.cylFingerDown = event.type !== TouchType.Up && event.type !== TouchType.Cancel;
      if (event.type === TouchType.Down && this.itemsForLongPress !== undefined) {
        this.cylLongPressedIndex = -2;
      }
      // [EN] A mark left by a lift without a click must not swallow a later key or reader activation. [CN] 无点击的抬手留下的标记不得吞掉之后的按键或朗读激活。
      if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        setTimeout(() => {
          this.cylLongPressedIndex = -2;
        }, 0);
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
    .parallelGesture(LongPressGesture({ duration: this.longPressDuration }).onAction((event: GestureEvent) => {
      if (this.cylCard !== undefined) {
        return;
      }
      this.cylLongPressedIndex = this.cylFingerDown ? index : -2;
      this.cylTouchLongPressed = this.cylFingerDown;
      if (this.didLongPress !== undefined) {
        this.didLongPress(index, this.cylIdentifier(index));
      }
      this.cylOpenCard(index, this.cylIdentifier(index), event);
    }))
  }

  /** [EN] The window for the card's room, and closing the card when the app leaves the foreground. [CN] 卡片可用空间与退到后台时关闭。 */
  private cylObserveCardSurroundings(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    // [EN] A Navigation push or pop leaves the card's layer in place: close it. [CN] Navigation 的 push、pop 不会移除卡片图层：在此关闭。
    const navSwitch = (): void => this.cylCloseCard();
    this.getUIContext().getUIObserver().on('navDestinationSwitch', navSwitch);
    this.cylNavSwitch = navSwitch;
    const callback: ApplicationStateChangeCallback = {
      onApplicationForeground: () => {},
      onApplicationBackground: () => this.cylCloseCard(),
    };
    try {
      context.getApplicationContext().on('applicationStateChange', callback);
      this.cylAppStateCallback = callback;
    } catch (e) {
      // [EN] The card then stays until it is closed by hand. [CN] 此时卡片保持到手动关闭。
    }
  }

  /** [EN] An avoid area's insets in vp; none without a window. [CN] 避让区域边距（vp）；无窗口时为 0。 */
  private cylAvoidInsets(type: window.AvoidAreaType): CYLCardInsets {
    try {
      const area = this.cylKeyboardWindow?.getWindowAvoidArea(type);
      const rect = this.cylKeyboardWindow?.getWindowProperties().windowRect;
      if (area !== undefined && rect !== undefined) {
        const edges = cylAvoidEdges(area.leftRect, area.rightRect, area.topRect, rect.width);
        return {
          left: this.getUIContext().px2vp(edges.left),
          right: this.getUIContext().px2vp(edges.right),
          top: this.getUIContext().px2vp(edges.top),
        };
      }
    } catch (e) {
      // [EN] The window is gone. [CN] 窗口已销毁。
    }
    return { left: 0, right: 0, top: 0 };
  }

  private cylWindowWidth(): number {
    try {
      const rect = this.cylKeyboardWindow?.getWindowProperties().windowRect;
      if (rect !== undefined) {
        return this.getUIContext().px2vp(rect.width);
      }
    } catch (e) {
      // [EN] The window is gone. [CN] 窗口已销毁。
    }
    return this.cylPagesLeft + this.cylPagesWidth;
  }

  private cylStopObservingCardSurroundings(): void {
    const navSwitch = this.cylNavSwitch;
    if (navSwitch !== undefined) {
      this.cylNavSwitch = undefined;
      this.getUIContext().getUIObserver().off('navDestinationSwitch', navSwitch);
    }
    const callback = this.cylAppStateCallback;
    if (callback === undefined) {
      return;
    }
    this.cylAppStateCallback = undefined;
    try {
      this.getUIContext().getHostContext()?.getApplicationContext().off('applicationStateChange', callback);
    } catch (e) {
      // [EN] Already removed. [CN] 已移除。
    }
  }

  /** [EN] The long press on a tab or the PlusButton (index -1), after `didLongPress`. [CN] Tab 或 PlusButton 长按，在 `didLongPress` 之后。 */
  private cylOpenCard(index: number, identifier: string, event: GestureEvent): void {
    if (this.cylCard !== undefined || this.itemsForLongPress === undefined) {
      return;
    }
    this.cylShowCard(this.itemsForLongPress(index, identifier) ?? [], -1, false, event, index);
  }

  /** [EN] The card of "More": one row per folded tab. [CN] 「更多」的卡片：每个被折叠的 Tab 一行。 */
  private cylOpenMoreCard(event: GestureEvent): void {
    if (this.cylCard !== undefined) {
      return;
    }
    const folded = this.cylBar().folded;
    const names: string[] = [];
    const items = folded.map((index: number) => {
      const tab = this.tabBarItemsAttributes[index];
      const identifier = this.cylIdentifier(index);
      const row = new CYLTabCardItem(identifier, this.cylRowTitle(index));
      row.image = this.cylRowImage(index);
      row.showsUnreadDot = this.badges[index]?.isShowBadge() ?? false;
      row.enabled = tab.enabled !== false;
      // [EN] The tabs may have changed by the time the card is gone. [CN] 卡片消失时 Tab 可能已变化。
      row.action = () => this.cylSelectRow(index, identifier);
      names.push(this.cylRowSpokenName(index));
      return row;
    });
    this.cylShowCard(items, folded.indexOf(this.selectedIndex), true, event, -2, names);
  }

  /**
   * [EN] A folded tab chosen in the sheet or the card: the login check, then `shouldSelect`, then the selection; the current
   *      tab's row only dismisses.
   * [CN] 在面板或卡片中选中折叠的 Tab：先登录检查，再 `shouldSelect`，然后选中；当前 Tab 的行只关闭。
   */
  private cylSelectRow(chosenIndex: number, chosen: string): void {
    const index = cylFindTab(this.cylAppIdentifiers(), chosenIndex, chosen);
    if (index < 0 || index === this.selectedIndex || this.tabBarItemsAttributes[index].enabled === false) {
      return;
    }
    const identifier = this.cylIdentifier(index);
    const select = () => {
      // [EN] Looked up again: a login may end after the tabs changed. [CN] 重新查找：登录可能在 Tab 变化之后才完成。
      const at = cylFindTab(this.cylAppIdentifiers(), index, identifier);
      // [EN] Also disabled meanwhile: a disabled tab takes no choice. [CN] 期间被禁用的 Tab 也不可选中。
      if (at >= 0 && this.tabBarItemsAttributes[at].enabled !== false &&
        (this.shouldSelect === undefined || this.shouldSelect(at, identifier))) {
        this.cylDoSelect(at, identifier);
      }
    };
    if (!this.loggedIn && this.loginRequiredTabBarItemIdentifiers.indexOf(identifier) >= 0) {
      this.presentLogin?.(index, identifier, (loggedIn: boolean) => {
        if (loggedIn) {
          this.loginStateDidChange?.(true);
          this.cylTakeParentUpdate();
          select();
        }
      });
      return;
    }
    select();
  }

  private cylShowCard(items: CYLTabCardItem[], currentRow: number, onMore: boolean, event: GestureEvent, pressed: number,
    names: string[] = []): void {
    const area = event.target?.area;
    // [EN] No card over a bar that is not on screen. [CN] TabBar 不在屏幕上时不打开卡片。
    if (items.length === 0 || area === undefined || this.cylSheetShown || this.cylKeyboardShown || this.scrollHidden || this.tabBarHidden) {
      return;
    }
    let titleHeight = 0;
    try {
      titleHeight = this.getUIContext().px2vp(Number(this.getUIContext().getMeasureUtils()
        .measureTextSize({ textContent: 'Ag', fontSize: '22fp' }).height));
    } catch (e) {
      // [EN] The row keeps its least height. [CN] 行保持最小高度。
    }
    const rowHeight = cylCardRowHeight(titleHeight);
    // [EN] A minimized ball is moved by a translation the event's area does not include: anchor to the row. [CN] 缩小的球由平移定位，事件区域不含平移：以行定位。
    const minimized = this.cylGlassMinimized();
    // [EN] This controller's own areas: an id is shared by every controller of the window, so none is looked up. [CN] 使用本控制器自己的区域：id 由窗口内所有控制器共用，因此不按 id 查找。
    const row = this.cylRowArea;
    const control: CYLCardRect = {
      x: Number(area.globalPosition.x), y: Number(area.globalPosition.y), width: Number(area.width), height: Number(area.height),
    };
    // [EN] The PlusButton's frame includes its raised part. [CN] PlusButton 的位置包含凸起部分。
    const raised = pressed === CYLPlusButtonPageIndex ? this.cylPlusRise(minimized) : 0;
    const frame: CYLCardFrame | undefined = cylCardFrame(
      cylCardSpace(this.cylWindowWidth(), this.cylAvoidInsets(window.AvoidAreaType.TYPE_SYSTEM),
        this.cylAvoidInsets(window.AvoidAreaType.TYPE_CUTOUT)),
      {
        x: minimized ? row.x : control.x,
        y: (minimized ? row.y : control.y) - raised,
        width: minimized ? row.width : control.width,
      }, items.length, rowHeight);
    if (frame === undefined) {
      return;
    }
    const session = new CYLTabCardSession();
    // [EN] A copy: the app may change its own list while the card is open. [CN] 副本：卡片打开期间 App 可能修改自己的列表。
    session.items = items.slice();
    session.frame = frame;
    session.rowHeight = rowHeight;
    session.currentRow = currentRow;
    session.onMore = onMore;
    session.names = names;
    session.shift = cylBarShift(row, control, minimized);
    session.rowY = row.y;
    session.minimized = minimized;
    this.cylEndPress(pressed);
    this.cylHaptic();
    this.cylCard = session;
  }

  /** [EN] How far the PlusButton stands above the bar, or above the minimized ball. [CN] PlusButton 高出 TabBar 或缩小球的高度。 */
  private cylPlusRise(minimized: boolean): number {
    return cylBallOverhang(cyl_plusButtonOverhang(this.plusButton, this.tabBarHeight, this.cylGlassContentDy()), minimized,
      this.cylPlusAlignsTitle(), CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED, this.plusButton?.imageSize ?? 54,
      this.plusButton?.centerYOffset ?? 0, CYLLiquidGlassTokens.COLLAPSED_ICON_DY);
  }

  /** [EN] The visible bar and the part of the PlusButton above it, in window vp, following the bar while the card is open. [CN] 可见的 TabBar 与 PlusButton 凸起部分（窗口 vp），卡片打开期间随 TabBar 变化。 */
  private cylVeilHoles(): CYLCardRect[] {
    const glass = this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass;
    const shownPlus = this.plusButton !== undefined && this.cylGlassSlotVisible(CYLPlusButtonPageIndex);
    const minimized = this.cylGlassMinimized();
    const card = this.cylCard;
    const shift = card === undefined ? 0 : cylCardShift(card.shift, card.minimized, minimized, card.rowY, this.cylRowArea.y);
    return cylBarHoles({
      container: cylBarMoved(this.cylBarArea, shift),
      row: cylBarMoved(this.cylRowArea, shift),
      side: glass ? CYLLiquidGlassTokens.BAR_SIDE_MARGIN : 0,
      capsuleHeight: glass ? this.cylGlassRowHeight() : 0,
      minimized: minimized,
      plus: this.cylPlusArea,
      overhang: shownPlus ? this.cylPlusRise(minimized) : 0,
    });
  }

  /** [EN] The card takes over: the pressed control looks as before. [CN] 卡片接管：被按下的控件恢复原样。 */
  private cylEndPress(pressed: number): void {
    this.plusPressed = false;
    if (pressed >= 0) {
      this.tabButtonAnimation?.cyl_playDehighlightAnimationWithTabButton(this.cylButtonView(pressed));
    }
    if (this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass) {
      this.glassTouchActive = false;
      this.glassDragging = false;
      this.cylGlassLift(false);
      this.cylGlassMoveLens();
    }
  }

  /** [EN] Fades the card out over 150 ms; it keeps catching touches meanwhile. [CN] 卡片在 150 ms 内淡出，期间仍接收触摸。 */
  cylCloseCard(): void {
    if (this.cylCard === undefined || this.cylCardClosing) {
      return;
    }
    const started = this.cylCloser.close(() => {
      this.cylCard = undefined;
      this.cylCardClosing = false;
    }, CYL_CARD_IN_OWN_LAYER ? 300 : 0);
    if (started) {
      this.cylCardClosing = true;
    }
  }

  /** [EN] The layer went: after a close, or because a router navigation removed it. [CN] 图层消失：关闭之后，或被路由跳转移除。 */
  private cylCardLayerGone(): void {
    if (!this.cylCardClosing) {
      this.cylCard = undefined;
    }
    this.cylCloser.layerGone();
  }

  /** [EN] A chosen row: the card closes, and once it is gone the row acts. [CN] 选中一行：卡片关闭，消失后执行。 */
  private cylChooseCardRow(row: number): void {
    const item = this.cylCard?.items[row];
    const action = item?.action;
    if (this.cylCardClosing) {
      return;
    }
    if (item !== undefined && action !== undefined) {
      this.cylCloser.setAction(() => action(item));
    }
    this.cylCloseCard();
  }

  @Builder
  cylCardLayer() {
    if (this.cylCard !== undefined) {
      CYLTabCardView({
        session: this.cylCard,
        holes: this.cylVeilHoles(),
        dark: this.colorMode === 'dark',
        tint: this.tintColor,
        closing: this.cylCardClosing,
        onClose: () => this.cylCloseCard(),
        onChoose: (row: number) => this.cylChooseCardRow(row),
        iconFilter: (color: string) => cylTintColorFilter(color),
      })
    }
  }

  /**
   * [EN] The cover's content. A container as its root: a cover takes a frame node, which a bare `if` is not.
   * [CN] cover 的内容。根节点为容器：cover 需要帧节点，单独的 `if` 不是。
   */
  @Builder
  cylCardCover() {
    Stack() {
      this.cylCardLayer()
    }
    .width('100%')
    .height('100%')
  }

  private cylHaptic(): void {
    if (!this.hapticFeedbackEnabled) {
      return;
    }
    const effects = ['haptic.clock.timer', 'haptic.effect.soft', 'haptic.effect.hard'];
    try {
      vibrator.startVibration({ type: 'preset', effectId: effects[this.hapticFeedbackStyle], count: 1 },
        { id: 0, usage: 'touch' }).catch(() => {});
    } catch (e) {
      // [EN] No vibrator or no permission. [CN] 没有振动器或没有权限。
    }
  }

  /** [EN] "More": a tap or a long press on it never selects a tab. [CN] 「更多」：点击与长按都不选中 Tab。 */
  @Builder
  cylMore() {
    CYLMoreItem({
      first: this.badges[this.cylBar().folded[0]],
      second: this.badges[this.cylBar().folded[1]],
      selected: this.cylMoreLooksSelected(),
      slotPosition: this.cylShownPosition(CYL_MORE_SLOT, 0),
      titleColor: this.cylMoreLooksSelected() ? this.tintColor : this.unselectedColor,
      iconColor: this.cylMoreLooksSelected()
        ? (this.selectedIconColor ?? this.tintColor) : (this.iconColor ?? this.unselectedColor),
      iconSize: this.imageSize,
      iconTop: Math.max(0, this.tabBarHeight - 17 - 3 - this.imageSize),
      topPadding: this.cylGlassContentDy(),
      slotWidth: this.glassWidth <= 0 ? 0 : (this.cylSlotWidths()[this.cylBar().slots.indexOf(CYL_MORE_SLOT)] ?? 0),
      translateX: Number(this.cylGlassSlotTranslate(CYL_MORE_SLOT).x),
      translateY: Number(this.cylGlassSlotTranslate(CYL_MORE_SLOT).y),
      shown: this.cylGlassSlotVisible(CYL_MORE_SLOT),
      titleShown: !this.cylGlassMinimized(),
      titleOffsetX: this.titlePositionAdjustment.horizontal,
      titleOffsetY: this.titlePositionAdjustment.vertical,
      onTap: () => this.cylMoreTapped(),
      longPressDuration: this.longPressDuration,
      onLongPress: (event: GestureEvent) => this.cylMoreLongPress(event),
      onTouchDown: () => {
        this.cylFingerDown = true;
        this.cylMoreLongPressed = false;
      },
      onTouchEnd: () => {
        this.cylFingerDown = false;
        setTimeout(() => {
          this.cylMoreLongPressed = false;
        }, 0);
      },
    })
  }

  /** [EN] "More" also looks selected while its card is open. [CN] 「更多」的卡片打开时它也显示为选中。 */
  private cylMoreLooksSelected(): boolean {
    return this.cylShownSelected() === CYL_MORE_SLOT || (this.cylCard?.onMore ?? false);
  }

  private cylMoreLongPress(event: GestureEvent): void {
    if (this.cylCard !== undefined) {
      return;
    }
    this.cylMoreLongPressed = this.cylFingerDown;
    this.cylTouchLongPressed = this.cylFingerDown;
    // [EN] As the Mini Program reports "More": index -1, no identifier. [CN] 与小程序上报「更多」相同：index -1，无标识。
    if (this.didLongPress !== undefined) {
      this.didLongPress(CYLPlusButtonPageIndex, '');
    }
    this.cylOpenMoreCard(event);
  }

  private cylMoreTapped(): void {
    if (this.cylMoreLongPressed) {
      this.cylMoreLongPressed = false;
      return;
    }
    // [EN] A tap that reaches the bar under the sheet only closes it. [CN] 面板下到达 TabBar 的点击只关闭面板。
    if (this.cylSheetShown) {
      this.cylSheetShown = false;
      return;
    }
    if (this.cylCard !== undefined) {
      this.cylCloseCard();
      return;
    }
    // [EN] Liquid Glass minimized: the first tap only expands the ball. [CN] 液态玻璃缩小时，第一次点击只展开。
    if (this.cylGlassMinimized()) {
      this.cylSetGlassCollapsed(false);
      return;
    }
    this.cylOpenSheet();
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
        ? (this.plusButtonTitleSelectedColor ?? this.tintColor) : this.unselectedColor)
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
      }
      // [EN] As CYLPlusButton.kt: with an aligned title the image sits right above the title (item 4); otherwise it is
      //      centred and moved by centerYOffset. [CN] 与 CYLPlusButton.kt 相同：标题对齐时图片紧贴标题上方（第 4 项）；否则居中并按 centerYOffset 移动。
      .position(this.cylPlusAlignsTitle()
        ? { x: 0, y: this.cylGlassContentDy() + this.tabBarHeight - 17 - (this.plusButton?.imageSize ?? 54) } : undefined)
      .width(this.cylPlusAlignsTitle() ? '100%' : undefined)
      .offset({ y: this.cylPlusAlignsTitle() ? 0 : (this.plusButton?.centerYOffset ?? 0) })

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
          .zIndex(1)
        } else {
          Row() {
            this.cylPlusTitle()
          }
          .justifyContent(FlexAlign.Center)
          .position(this.plusButton?.alignsTitle === false ? undefined : { x: 0, y: this.cylGlassContentDy() + this.tabBarHeight - 17 })
          .width('100%')
        }
      }
    }
    .layoutWeight(1)
    .constraintSize(this.cylSlotConstraint(CYLPlusButtonPageIndex))
    .translate(this.cylGlassSlotTranslate(CYLPlusButtonPageIndex))
    .visibility(this.cylGlassSlotVisible(CYLPlusButtonPageIndex) ? Visibility.Visible : Visibility.Hidden)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .accessibilityGroup(true)
    .accessibilityText(this.cylPlusAccessibilityLabel())
    .accessibilityDescription(this.selectedIndex === CYLPlusButtonPageIndex ? CYLLocalizedString('选中') : CYLLocalizedString('Double tap to open'))
    .responseRegion(this.cylPlusResponseRegion())
    .overlay(this.plusButton?.showsTouchableArea ? this.cylTouchableArea : undefined)
    .id('cyl-plus-button')
    .onAreaChange((_old: Area, area: Area) => {
      this.cylPlusArea = { x: Number(area.globalPosition.x), y: Number(area.globalPosition.y), width: Number(area.width), height: Number(area.height) };
    })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.cylFingerDown = true;
        this.plusPressed = true;
        this.cylPlusLongPressed = false;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.cylFingerDown = false;
        this.plusPressed = false;
        setTimeout(() => {
          this.cylPlusLongPressed = false;
        }, 0);
      }
    })
    // [EN] Parallel, as on a tab: an image under the finger would otherwise take the long press for a drag. [CN] 与 Tab 相同用并行手势：否则手指下的图片会把长按当作拖拽。
    .parallelGesture(LongPressGesture({ duration: this.longPressDuration }).onAction((event: GestureEvent) => {
      if (this.cylCard !== undefined) {
        return;
      }
      this.cylTouchLongPressed = this.cylFingerDown;
      if (this.didLongPress !== undefined) {
        this.didLongPress(CYLPlusButtonPageIndex, this.cylIdentifier(CYLPlusButtonPageIndex));
      }
      // [EN] With a card supplier the click that follows the lift is not one. [CN] 设置了卡片行时，长按后的点击不算点击。
      this.cylPlusLongPressed = this.cylFingerDown && this.itemsForLongPress !== undefined;
      this.cylOpenCard(CYLPlusButtonPageIndex, this.cylIdentifier(CYLPlusButtonPageIndex), event);
    }))
    .onClick(() => {
      if (this.cylPlusLongPressed) {
        this.cylPlusLongPressed = false;
        return;
      }
      if (this.cylSheetShown) {
        this.cylSheetShown = false;
        return;
      }
      if (this.cylCard !== undefined) {
        this.cylCloseCard();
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

  @Builder
  cylCardCatcher() {
    Column()
      .width('100%')
      .height('100%')
      .onClick(() => this.cylCloseCard())
  }

  /**
   * [EN] `shadowImage` as the bar's top line, stretched to the width. [CN] 作为 TabBar 顶部线条的 `shadowImage`，横向拉伸。
   */
  @Builder
  cylShadowImage() {
    Image(this.shadowImage)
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

  /** [EN] Whether the pages reach under the bar. [CN] 页面是否延伸到 TabBar 下方。 */
  private cylPagesUnderTabBar(): boolean {
    return this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass || this.tabBarStyleType === CYLTabBarStyleType.FlatDesign;
  }

  /**
   * [EN] The classic and FlatDesign bars reach under the gesture bar. With SafeAreaType.KEYBOARD a node keeps its place on the screen while the keyboard
   *      moves the page (issue list #63); in a page that is resized it would grow under the keyboard instead, so it is left out there.
   * [CN] 经典与扁平样式延伸到手势条下方。使用 SafeAreaType.KEYBOARD 时，键盘上移页面期间节点留在屏幕上的原位（问题清单 #63）；若页面是缩小的，节点会改为向键盘下方延伸，因此不使用。
   */
  private cylContainerSafeAreaTypes(): SafeAreaType[] {
    const types: SafeAreaType[] = this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? [] : [SafeAreaType.SYSTEM];
    if (this.cylKeyboardMovesPage) {
      types.push(SafeAreaType.KEYBOARD);
    }
    return types;
  }

  cylReportBottomOverlayInset(): void {
    const covers = this.cylPagesUnderTabBar() && !this.tabBarHidden && !this.scrollHidden && !this.keyboardCoversTabBar;
    const inset = covers ? this.cylBarHeight : 0;
    if (inset !== this.cylReportedBottomInset) {
      this.cylReportedBottomInset = inset;
      AppStorage.setOrCreate<number>(CYLBottomOverlayInsetStorageKey, inset);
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
            .translate({ x: this.selectedIndex === index ? `${this.slideOffset}%` : 0 })
            .visibility(this.selectedIndex === index ? Visibility.Visible : Visibility.Hidden)
            .accessibilityLevel(this.cylCard !== undefined ? 'no-hide-descendants' : 'auto')
            .focusable(CYL_CARD_IN_OWN_LAYER || this.cylCard === undefined)
          }
        }, (index: number) => `page-${index}`)
        if (!CYL_CARD_IN_OWN_LAYER) {
          this.cylCardLayer()
        }
      }
      // [EN] The layer covers the bar too; Back and Escape close the card, not the page. [CN] 图层也覆盖 TabBar；返回键与 Escape 关闭卡片而非页面。
      .bindContentCover(CYL_CARD_IN_OWN_LAYER && this.cylCard !== undefined, this.cylCardCover(), {
        modalTransition: ModalTransition.NONE,
        backgroundColor: Color.Transparent,
        onDisappear: () => this.cylCardLayerGone(),
        onWillDismiss: (_action: DismissContentCoverAction) => this.cylCloseCard(),
      })
      .layoutWeight(1)
      .width('100%')
      // [EN] The card's place; a rotation or a resize closes it. [CN] 卡片定位；旋转或尺寸变化时关闭。
      .onAreaChange((_old: Area, area: Area) => {
        if (this.cylPagesWidth !== Number(area.width) || this.cylPagesHeight !== Number(area.height)) {
          this.cylCloseCard();
        }
        this.cylPagesWidth = Number(area.width);
        this.cylPagesHeight = Number(area.height);
        this.cylPagesLeft = Number(area.globalPosition.x);
        this.cylPagesTop = Number(area.globalPosition.y);
      })
      .gesture(PanGesture({ direction: PanDirection.Horizontal, distance: 40 })
        .onActionEnd((event: GestureEvent) => {
          if (this.cylCard === undefined && !this.cylSheetShown && this.swipeToSwitchTabEnabled && Math.abs(event.offsetX) > 60) {
            // [EN] As iOS: the swipe skips a disabled tab; calls from code do not. [CN] 与 iOS 相同：滑动跳过不可用的 Tab；代码调用不跳过。
            const next = cylSwipeTarget(this.cylOrderNow(), this.selectedIndex,
              cylSwipeStep(event.offsetX, this.cylRightToLeft()),
              (index: number): boolean => this.tabBarItemsAttributes[index]?.enabled !== false);
            if (next >= 0) {
              this.cylSelect(next);
            }
          }
        }), GestureMask.Normal)

      if (!this.tabBarHidden && !this.scrollHidden) {
        // [EN] A container that insets the floating Liquid Glass capsule (16 vp at the sides, 8 vp above the gesture bar);
        //      the classic and FlatDesign bars fill it and reach under the gesture bar.
        // [CN] 容器：为悬浮的液态玻璃胶囊留出边距（两侧 16 vp，距手势条 8 vp）；经典与扁平样式铺满并延伸到手势条下方。
        Column() {
        // [EN] As large as the row; only there to hide it for the keyboard (cylKeyboardHidesTabBar). [CN] 与 Row 同大小；仅用于在键盘弹出时隐藏它（cylKeyboardHidesTabBar）。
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
            } else if (slot.tabIndex === CYL_MORE_SLOT) {
              this.cylMore()
            } else {
              this.cylPlus()
            }
          }, (slot: CYLSlot) => slot.key)
        }
        // [EN] Liquid Glass: the capsule narrows into a ball when minimized; its slots keep their width and stay centered on it.
        // [CN] 液态玻璃：缩小时胶囊收窄成球；槽位保持宽度并以胶囊为中心。
        .width(this.cylGlassMinimized() ? CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED : '100%')
        .height(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? this.cylGlassRowHeight() : this.tabBarHeight)
        .justifyContent(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? FlexAlign.Center : FlexAlign.Start)
        // [EN] Classic / FlatDesign: the container paints the bar color once, so a translucent theme color (e.g. #17203ACC)
        //      is the same above and under the gesture bar (painted twice, the row looked darker than the strip).
        // [CN] 经典 / 扁平样式：由容器统一绘制 TabBar 颜色，半透明主题色在手势条上下一致（绘制两次时 TabBar 比下方条带更深）。
        // [EN] The row's fill is set here, also for Liquid Glass (`barTintColor`, or none); the capsule modifier sets no background
        //      color. While the modifier also set a default fill, the bar stayed white on the emulator until a tab was tapped; why
        //      has not been traced.
        // [CN] 行的填充在这里设置，液态玻璃也一样（`barTintColor`，否则无填充）；胶囊 modifier 不设置背景色。此前 modifier 也设置默认填充时，
        //      模拟器上 TabBar 在点击 Tab 之前一直是白色的；原因尚未跟踪。
        .backgroundColor(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? (this.barTintColor ?? Color.Transparent) : Color.Transparent)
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
          if (this.tabBarStyleType !== CYLTabBarStyleType.LiquidGlass || this.glassCollapsed) {
            return;
          }
          if (event.type === TouchType.Down) {
            this.cylTouchLongPressed = false;
            this.glassTouchActive = true;
            this.cylGlassLift(true);
          } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
            if (this.glassDragging) {
              this.cylGlassDragEnd();
            } else {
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
          .onActionEnd(() => this.cylGlassDragEnd())
          .onActionCancel(() => this.cylGlassDragEnd()))
        // [EN] Liquid Glass: the glass capsule of CYLLiquidGlass.ets (blur, shadow, corner radius); its fill is set above.
        // [CN] 液态玻璃：CYLLiquidGlass.ets 的玻璃胶囊（模糊、阴影、圆角）；填充在上面设置。
        .attributeModifier(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass
          ? new CYLLiquidGlassCapsuleModifier(this.cylGlassRowHeight(), 3, this.cylIsDarkBar())
          : cyl_tabBarStyleModifier(this.tabBarStyleType, this.barTintColor, this.tabBarHeight, this.barBackgroundImage, this.cylIsDarkBar()))
        .padding({ left: this.cylEdgeInsets().left, right: this.cylEdgeInsets().right })
        .expandSafeArea(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass ? [] : [SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
        .id('cyl-tab-bar')
        .onAreaChange((_old: Area, area: Area) => {
          this.cylRowArea = { x: Number(area.globalPosition.x), y: Number(area.globalPosition.y), width: Number(area.width), height: Number(area.height) };
        })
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
          bottom: Math.max(4, CYLLiquidGlassTokens.BAR_BOTTOM_MARGIN - this.glassGestureBarHeight),
        } : 0)
        .alignItems(this.cylGlassMinimized() ? HorizontalAlign.Start : HorizontalAlign.Center)
        .attributeModifier(new CYLLiquidGlassContainerModifier(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass))
        // [EN] The bar color continues under the gesture bar (classic and FlatDesign); clear around the Liquid Glass capsule.
        // [CN] 经典与扁平样式的 TabBar 颜色延伸到手势条下方；液态玻璃胶囊四周透明。
        .backgroundColor(this.tabBarStyleType === CYLTabBarStyleType.LiquidGlass || this.cylKeyboardHidesTabBar ? Color.Transparent
          : (this.tabBarStyleType === CYLTabBarStyleType.FlatDesign ? (this.barTintColor ?? (this.cylIsDarkBar() ? CYLFlatDesignDarkBackgroundColor : '#F9F9F9'))
            : cylTabBarBackgroundColor(this.tabBarBackgroundColor, this.cylIsDarkBar())))
        .expandSafeArea(this.cylContainerSafeAreaTypes(), [SafeAreaEdge.BOTTOM])
        // [EN] Issue list #31: out of the layout while a resizing keyboard is up, so it never moves above the keyboard.
        // [CN] 问题清单 #31：缩小页面的键盘弹出时退出布局，因此不会移到键盘上方。
        .visibility(this.keyboardCoversTabBar ? Visibility.None : Visibility.Visible)
        .transition(TransitionEffect.move(TransitionEdge.BOTTOM)
          .animation({ duration: this.tabBarHiddenAnimated ? 250 : 0 }))
        .id('cyl-tab-bar-container')
        // [EN] While a card is open the bar takes no action: a tap on it closes the card. [CN] 卡片打开时点击 TabBar 只关闭卡片。
        .overlay(!CYL_CARD_IN_OWN_LAYER && this.cylCard !== undefined ? this.cylCardCatcher : undefined)
        .focusable(CYL_CARD_IN_OWN_LAYER || this.cylCard === undefined)
        .accessibilityLevel(this.cylCard !== undefined ? 'no-hide-descendants' : 'auto')
        // [EN] UNVERIFIED: a negative top margin lays the bar over the pages, which then take the whole height. [CN] 未验证：负的上外边距使 TabBar 覆盖页面，页面占满全高。
        .margin({ top: this.cylPagesUnderTabBar() && !this.keyboardCoversTabBar ? -this.cylBarHeight : 0 })
        .onAreaChange((_old: Area, area: Area) => {
          this.cylBarArea = { x: Number(area.globalPosition.x), y: Number(area.globalPosition.y), width: Number(area.width), height: Number(area.height) };
          this.cylBarHeight = Number(area.height);
          this.cylReportBottomOverlayInset();
        })
      }
    }
    .width('100%')
    .height('100%')
    .onAreaChange((_old: Area, area: Area) => {
      if (this.glassWidth !== Number(area.width)) {
        this.titleWidths.clear();
      }
      this.glassWidth = Number(area.width);
    })
    .bindSheet($$this.cylSheetShown, this.cylMoreSheetContent(), {
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      // [EN] A bottom sheet on wide windows too, and a tap outside it only closes it. [CN] 宽窗口上同样是底部面板，点击外部只关闭它。
      preferType: SheetType.BOTTOM,
      enableOutsideInteractive: false,
      backgroundColor: this.colorMode === 'dark' ? '#1C1C1E' : '#FFFFFF',
      dragBar: true,
      showClose: false,
      onWillAppear: () => {
        this.cylSheetAppeared = true;
      },
      onDisappear: () => this.cylFinishSheet(),
    })
  }
}

/**
 * [EN] An SRC_IN color filter for `tint`: RGB = the tint, alpha = the image's alpha times the tint's. "#RRGGBB" /
 *      "#AARRGGBB" strings and 0xAARRGGBB numbers; anything else (none, '', a resource) gives the identity matrix.
 * [CN] `tint` 的 SRC_IN 颜色滤镜：RGB = 着色，alpha = 图像的 alpha 乘以着色的 alpha。支持 "#RRGGBB" / "#AARRGGBB" 字符串与 0xAARRGGBB
 *      数字；其他（无、''、资源）为单位矩阵。
 */
export function cylIconRenderingMode(mode: string | undefined): string {
  const lower = (mode ?? '').toLowerCase();
  return lower === 'template' || lower === 'original' ? lower : 'automatic';
}

/**
 * [EN] The tint of a static tab icon for its state: 'original' none (''), 'template' the explicit icon color, else `fallback` (the bar's
 *      selected / unselected title color), 'automatic' the explicit icon color only ('' without one: the image keeps its colors), except with
 *      `fallsBackWhenUnset`: then `fallback` too. The tab bar does not call this function: its rule is `cylBarStaticIconTintColor`, where an
 *      'automatic' image that is not a template keeps its colors even with an icon color, as iOS loads image names `alwaysOriginal`
 *      (`UIImage+CYLTabBarControllerExtention.swift:662`).
 * [CN] 静态 Tab 图标在其状态下的着色：'original' 无（''），'template' 为显式图标颜色，否则用 `fallback`（TabBar 的选中 / 未选中标题色），
 *      'automatic' 只用显式图标颜色（没有则为 ''：图片保持原色），`fallsBackWhenUnset` 时也用 `fallback`。TabBar 不调用本函数：它的规则在
 *      `cylBarStaticIconTintColor`，'automatic' 下非模板图片即使有图标颜色也保持原色，与 iOS 按 `alwaysOriginal` 加载名称图片一致
 *      （`UIImage+CYLTabBarControllerExtention.swift:662`）。
 */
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

export function cylStaticIconTintColor(mode: string | undefined, explicit: ResourceColor | undefined, fallback: ResourceColor,
  fallsBackWhenUnset: boolean = false): ResourceColor {
  const resolved = cylIconRenderingMode(mode);
  if (resolved === 'original') {
    return '';
  }
  return explicit ?? (resolved === 'template' || fallsBackWhenUnset ? fallback : '');
}

/**
 * [EN] The tint the tab bar draws a static icon with, as on iOS: 'original' none (''); 'template' the explicit icon color, else `fallback` (the
 *      bar's selected / unselected title color); 'automatic' the same for a template image (`isTemplateImage`, a "system:" name), and none
 *      for any other image (a name, path or resource), even with an icon color. Not exported: the exported `cylStaticIconTintColor` keeps
 *      its released meaning.
 * [CN] TabBar 绘制静态图标所用的着色，与 iOS 一致：'original' 无（''）；'template' 为显式图标颜色，否则用 `fallback`（TabBar 的选中 / 未选中
 *      标题色）；'automatic' 对模板图片（`isTemplateImage`，"system:" 名称）同上，其他图片（名称、路径、资源）即使有图标颜色也不着色。不导出：
 *      导出的 `cylStaticIconTintColor` 保持已发布的含义。
 */
function cylBarStaticIconTintColor(mode: string | undefined, explicit: ResourceColor | undefined, fallback: ResourceColor,
  isTemplateImage: boolean): ResourceColor {
  const resolved = cylIconRenderingMode(mode);
  if (resolved === 'original' || (resolved === 'automatic' && !isTemplateImage)) {
    return '';
  }
  return explicit ?? fallback;
}

/**
 * [EN] The Image.fillColor for a static icon tint: the tint itself, undefined for '' (an untinted icon keeps its colors).
 * [CN] 静态图标着色对应的 Image.fillColor：着色本身；'' 为 undefined（未着色的图标保持原色）。
 */
export function cylIconFillColorOf(tint: ResourceColor): ResourceColor | undefined {
  return tint === '' ? undefined : tint;
}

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
