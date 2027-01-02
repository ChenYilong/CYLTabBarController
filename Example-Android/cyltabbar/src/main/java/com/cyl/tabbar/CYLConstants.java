package com.cyl.tabbar;

import com.cyl.animateditem.CYLSize;
import com.cyl.animateditem.CYLTabBarItemAnimationKeys;
import com.cyl.animateditem.CYLTabBarItemAnimatorRegistry;

import android.content.Context;
import android.content.res.Resources;
import android.content.res.TypedArray;
import android.util.TypedValue;

import androidx.annotation.NonNull;

/**
 * [EN] The constants of CYLTabBarController, with the iOS names (CYLConstants.h, CYLTabBarController.h): the keys of
 *      the tab bar item attributes and of a configuration, the notifications and the placeholder sizes.
 * [CN] CYLTabBarController 的常量，与 iOS 同名（CYLConstants.h、CYLTabBarController.h）：TabBarItem 属性与配置的键、通知名与占位尺寸。
 */
public final class CYLConstants {

    private CYLConstants() {
    }

    // MARK: - Tab bar item attributes 属性键

    public static final String CYLTabBarItemTitle = "CYLTabBarItemTitle";
    public static final String CYLTabBarItemImage = "CYLTabBarItemImage";
    public static final String CYLTabBarItemSelectedImage = "CYLTabBarItemSelectedImage";
    public static final String CYLTabBarItemDarkImage = "CYLTabBarItemDarkImage";
    public static final String CYLTabBarItemSelectedDarkImage = "CYLTabBarItemSelectedDarkImage";
    public static final String CYLTabBarItemImageURL = "CYLTabBarItemImageURL";
    public static final String CYLTabBarItemSelectedImageURL = "CYLTabBarItemSelectedImageURL";
    public static final String CYLTabBarItemImageURLSize = "CYLTabBarItemImageURLSize";
    public static final String CYLTabBarItemImageInsets = "CYLTabBarItemImageInsets";
    public static final String CYLTabBarItemTitlePositionAdjustment = "CYLTabBarItemTitlePositionAdjustment";
    public static final String CYLTabBarItemImagePositionAdjustment = "CYLTabBarItemImagePositionAdjustment";
    public static final String CYLTabBarItemIdentifier = "CYLTabBarItemIdentifier";
    public static final String CYLTabBarItemSelectedTitle = "CYLTabBarItemSelectedTitle";
    public static final String CYLTabBarItemTitleColor = "CYLTabBarItemTitleColor";
    public static final String CYLTabBarItemSelectedTitleColor = "CYLTabBarItemSelectedTitleColor";
    public static final String CYLTabBarItemIconColor = "CYLTabBarItemIconColor";
    public static final String CYLTabBarItemSelectedIconColor = "CYLTabBarItemSelectedIconColor";
    /**
     * [EN] FIX: issue #787. How a tab's icon takes its colors: "template" (tinted with the icon colors, else the bar's tint;
     *      one image serves both states), "original" (keeps its own colors, even with an icon color set) or "automatic"
     *      (default: a name, path or URL keeps its colors, even with an icon color; a "system:" name is a template; a drawable object
     *      is a template except in FlatDesign). An icon set with `setTabBarItemIcon` is never tinted. The controller keys are the
     *      defaults of every tab without its own.
     * [CN] FIX: issue #787。Tab 图标如何取色："template"（用图标颜色着色，否则用 TabBar 的着色；一张图用于两种状态）、"original"
     *      （保持原色，即使设置了图标颜色）或 "automatic"（默认：名称、路径、URL 保持原色，即使设置了图标颜色；"system:" 名称为模板；
     *      drawable 对象除扁平样式外为模板）。用 `setTabBarItemIcon` 设置的图标从不着色。Controller 级的键是没有单独设置的所有 Tab 的默认值。
     */
    public static final String CYLTabBarItemIconRenderingMode = "CYLTabBarItemIconRenderingMode";
    public static final String CYLTabBarControllerIconRenderingMode = "CYLTabBarControllerIconRenderingMode";
    public static final String CYLTabBarControllerIconColor = "CYLTabBarControllerIconColor";
    public static final String CYLTabBarControllerSelectedIconColor = "CYLTabBarControllerSelectedIconColor";
    public static final String CYLTabBarItemBackgroundColor = "CYLTabBarItemBackgroundColor";
    public static final String CYLTabBarItemSelectedBackgroundColor = "CYLTabBarItemSelectedBackgroundColor";
    public static final String CYLTabBarItemTitleFont = "CYLTabBarItemTitleFont";
    public static final String CYLTabBarItemSelectedTitleFont = "CYLTabBarItemSelectedTitleFont";
    public static final String CYLTabBarItemAccessibilityIdentifier = "CYLTabBarItemAccessibilityIdentifier";
    public static final String CYLTabBarItemAccessibilityLabel = "CYLTabBarItemAccessibilityLabel";
    public static final String CYLTabBarItemAccessibilityHint = "CYLTabBarItemAccessibilityHint";
    public static final String CYLTabBarItemPageIdentifier = "CYLTabBarItemPageIdentifier";
    public static final String CYLTabBarItemPageParameters = "CYLTabBarItemPageParameters";
    public static final String CYLTabBarItemPlatforms = "CYLTabBarItemPlatforms";
    public static final String CYLTabBarItemMinimumAppVersion = "CYLTabBarItemMinimumAppVersion";
    /**
     * [EN] The static rows of the tab card (docs/Tab-Card.md): an array of row dictionaries (`identifier`, `title`, `showsUnreadDot`, `enabled`, `kind`; `image` is not read yet), on a tab's dictionary and on `CYLTabBarControllerPlusButton`. Read by the host view; the configuration parser ignores it.
     * [CN] Tab 卡片的静态行（docs/Tab-Card.md）：行字典的数组（`identifier`、`title`、`showsUnreadDot`、`enabled`、`kind`；`image` 暂不读取），可放在 Tab 的字典与 `CYLTabBarControllerPlusButton` 上。由宿主视图读取，配置解析器忽略它。
     */
    public static final String CYLTabBarItemLongPressItems = "CYLTabBarItemLongPressItems";

    // MARK: - Tab animations 动画键 (Lottie, the generic keys, PAG, Rive, options)

    public static final String CYLTabBarLottieFilePath = CYLTabBarItemAnimationKeys.CYLTabBarLottieFilePath;
    public static final String CYLTabBarLottieURL = CYLTabBarItemAnimationKeys.CYLTabBarLottieURL;
    public static final String CYLTabBarLottieSize = CYLTabBarItemAnimationKeys.CYLTabBarLottieSize;
    public static final String CYLTabBarLottieDarkURL = CYLTabBarItemAnimationKeys.CYLTabBarLottieDarkURL;
    public static final String CYLTabBarLottieDarkFilePath = CYLTabBarItemAnimationKeys.CYLTabBarLottieDarkFilePath;
    public static final String CYLTabBarLottieDarkColors = CYLTabBarItemAnimationKeys.CYLTabBarLottieDarkColors;
    public static final String CYLTabBarLottieLoopsWhenUnselected = "CYLTabBarLottieLoopsWhenUnselected";
    public static final String CYLTabBarAnimationURL = CYLTabBarItemAnimationKeys.CYLTabBarAnimationURL;
    public static final String CYLTabBarAnimationFilePath = CYLTabBarItemAnimationKeys.CYLTabBarAnimationFilePath;
    public static final String CYLTabBarAnimationSize = CYLTabBarItemAnimationKeys.CYLTabBarAnimationSize;
    public static final String CYLTabBarAnimationDarkURL = CYLTabBarItemAnimationKeys.CYLTabBarAnimationDarkURL;
    public static final String CYLTabBarAnimationDarkFilePath = CYLTabBarItemAnimationKeys.CYLTabBarAnimationDarkFilePath;
    public static final String CYLTabBarAnimationDarkColors = CYLTabBarItemAnimationKeys.CYLTabBarAnimationDarkColors;
    public static final String CYLTabBarAnimationColors = "CYLTabBarAnimationColors";
    public static final String CYLTabBarAnimationOptions = "CYLTabBarAnimationOptions";
    public static final String CYLTabBarPAGURL = CYLTabBarItemAnimationKeys.CYLTabBarPAGURL;
    public static final String CYLTabBarPAGFilePath = CYLTabBarItemAnimationKeys.CYLTabBarPAGFilePath;
    public static final String CYLTabBarPAGSize = CYLTabBarItemAnimationKeys.CYLTabBarPAGSize;
    public static final String CYLTabBarPAGDarkURL = CYLTabBarItemAnimationKeys.CYLTabBarPAGDarkURL;
    public static final String CYLTabBarPAGDarkFilePath = CYLTabBarItemAnimationKeys.CYLTabBarPAGDarkFilePath;
    public static final String CYLTabBarRiveURL = CYLTabBarItemAnimationKeys.CYLTabBarRiveURL;
    public static final String CYLTabBarRiveFilePath = CYLTabBarItemAnimationKeys.CYLTabBarRiveFilePath;
    public static final String CYLTabBarRiveSize = CYLTabBarItemAnimationKeys.CYLTabBarRiveSize;
    public static final String CYLTabBarRiveDarkURL = CYLTabBarItemAnimationKeys.CYLTabBarRiveDarkURL;
    public static final String CYLTabBarRiveDarkFilePath = CYLTabBarItemAnimationKeys.CYLTabBarRiveDarkFilePath;
    public static final String CYLTabBarRiveDarkColors = CYLTabBarItemAnimationKeys.CYLTabBarRiveDarkColors;
    /**
     * [EN] GIF keys (#605, CYLGIFTabBarItemAnimator.h): a GIF plays once when its tab is selected. [CN] GIF 键（#605）：选中 Tab 时播放一次。
     */
    public static final String CYLTabBarGIFURL = CYLTabBarItemAnimationKeys.CYLTabBarGIFURL;
    public static final String CYLTabBarGIFFilePath = CYLTabBarItemAnimationKeys.CYLTabBarGIFFilePath;
    public static final String CYLTabBarGIFSize = CYLTabBarItemAnimationKeys.CYLTabBarGIFSize;
    public static final String CYLTabBarGIFDarkURL = CYLTabBarItemAnimationKeys.CYLTabBarGIFDarkURL;
    public static final String CYLTabBarGIFDarkFilePath = CYLTabBarItemAnimationKeys.CYLTabBarGIFDarkFilePath;
    /**
     * [EN] SVGA keys (#415, CYLSVGATabBarItemAnimator.h): an SVGA file plays once when its tab is selected (SVGAPlayer-Android). [CN] SVGA 键（#415）：选中 Tab 时播放一次（SVGAPlayer-Android）。
     */
    public static final String CYLTabBarSVGAURL = CYLTabBarItemAnimationKeys.CYLTabBarSVGAURL;
    public static final String CYLTabBarSVGAFilePath = CYLTabBarItemAnimationKeys.CYLTabBarSVGAFilePath;
    public static final String CYLTabBarSVGASize = CYLTabBarItemAnimationKeys.CYLTabBarSVGASize;
    public static final String CYLTabBarSVGADarkURL = CYLTabBarItemAnimationKeys.CYLTabBarSVGADarkURL;
    public static final String CYLTabBarSVGADarkFilePath = CYLTabBarItemAnimationKeys.CYLTabBarSVGADarkFilePath;
    /**
     * [EN] Rive options of `CYLTabBarAnimationURLWithOptions()` (CYLRiveTabBarItemAnimator.h); every value is a string. [CN] `CYLTabBarAnimationURLWithOptions()` 的 Rive 选项；值都是字符串。
     */
    public static final String CYLTabBarAnimationOptionRiveArtboard = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveArtboard;
    public static final String CYLTabBarAnimationOptionRiveStateMachine = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveStateMachine;
    public static final String CYLTabBarAnimationOptionRiveActiveProperty = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveActiveProperty;
    public static final String CYLTabBarAnimationOptionRiveActiveDuration = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveActiveDuration;
    public static final String CYLTabBarAnimationOptionRiveTriggerProperty = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveTriggerProperty;
    public static final String CYLTabBarAnimationOptionRiveColor = "color";
    public static final String CYLTabBarAnimationOptionRiveInput = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveInput;
    public static final String CYLTabBarAnimationOptionRiveTriggerInput = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveTriggerInput;
    public static final String CYLTabBarAnimationOptionRiveAnimation = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveAnimation;
    public static final String CYLTabBarAnimationOptionRiveLegacyRuntime = "legacy";
    public static final String CYLTabBarAnimationOptionRiveNumberInput = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveNumberInput;
    public static final String CYLTabBarAnimationOptionRiveNumberValues = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveNumberValues;
    public static final String CYLTabBarAnimationOptionRiveViewModelInstance = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveViewModelInstance;
    public static final String CYLTabBarAnimationOptionRiveDarkViewModelInstance = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionRiveDarkViewModelInstance;
    public static final String CYLTabBarAnimationOptionTint = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionTint;
    public static final String CYLTabBarAnimationOptionDarkTint = CYLTabBarItemAnimationKeys.CYLTabBarAnimationOptionDarkTint;

    // MARK: - Configuration keys 配置键 (CYLTabBarController (CYLConfiguration))

    public static final String CYLTabBarControllerViewControllers = "CYLTabBarControllerViewControllers";
    public static final String CYLTabBarControllerTabBarItemsAttributes = "CYLTabBarControllerTabBarItemsAttributes";
    public static final String CYLTabBarControllerImageInsets = "CYLTabBarControllerImageInsets";
    public static final String CYLTabBarControllerTitlePositionAdjustment = "CYLTabBarControllerTitlePositionAdjustment";
    public static final String CYLTabBarControllerStyleType = "CYLTabBarControllerStyleType";
    public static final String CYLTabBarControllerContext = "CYLTabBarControllerContext";
    public static final String CYLTabBarControllerPageRegistry = "CYLTabBarControllerPageRegistry";
    public static final String CYLTabBarControllerPageResolver = "CYLTabBarControllerPageResolver";
    public static final String CYLTabBarControllerPageLookupOrder = "CYLTabBarControllerPageLookupOrder";
    public static final String CYLTabBarControllerAutomaticPageRegistration = "CYLTabBarControllerAutomaticPageRegistration";
    public static final String CYLTabBarControllerTabBarItemAnimationSpeed = "CYLTabBarControllerTabBarItemAnimationSpeed";
    /**
     * [EN] The badge a tab shows when the tab bar is built from a configuration (docs/Configuration-File.md, "Badges in a configuration"):
     *      `CYLTabBarItemBadgeValue` is a string ("" or missing: none, "dot": a red dot, anything else: the text; a number becomes its text, 5 -> "5"),
     *      `CYLTabBarItemBadgeAttributes` a map with the `CYLBadgeAttributeKey` keys; when both are set, the value replaces the map's `value`.
     *      The same two keys inside `CYLTabBarControllerPlusButton` give the plus button its badge. `CYLTabBarControllerBadgeAnimationType`
     *      (top level) is the animation of a badge without one of its own. Applied once, when the tab buttons exist; a badge set or cleared
     *      at run time wins afterwards. Same names as iOS.
     * [CN] 由配置创建 TabBar 时 Tab 显示的角标（docs/Configuration-File.md，“配置中的角标”）：`CYLTabBarItemBadgeValue` 为字符串（"" 或缺省：无，
     *      "dot"：红点，其他：文字；数字转为文字，5 -> "5"），`CYLTabBarItemBadgeAttributes` 为包含 `CYLBadgeAttributeKey` 键的 map；两者都有时，
     *      前者替换 map 中的 `value`。`CYLTabBarControllerPlusButton` 中的同名两个键设置 PlusButton 的角标。`CYLTabBarControllerBadgeAnimationType`
     *      （顶层）是没有自身动画的角标所用的动画。Tab 按钮创建后应用一次；之后运行时设置或清除的角标优先。与 iOS 同名。
     */
    public static final String CYLTabBarItemBadgeValue = "CYLTabBarItemBadgeValue";
    public static final String CYLTabBarItemBadgeAttributes = "CYLTabBarItemBadgeAttributes";
    public static final String CYLTabBarControllerBadgeAnimationType = "CYLTabBarControllerBadgeAnimationType";
    /**
     * [EN] The plus button of a configuration (CYLConfigurationPlusButton): a map, and a code-only tap action.
     * [CN] 配置中的 PlusButton（CYLConfigurationPlusButton）：一个 map，以及仅代码可用的点击回调。
     */
    public static final String CYLTabBarControllerPlusButton = "CYLTabBarControllerPlusButton";
    public static final String CYLTabBarControllerPlusButtonAction = "CYLTabBarControllerPlusButtonAction";
    /**
     * [EN] More keys of the plus button map: a background image with the title on it, its place, its vertical center, title
     *      alignment, a title kept visible, and a page of its own (CYLTabBarItemPageIdentifier). Same names as iOS.
     * [CN] PlusButton map 的更多键：标题画在其上的背景图、位置、垂直中心、标题对齐、保持显示标题，以及自己的页面（CYLTabBarItemPageIdentifier）。与 iOS 同名。
     */
    public static final String CYLPlusButtonBackgroundImage = "CYLPlusButtonBackgroundImage";
    public static final String CYLPlusButtonIndexInTabBar = "CYLPlusButtonIndexInTabBar";
    public static final String CYLPlusButtonCenterYMultiplier = "CYLPlusButtonCenterYMultiplier";
    public static final String CYLPlusButtonCenterYOffset = "CYLPlusButtonCenterYOffset";
    public static final String CYLPlusButtonAlignsTitle = "CYLPlusButtonAlignsTitle";
    /**
     * [EN] Keeps the tab bar symmetric around the plus button (true by default, also when the key is absent): both sides hold the same
     *      number of items, extra tabs fold into "More", and no custom plus index acts. false restores the previous release, except the
     *      fixes named under "What changes for existing apps" in docs/PlusButton-Symmetry.md.
     *      The configuration key of `CYLPlusButtonSubclassing.keepsTabBarItemsSymmetric()` (docs/PlusButton-Symmetry.md).
     * [CN] 让 TabBar 以 PlusButton 为中心左右对称（默认 true，缺省键同样为 true）：两侧项数相同，多出的 Tab 折叠进「更多」，自定义的 PlusButton
     *      位置不再生效。false 恢复上一个版本的行为（该文档 “What changes for existing apps” 中列出的修复除外）。对应 `CYLPlusButtonSubclassing.keepsTabBarItemsSymmetric()` 的配置键（docs/PlusButton-Symmetry.md）。
     */
    public static final String CYLPlusButtonKeepsItemsSymmetric = "CYLPlusButtonKeepsItemsSymmetric";
    public static final String CYLPlusButtonKeepsTitleVisible = "CYLPlusButtonKeepsTitleVisible";
    /**
     * [EN] iOS Liquid Glass: shows the selection under the plus button while its own page is selected. Android always shows
     *      it, so the key is read only on iOS; same name for one configuration on both.
     * [CN] iOS 液态玻璃：选中 PlusButton 自己的页面时，在其下方显示选中效果。Android 总是显示，因此只有 iOS 读取该键；同名以便两端共用一份配置。
     */
    public static final String CYLPlusButtonShowsSelection = "CYLPlusButtonShowsSelection";
    /**
     * [EN] The plus button's size in dp ("{55, 80}" or [55, 80]), as a subclass sets it. [CN] PlusButton 的尺寸（dp，"{55, 80}" 或 [55, 80]），与子类设置的相同。
     */
    public static final String CYLPlusButtonSize = "CYLPlusButtonSize";
    /**
     * [EN] The size (dp) the plus button's images are drawn at, aspect fit. [CN] PlusButton 图片的绘制尺寸（dp），等比缩放。
     */
    public static final String CYLPlusButtonImageSize = "CYLPlusButtonImageSize";
    /**
     * [EN] Appearance and interactions: "light" / "dark" / "system" (iOS only: Android follows the system), a tap animation
     *      name ("bounce"...), swiping on the tab bar to switch tabs.
     * [CN] 外观与交互："light" / "dark" / "system"（仅 iOS：Android 跟随系统）、点击动画名称（"bounce" 等）、在 TabBar 上滑动切换 Tab。
     */
    public static final String CYLTabBarControllerUserInterfaceStyle = "CYLTabBarControllerUserInterfaceStyle";
    public static final String CYLTabBarControllerTabButtonTapAnimation = "CYLTabBarControllerTabButtonTapAnimation";
    public static final String CYLTabBarControllerSwipeToSwitchTab = "CYLTabBarControllerSwipeToSwitchTab";
    /**
     * [EN] The identifiers of the tabs that need login (`cyl_loginRequiredTabBarItemIdentifiers`, #19). [CN] 需要登录的 Tab 的标识（#19）。
     */
    public static final String CYLTabBarControllerLoginRequiredTabBarItemIdentifiers = "CYLTabBarControllerLoginRequiredTabBarItemIdentifiers";
    /**
     * [EN] A memory warning unloads the unselected tabs (`unloadsUnselectedViewsOnMemoryWarning`, #426). [CN] 内存警告时卸载未选中的 Tab（#426）。
     */
    public static final String CYLTabBarControllerUnloadsUnselectedViewsOnMemoryWarning = "CYLTabBarControllerUnloadsUnselectedViewsOnMemoryWarning";
    /**
     * [EN] The tabs a memory warning never unloads (`cyl_keepsLoadedTabBarItemIdentifiers`). [CN] 内存警告时不卸载的 Tab（`cyl_keepsLoadedTabBarItemIdentifiers`）。
     */
    public static final String CYLTabBarControllerKeepsLoadedTabBarItemIdentifiers = "CYLTabBarControllerKeepsLoadedTabBarItemIdentifiers";
    /**
     * [EN] Skins of a configuration (see CYLTabBarConfigurationTheme). [CN] 配置中的皮肤（见 CYLTabBarConfigurationTheme）。
     */
    // [EN] Android only: every tab in the bar, no "More" (CYLTabBarController.cyl_showsAllTabs). [CN] 仅 Android：所有 Tab 都显示在 TabBar 中，没有「更多」。
    public static final String CYLTabBarControllerShowsAllTabs = "CYLTabBarControllerShowsAllTabs";
    /**
     * [EN] "fixed" (default) or "scrollable" (`CYLTabBar.cyl_scrollMode`), and the space each tab gets in the scrollable mode, in dp
     *      (`cyl_itemSpaceInScrollMode`, default 24). See docs/Tab-Bar-Scroll.md.
     * [CN] "fixed"（默认）或 "scrollable"（`CYLTabBar.cyl_scrollMode`），以及滚动模式下每个 Tab 的间距（dp，`cyl_itemSpaceInScrollMode`，
     *      默认 24）。见 docs/Tab-Bar-Scroll.md。
     */
    public static final String CYLTabBarControllerScrollMode = "CYLTabBarControllerScrollMode";
    public static final String CYLTabBarControllerItemSpaceInScrollMode = "CYLTabBarControllerItemSpaceInScrollMode";
    public static final String CYLTabBarControllerThemes = "CYLTabBarControllerThemes";
    public static final String CYLTabBarControllerThemeIdentifier = "CYLTabBarControllerThemeIdentifier";
    public static final String CYLTabBarControllerDarkThemeIdentifier = "CYLTabBarControllerDarkThemeIdentifier";
    public static final String CYLTabBarControllerThemeManagerName = "CYLTabBarControllerThemeManagerName";
    /**
     * [EN] Localized texts of a configuration (see CYLTabBarConfigurationLocalization, docs/Configuration-File.md).
     * [CN] 配置中的本地化文本（见 CYLTabBarConfigurationLocalization、docs/Configuration-File.md）。
     */
    public static final String CYLTabBarControllerLocalization = "CYLTabBarControllerLocalization";
    /**
     * [EN] A resource route to a configuration file (CYLResourceRoute, docs/Resource-Routes.md); the other keys win over the file's.
     * [CN] 指向配置文件的资源路由（CYLResourceRoute，docs/Resource-Routes.md）；其他键覆盖文件中的键。
     */
    public static final String CYLTabBarControllerConfigurationRoute = "CYLTabBarControllerConfigurationRoute";
    /**
     * [EN] A resource route to a tab bar manifest (CYLTabBarManifest); the other keys win over its configuration.
     * [CN] 指向 TabBar 配置清单的资源路由（CYLTabBarManifest）；其他键覆盖清单的配置。
     */
    public static final String CYLTabBarControllerManifestRoute = "CYLTabBarControllerManifestRoute";
    /**
     * [EN] The version of the configuration as a whole, as Firebase Remote Config versions a template: an object with
     *      `versionNumber` (a whole number that only grows; a rollback publishes the old content under a new, higher number),
     *      and optionally `updateTime` (ISO 8601), `description`, `updateOrigin` and `updateType`. A Remote Config template's
     *      `version` is read into this key. A remote configuration with a lower number than the app's own is not applied
     *      (docs/Configuration-File.md, "Versions and routes").
     * [CN] 整份配置的版本，与 Firebase Remote Config 对模板的版本管理一致：对象，包含 `versionNumber`（只增不减的整数；回滚会以新的更大的编号
     *      发布旧内容），以及可选的 `updateTime`（ISO 8601）、`description`、`updateOrigin`、`updateType`。Remote Config 模板的 `version` 会读入这个键。
     *      编号低于 App 自带配置的远程配置不会被应用（docs/Configuration-File.md，“Versions and routes”）。
     */
    public static final String CYLTabBarControllerConfigurationVersion = "CYLTabBarControllerConfigurationVersion";
    public static final String CYLTabBarLocalizationTableName = "CYLTabBarLocalizationTableName";
    public static final String CYLTabBarLocalizationPath = "CYLTabBarLocalizationPath";
    public static final String CYLTabBarLocalizationBundleName = "CYLTabBarLocalizationBundleName";
    public static final String CYLTabBarThemeIdentifier = "CYLTabBarThemeIdentifier";
    public static final String CYLTabBarThemeValues = "CYLTabBarThemeValues";
    public static final String CYLTabBarBackgroundColor = "CYLTabBarBackgroundColor";
    /** [EN] A skin value: the bar's interface style, "light", "dark" or "system", as on iOS. [CN] 皮肤值：TabBar 的界面样式，"light"、"dark" 或 "system"，与 iOS 相同。 */
    public static final String CYLTabBarUserInterfaceStyle = "CYLTabBarUserInterfaceStyle";
    public static final String CYLTabBarShadowColor = "CYLTabBarShadowColor";
    /**
     * [EN] Skin values for every tab's badge (first in the Mini Program, now on every platform): the badge color, and the offset of the badge from its
     *      default place, "{x, y}" or [x, y] in dp. A tab whose `CYLTabBarItemBadgeAttributes` sets `color` / `centerOffset` keeps its own.
     * [CN] 作用于所有 Tab 角标的皮肤值（最初只在小程序，现在所有平台都支持）：角标颜色，以及角标相对默认位置的偏移，"{x, y}" 或 [x, y]，单位 dp。
     *      在 `CYLTabBarItemBadgeAttributes` 中设置了 `color` / `centerOffset` 的 Tab 保留自己的值。
     */
    public static final String CYLTabBarItemBadgeBackgroundColor = "CYLTabBarItemBadgeBackgroundColor";
    public static final String CYLTabBarItemBadgePositionAdjustment = "CYLTabBarItemBadgePositionAdjustment";
    /**
     * [EN] Skin value names of the bar's images and item layout, as on iOS (`UITabBarAppearance`). [CN] TabBar 图片与 Item 布局的皮肤值名称，与 iOS 相同（`UITabBarAppearance`）。
     */
    public static final String CYLTabBarBackgroundImage = "CYLTabBarBackgroundImage";
    public static final String CYLTabBarShadowImage = "CYLTabBarShadowImage";
    /**
     * [EN] "centered", "fill" or "automatic". [CN] "centered"、"fill" 或 "automatic"。
     */
    public static final String CYLTabBarStackedItemPositioning = "CYLTabBarStackedItemPositioning";
    /**
     * [EN] dp; 0: an equal share. [CN] dp；0 表示平分。
     */
    public static final String CYLTabBarStackedItemWidth = "CYLTabBarStackedItemWidth";
    /**
     * [EN] dp between centered items. [CN] 居中的 Item 之间的间距（dp）。
     */
    public static final String CYLTabBarStackedItemSpacing = "CYLTabBarStackedItemSpacing";

    // MARK: - Notifications 通知 (names, posted through CYLNotificationCenter)

    public static final String CYLTabBarItemAnimationPlayingNotification = "CYLTabBarItemAnimationPlayingNotification";
    public static final String CYLTabBarItemAnimationViewDidAddNotification = "CYLTabBarItemAnimationViewDidAddNotification";
    public static final String CYLThemeDidChangeNotification = "CYLThemeDidChangeNotification";
    public static final String CYLTabBarMinimizeDidChangeNotification = "CYLTabBarMinimizeDidChangeNotification";

    // MARK: - Tab change notifications Tab 变化通知 (as on iOS; observe with CYLNotificationCenter)

    /**
     * [EN] A tab's title (or selected title) changed in place; object: the tab's page. [CN] Tab 的标题（或选中标题）原地变化；object 为该 Tab 的页面。
     */
    public static final String CYLTabBarItemTitleDidChangeNotification = "CYLTabBarItemTitleDidChangeNotification";
    /**
     * [EN] The width of one tab changed (the tab bar was laid out with another width); object: the tab bar. [CN] 一个 Tab 的宽度变化（TabBar 以新的宽度布局）；object 为 TabBar。
     */
    public static final String CYLTabBarItemWidthDidChangeNotification = "CYLTabBarItemWidthDidChangeNotification";
    /**
     * [EN] `cyl_loggedIn` was set (logged in or out); object: the tab bar controller. [CN] 设置了 `cyl_loggedIn`（登录或退出登录）；object 为 TabBarController。
     */
    public static final String CYLTabBarLoginStateDidChangeNotification = "CYLTabBarLoginStateDidChangeNotification";
    /**
     * [EN] `tabBarStyleType` changed; object: the tab bar controller. [CN] `tabBarStyleType` 变化；object 为 TabBarController。
     */
    public static final String CYLTabBarStyleTypeDidChangeNotification = "CYLTabBarStyleTypeDidChangeNotification";
    /**
     * [EN] A tab's icon changed (image keys, URLs, `setTabBarItemIcon`, an icon view provider); object: the tab's page. [CN] Tab 的图标变化；object 为该 Tab 的页面。
     */
    public static final String CYLTabBarItemIconDidChangeNotification = "CYLTabBarItemIconDidChangeNotification";
    /**
     * [EN] Any in-place change of a tab, after the two above; object: the tab's page. [CN] Tab 的任何原地变化，在上面两个之后发送；object 为该 Tab 的页面。
     */
    public static final String CYLTabBarItemDidChangeNotification = "CYLTabBarItemDidChangeNotification";
    /**
     * [EN] A skin was applied (or removed); object: the tab bar controller. [CN] 应用（或移除）了皮肤；object 为 TabBarController。
     */
    public static final String CYLTabBarControllerThemeDidApplyNotification = "CYLTabBarControllerThemeDidApplyNotification";
    /**
     * [EN] userInfo keys. [CN] userInfo 的 key。
     */
    public static final String CYLTabBarControllerKey = "CYLTabBarControllerKey";
    public static final String CYLTabBarItemIndexKey = "CYLTabBarItemIndexKey";
    public static final String CYLTabBarItemViewControllerKey = "CYLTabBarItemViewControllerKey";
    public static final String CYLTabBarItemKey = "CYLTabBarItemKey";
    public static final String CYLTabBarItemChangedAttributesKey = "CYLTabBarItemChangedAttributesKey";
    public static final String CYLTabBarItemOldTitleKey = "CYLTabBarItemOldTitleKey";
    public static final String CYLTabBarItemIconViewProviderKey = "CYLTabBarItemIconViewProviderKey";
    public static final String CYLPlusButtonKey = "CYLPlusButtonKey";
    public static final String CYLTabBarThemeKey = "CYLTabBarThemeKey";
    /**
     * [EN] The tab indexes a skin applies to (`List<Int>`; iOS: `NSIndexSet`). [CN] 皮肤作用的 Tab 下标（`List<Int>`；iOS 为 `NSIndexSet`）。
     */
    public static final String CYLTabBarItemIndexesKey = "CYLTabBarItemIndexesKey";
    public static final String CYLTabBarItemIdentifiersKey = "CYLTabBarItemIdentifiersKey";

    // MARK: - Sizes 尺寸 (dp)

    /**
     * [EN] The icon placeholder size, in dp (iOS: 30 pt). [CN] 图标占位尺寸（dp；iOS 为 30 pt）。
     */
    public static final float CYLTabBarItemImagePlaceholderWidth = 30f;
    public static final float CYLTabBarItemImagePlaceholderHeight = 30f;
    /**
     * [EN] The iOS tab bar height, in dp (iOS: 49 pt). Since 2026-11-22 it is no longer the default: see `CYLDefaultTabBarHeight`.
     * [CN] iOS 的 TabBar 高度（dp；iOS 为 49 pt）。2026-11-22 起不再是默认值：见 `CYLDefaultTabBarHeight`。
     */
    public static final float CYLTabBarHeight = 49f;

    /**
     * [EN] The height of a CYLTabBarController without `tabBarHeight`, in dp (64), above the bottom safe area: the navigation bar of the system
     *      apps on Android 17 (API 37, Clock and Phone measured 2026-12-01). Until then the default was `cyl_systemTabBarHeight(context)`, the
     *      theme's Material height (80 or 56), which leaves the icon far from the title in the FlatDesign style (owner decision 2026-12-01).
     * [CN] 未设置 `tabBarHeight` 的 CYLTabBarController 的高度（dp，64），位于底部安全区之上：即 Android 17（API 37）系统应用的导航栏（2026-12-01 实测时钟与电话）。
     *      此前默认值为 `cyl_systemTabBarHeight(context)`，即主题中的 Material 高度（80 或 56），扁平样式下图标与标题相距过远（负责人决定 2026-12-01）。
     */
    public static final float CYLDefaultTabBarHeight = 64f;

    /**
     * [EN] The Material 3 navigation bar's height, in dp (80): the system tab bar height when the theme does not say
     *      otherwise, as `cyl_systemTabBarHeight` reports it. [CN] Material 3 导航栏高度（dp，80）：主题未另行说明时 `cyl_systemTabBarHeight` 的返回值。
     */
    public static final float CYLSystemTabBarHeightMaterial3 = 80f;

    /**
     * [EN] The Material 2 bottom navigation height, in dp (56). [CN] Material 2 底部导航高度（dp，56）。
     */
    public static final float CYLSystemTabBarHeightMaterial2 = 56f;

    /**
     * [EN] The height of the system tab bar (Material `BottomNavigationView`) in this context's theme, in dp: the
     *      `android:minHeight` of the theme's `bottomNavigationStyle` (Material 3: 80), else Material 2's
     *      `design_bottom_navigation_height` (56), else 80 (an app without the Material library: the current Android
     *      navigation bar). No longer the default height of CYLTabBarController (`CYLDefaultTabBarHeight`): an app that wants its theme's
     *      Material height sets `tabBarHeight` to this value. The library does not
     *      depend on Material: the theme attribute and the dimension are looked up by name.
     * [CN] 本 context 主题中系统 TabBar（Material `BottomNavigationView`）的高度（dp）：主题 `bottomNavigationStyle` 的 `android:minHeight`
     *      （Material 3：80），否则为 Material 2 的 `design_bottom_navigation_height`（56），否则为 80（没有 Material 库的 App：当前 Android 导航栏）。
     *      它已不是 CYLTabBarController 的默认高度（见 `CYLDefaultTabBarHeight`）：需要主题 Material 高度的 App 把 `tabBarHeight` 设为此值。库不依赖
     *      Material：主题属性与尺寸按名称查找。
     */
    public static float cyl_systemTabBarHeight(@NonNull Context context) {
        Resources resources = context.getResources();
        float density = resources.getDisplayMetrics().density;
        String packageName = context.getPackageName();
        int styleAttr = resources.getIdentifier("bottomNavigationStyle", "attr", packageName);
        if (styleAttr != 0) {
            TypedValue value = new TypedValue();
            if (context.getTheme().resolveAttribute(styleAttr, value, true) && value.resourceId != 0) {
                TypedArray array = context.obtainStyledAttributes(value.resourceId, new int[]{android.R.attr.minHeight});
                try {
                    int minHeight = array.getDimensionPixelSize(0, 0);
                    if (minHeight > 0) {
                        return minHeight / density;
                    }
                } finally {
                    array.recycle();
                }
            }
        }
        int dimen = resources.getIdentifier("design_bottom_navigation_height", "dimen", packageName);
        if (dimen != 0) {
            return resources.getDimension(dimen) / density;
        }
        return CYLSystemTabBarHeightMaterial3;
    }

    /**
     * [EN] The default plus button index: the middle of the tabs. [CN] 默认 PlusButton 下标：Tab 的中间。
     */
    public static int defaultPlusButtonIndex(int tabsCount) {
        return tabsCount / 2;
    }

    @NonNull
    public static String describe(@NonNull Object value) {
        return String.valueOf(value);
    }

    // MARK: - Tab animations (CYLConstants.h) 动画

    /**
     * [EN] `+cyl_tabBarItemAnimationSizeValue:fromNormalImage:`: the animation size, else the normal image's size (dp), else the
     *      icon placeholder size.
     * [CN] 动画尺寸，否则普通图片的尺寸（dp），否则图标占位尺寸。
     */
    public static CYLSize cyl_tabBarItemAnimationSizeValue(@androidx.annotation.Nullable CYLSize animationSize, @androidx.annotation.Nullable android.graphics.drawable.Drawable normalImage) {
        if (animationSize != null && (animationSize.getWidth() != 0f || animationSize.getHeight() != 0f)) {
            return animationSize;
        }
        if (normalImage != null && normalImage.getIntrinsicWidth() > 0 && normalImage.getIntrinsicHeight() > 0) {
            float density = android.content.res.Resources.getSystem().getDisplayMetrics().density;
            return new CYLSize(normalImage.getIntrinsicWidth() / density, normalImage.getIntrinsicHeight() / density);
        }
        return new CYLSize(CYLTabBarItemImagePlaceholderWidth, CYLTabBarItemImagePlaceholderHeight);
    }

    /**
     * [EN] `+cyl_getTureLottieSizeValue:fromNormalImage:` (deprecated): use `cyl_tabBarItemAnimationSizeValue`. [CN] 请使用 `cyl_tabBarItemAnimationSizeValue`。
     */
    @Deprecated
    public static CYLSize cyl_getTureLottieSizeValue(@androidx.annotation.Nullable CYLSize lottieSize, @androidx.annotation.Nullable android.graphics.drawable.Drawable normalImage) {
        return cyl_tabBarItemAnimationSizeValue(lottieSize, normalImage);
    }

    /**
     * [EN] `+cyl_registerDarkLottieURL:forLottieURL:` (deprecated): use the `CYLTabBarAnimationDarkURL` key. [CN] 请使用 `CYLTabBarAnimationDarkURL` 键。
     */
    @Deprecated
    public static void cyl_registerDarkLottieURL(@androidx.annotation.NonNull String darkLottieURL, @androidx.annotation.NonNull String lottieURL) {
        CYLTabBarItemAnimationStyleSource.INSTANCE.registerDarkURL(darkLottieURL, lottieURL);
    }

    /**
     * [EN] `+cyl_registerLottieDarkColors:forLottieURL:` (deprecated): use the `CYLTabBarAnimationDarkColors` key. [CN] 请使用 `CYLTabBarAnimationDarkColors` 键。
     */
    @Deprecated
    public static void cyl_registerLottieDarkColors(@androidx.annotation.NonNull java.util.Map<String, Integer> darkColors, @androidx.annotation.NonNull String lottieURL) {
        CYLTabBarItemAnimationStyleSource.INSTANCE.registerDarkColors(darkColors, lottieURL);
    }

    /**
     * [EN] `+cyl_lottieDarkColorsForLottieURL:` (deprecated). [CN] 已废弃。
     */
    @Deprecated
    @androidx.annotation.Nullable
    public static java.util.Map<String, Integer> cyl_lottieDarkColorsForLottieURL(@androidx.annotation.NonNull String lottieURL) {
        return CYLTabBarItemAnimationStyleSource.INSTANCE.darkColorsForURL(lottieURL);
    }

    /**
     * [EN] `+cyl_hasDarkLottieURLs` (deprecated). [CN] 已废弃。
     */
    @Deprecated
    public static boolean cyl_hasDarkLottieURLs() {
        return CYLTabBarItemAnimationStyleSource.INSTANCE.hasDarkURLs();
    }

    /**
     * [EN] `+cyl_hasDarkLottieForLottieURL:` (deprecated). [CN] 已废弃。
     */
    @Deprecated
    public static boolean cyl_hasDarkLottieForLottieURL(@androidx.annotation.NonNull String lottieURL) {
        return CYLTabBarItemAnimationStyleSource.INSTANCE.hasDarkStyleForURL(lottieURL);
    }

    /**
     * [EN] `+isTabBarItemAnimationEnabledWithURLs:tabBarItemsAttributes:`: an animation library is in the app, and `urls` is
     *      not empty or a tab names an animation file (#477, any tab).
     * [CN] App 中有动画库，且 `urls` 非空或有 Tab 指定了动画文件（#477，任一 Tab）。
     */
    public static boolean isTabBarItemAnimationEnabledWithURLs(@androidx.annotation.Nullable java.util.List<String> urls, @androidx.annotation.Nullable java.util.List<? extends java.util.Map<String, ?>> tabBarItemsAttributes) {
        if (CYLTabBarItemAnimatorRegistry.Companion.animators().isEmpty()) {
            return false;
        }
        if (urls != null && !urls.isEmpty()) {
            return true;
        }
        if (tabBarItemsAttributes != null) {
            for (java.util.Map<String, ?> item : tabBarItemsAttributes) {
                if (item != null && CYLTabBarItemAnimationHostKt.CYLTabBarItemAttributesHaveAnimationFile(castAttributes(item))) {
                    return true;
                }
            }
        }
        return false;
    }

    /**
     * [EN] `+isLottieEnabledFromlottieURLs:tabBarItemsAttributes:` (deprecated). [CN] 已废弃。
     */
    @Deprecated
    public static boolean isLottieEnabledFromlottieURLs(@androidx.annotation.Nullable java.util.List<String> lottieURLs, @androidx.annotation.Nullable java.util.List<? extends java.util.Map<String, ?>> tabBarItemsAttributes) {
        return isTabBarItemAnimationEnabledWithURLs(lottieURLs, tabBarItemsAttributes);
    }

    @SuppressWarnings("unchecked")
    private static java.util.Map<String, Object> castAttributes(java.util.Map<String, ?> item) {
        return (java.util.Map<String, Object>) item;
    }
}
