//
//  CYLTabBarController+CYLSetUp.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit

#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif
#if canImport(CYLBadge)
import CYLBadge
#endif
/**
 * [EN] The body of the designated initializer and the members that depend on the style, translated from Objective-C
 *      (`-initWithConfiguration:`, `-setTabBarStyleType:`, `-noNeedUIDesignCompatibility`; docs/Swift-Migration.md, the class switch).
 * [CN] 指定初始化方法的主体以及依赖样式的成员，已从 Objective-C 翻译（`-initWithConfiguration:`、`-setTabBarStyleType:`、`-noNeedUIDesignCompatibility`；
 *      docs/Swift-Migration.md，类迁移）。
 */
extension CYLTabBarController {

    /**
     * [EN] The order the pages of a configuration are looked up in: its own order, without the automatic registration when the
     *      configuration switches it off.
     * [CN] 配置中页面的查找顺序：配置自己的顺序；配置关闭自动注册时去掉自动注册。
     */
    private static func cylPageLookupOrder(of normalized: [String: Any]) -> [String] {
        var order = (normalized[cylTabBarControllerPageLookupOrder] as? [String]) ?? CYLTabBarPageRegistry.defaultPageLookupOrder
        if let automatic = normalized[cylTabBarControllerAutomaticPageRegistration] as? NSNumber, !automatic.boolValue {
            order.removeAll { $0 == cylTabBarPageSourceAutomaticRegistration }
        }
        return order
    }

        /**
     * [EN] The page provider block of a configuration. A block that Objective-C (or React Native, Flutter) put into the dictionary
     *      is an `NSBlock`, which `as? CYLTabBarPageProvider` cannot cast to a Swift closure, so it is reinterpreted as the block it is.
     * [CN] 配置中的页面提供者 block。Objective-C（或 React Native、Flutter）放入字典的 block 是 `NSBlock`，`as? CYLTabBarPageProvider` 无法把它
     *      转换为 Swift 闭包，因此按它实际的 block 类型重新解释。
     */
    private static func cylPageProvider(_ value: Any?) -> CYLTabBarPageProvider? {
        guard let object = value as AnyObject?, let blockClass = NSClassFromString("NSBlock"), object.isKind(of: blockClass) else {
            return nil
        }
        let block = unsafeBitCast(object, to: (@convention(block) (String, [String: Any]) -> UIViewController?).self)
        return { block($0, $1) }
    }

    /**
     * [EN] The plus button's action block of a configuration. As the page provider: a block that Objective-C, React Native, Flutter
     *      or `CYLTabBarHostView` puts in the dictionary is an `NSBlock`, which `as? (CYLPlusButton) -> Void` cannot convert (the
     *      action was silently dropped), so it is reinterpreted as the block it is.
     * [CN] 配置中 PlusButton 的回调 block。与页面提供者相同：Objective-C、React Native、Flutter 或 `CYLTabBarHostView` 放入字典的 block 是 `NSBlock`，
     *      `as? (CYLPlusButton) -> Void` 无法转换（回调会被悄悄丢弃），因此按它实际的 block 类型重新解释。
     */
    private static func cylPlusButtonAction(_ value: Any?) -> ((CYLPlusButton) -> Void)? {
        guard let object = value as AnyObject?, let blockClass = NSClassFromString("NSBlock"), object.isKind(of: blockClass) else {
            return value as? ((CYLPlusButton) -> Void)
        }
        let block = unsafeBitCast(object, to: (@convention(block) (CYLPlusButton) -> Void).self)
        return { block($0) }
    }

/**
     * [EN] Sets the tab bar controller up from a configuration, in the order that matters: the style first (it decides how
     *      `viewControllers` is read), the tab bar, the context (the plus button lookup), the tabs (excluded ones are skipped and
     *      recorded), then the options. Pages named by identifier are resolved before the plus button is registered.
     * [CN] 根据配置设置 TabBarController，顺序很重要：先样式（它决定如何读取 `viewControllers`）、TabBar、context（PlusButton 的查找），然后是各个 Tab
     *      （被排除的 Tab 会被跳过并记录），最后是各选项。按标识命名的页面先于 PlusButton 的注册被解析。
     */
    func cylSetUp(withConfiguration configuration: [String: Any]) {
        #if DEBUG || BETA
        if !Thread.isMainThread {
            NSLog("🔴 CYLTabBarController: created off the main thread; UIKit objects must be created on the main thread.")
        }
        #endif
        let normalized = CYLTabBarController.cyl_normalizedConfiguration(configuration)
        var tabBarItemsAttributes = (normalized[cylTabBarControllerTabBarItemsAttributes] as? [[String: Any]]) ?? []
        var viewControllers = normalized[cylTabBarControllerViewControllers] as? [UIViewController]
        // [EN] Set by the host views, which do not reorder: before the tabs are set, so no saved order is applied to them.
        // [CN] 由不支持排序的宿主视图设置：需在设置 Tab 之前生效，避免应用已保存的顺序。
        if (normalized["_CYLTabBarControllerKeepsTabOrder"] as? NSNumber)?.boolValue == true {
            cylMoreSheetState.reorderingEnabled = false
        }
        let keepsEmpty = (normalized["_CYLTabBarControllerKeepsEmptyViewControllers"] as? NSNumber)?.boolValue ?? false
        if viewControllers?.isEmpty == true && !keepsEmpty {
            viewControllers = nil
        }
        let viewControllersFromCode = viewControllers != nil
        // [EN] `init()` loads the view before this runs, so the app may have assigned tabs in `viewDidLoad` already: a
        //      configuration that names no tabs keeps them.
        // [CN] `init()` 会在本方法之前加载 view，App 可能已在 `viewDidLoad` 中赋过 Tab：配置没有指定 Tab 时保留它们。
        let namesNoTabs = !viewControllersFromCode && tabBarItemsAttributes.isEmpty
        let appTabs: [UIViewController]? = namesNoTabs && !(self.viewControllers ?? []).isEmpty
            ? cylViewControllersByRemovingPlusSlot(self.viewControllers) : nil
        let appAttributes = appTabs == nil ? nil : self.tabBarItemsAttributes
        let skippedTabs = NSMutableArray()
        var pageRegistry: CYLTabBarPageProviding?
        var pageResolver: CYLTabBarPageProvider?
        var pageLookupOrder: [String]?
        if !viewControllersFromCode {
            pageRegistry = normalized[cylTabBarControllerPageRegistry] as? CYLTabBarPageProviding
            pageResolver = Self.cylPageProvider(normalized[cylTabBarControllerPageResolver])
            pageLookupOrder = Self.cylPageLookupOrder(of: normalized)
            let keptItems = NSMutableArray()
            viewControllers = CYLTabBarPageRegistry.pages(
                ofTabs: Self.cylResolvableTabs(tabBarItemsAttributes, skipped: skippedTabs), registry: pageRegistry, resolver: pageResolver,
                lookupOrder: pageLookupOrder, keptTabs: keptItems, skipped: skippedTabs)
            tabBarItemsAttributes = (keptItems as? [[String: Any]]) ?? []
        }
        let imageInsets = (normalized[cylTabBarControllerImageInsets] as? NSValue)?.uiEdgeInsetsValue ?? .zero
        let titlePositionAdjustment = (normalized[cylTabBarControllerTitlePositionAdjustment] as? NSValue)?.uiOffsetValue ?? .zero
        let styleType = CYLTabBarStyleType(rawValue: (normalized[cylTabBarControllerStyleType] as? NSNumber)?.intValue ?? 0) ?? .default
        let context = normalized[cylTabBarControllerContext] as? String
        var plusButtonShowsSelection = false
        if var plusButtonAttributes = normalized[cylTabBarControllerPlusButton] as? [String: Any] {
            plusButtonShowsSelection = (plusButtonAttributes[cylPlusButtonShowsSelection] as? NSNumber)?.boolValue ?? false
            // [EN] The plus button's page by identifier: resolved like a tab's page. [CN] 按标识指定的 PlusButton 页面：与 Tab 的页面一样解析。
            if let plusPageIdentifier = plusButtonAttributes[cylTabBarItemPageIdentifier] as? String, !plusPageIdentifier.isEmpty {
                let pages = CYLTabBarPageRegistry.pages(
                    ofTabs: [[cylTabBarItemPageIdentifier: plusPageIdentifier]],
                    registry: normalized[cylTabBarControllerPageRegistry] as? CYLTabBarPageProviding,
                    resolver: Self.cylPageProvider(normalized[cylTabBarControllerPageResolver]),
                    lookupOrder: Self.cylPageLookupOrder(of: normalized), keptTabs: nil, skipped: nil)
                if let page = pages.first {
                    if (page.title ?? "").isEmpty, let plusTitle = plusButtonAttributes[cylTabBarItemTitle] as? String, !plusTitle.isEmpty {
                        page.title = plusTitle
                    }
                    plusButtonAttributes[cylConfigurationPlusButtonPageKey] = page
                    if plusButtonAttributes[cylPlusButtonIndexInTabBar] == nil {
                        plusButtonAttributes[cylPlusButtonIndexInTabBar] = tabBarItemsAttributes.count / 2
                    }
                }
            }
            CYLPlusButton.cyl_register(attributes: plusButtonAttributes,
                                       action: Self.cylPlusButtonAction(normalized[cylTabBarControllerPlusButtonAction]), context: context)
        }

        self.imageInsets = imageInsets
        self.titlePositionAdjustment = titlePositionAdjustment
        self.tabBarItemsAttributes = appAttributes ?? (tabBarItemsAttributes as [[AnyHashable: Any]])
        if plusButtonShowsSelection {
            objc_setAssociatedObject(self, CYLUtilsKeys.key("cyl_plusButtonShowsSelection"), NSNumber(value: true), .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
        pagesFromPageIdentifiers = !viewControllersFromCode
        self.pageRegistry = pageRegistry
        self.pageResolver = pageResolver
        self.pageLookupOrder = pageLookupOrder
        pagesByPageIdentifier = viewControllersFromCode ? nil
            : Self.cylPagesByPageIdentifier(ofPages: viewControllers ?? [], tabs: tabBarItemsAttributes)
        // [EN] FlatDesign only (the FlatDesign subspec implements it): records the default appearance. [CN] 仅扁平样式（由扁平样式子库实现）：记录默认外观。
        let recordAppearance = NSSelectorFromString("cyl_recordDefaultStandardAppearance")
        if responds(to: recordAppearance) {
            perform(recordAppearance)
        }
        // [EN] Step 1, with the setter: before `viewControllers`, which reads the style. [CN] 步骤 1，必须用 setter：在读取样式的 `viewControllers` 之前。
        cylSetTabBarStyleType(styleType)
        _ = cyl_tabBar
        // [EN] Step 2, with the setter: before `viewControllers`, which reads the context (the style and the plus button lookup). [CN] 步骤 2，必须用 setter：在 `viewControllers` 之前。
        cylApplyContext(context)
        if viewControllersFromCode {
            viewControllers = cylViewControllersByRemovingPlusSlot(viewControllers)
            var keptItems: [[String: Any]] = []
            var keptViewControllers: [UIViewController] = []
            let vcs = viewControllers ?? []
            for index in 0..<max(tabBarItemsAttributes.count, vcs.count) {
                let item = index < tabBarItemsAttributes.count ? tabBarItemsAttributes[index] : nil
                if let item, (item[CYLConfigurationValues.excludedKey] as? NSNumber)?.boolValue == true {
                    skippedTabs.add(CYLTabBarSkippedTab.skippedTab(
                        with: .excluded, pageIdentifier: CYLTabBarPageRegistry.pageIdentifier(ofTab: item), attributes: item,
                        detail: item[CYLConfigurationValues.exclusionReasonKey] as? String))
                    continue
                }
                if let item { keptItems.append(item) }
                if index < vcs.count { keptViewControllers.append(vcs[index]) }
            }
            tabBarItemsAttributes = keptItems
            viewControllers = keptViewControllers
            self.tabBarItemsAttributes = keptItems
        }
        self.skippedTabs = (skippedTabs as? [CYLTabBarSkippedTab]) ?? []
        // [EN] Step 3, with the setter: after the style (the flat tab bar uses KVC). [CN] 步骤 3，必须用 setter：在样式之后（扁平 TabBar 使用 KVC）。
        let badgePages = viewControllers ?? []
        self.viewControllers = appTabs ?? viewControllers
        cylAdoptPendingPages()
        // [EN] Badges from the configuration, once the tab buttons exist (PR #813, step 4). [CN] 配置中的角标，在 Tab 按钮创建后显示（PR #813 第 4 步）。
        cylApplyConfigurationBadges(normalized, items: tabBarItemsAttributes, pages: badgePages,
                                    plusButtonAttributes: normalized[cylTabBarControllerPlusButton] as? [String: Any])
        if let animationSpeed = normalized[cylTabBarControllerTabBarItemAnimationSpeed] as? NSNumber {
            tabBarItemAnimationSpeed = CGFloat(animationSpeed.doubleValue)
        }
        if let userInterfaceStyle = normalized[cylTabBarControllerUserInterfaceStyle] as? NSNumber {
            overrideUserInterfaceStyle = UIUserInterfaceStyle(rawValue: userInterfaceStyle.intValue) ?? .unspecified
        }
        if let tapAnimation = normalized[cylTabBarControllerTabButtonTapAnimation] as? NSNumber {
            cyl_tabButtonTapAnimationType = CYLTabButtonTapAnimationType(rawValue: tapAnimation.intValue) ?? .none
        }
        if let swipeToSwitchTab = normalized[cylTabBarControllerSwipeToSwitchTab] as? NSNumber {
            cyl_swipeToSwitchTabEnabled = swipeToSwitchTab.boolValue
        }
        if let space = normalized[cylTabBarControllerItemSpaceInScrollMode] as? NSNumber, !cylScrollSettings.itemSpaceSetInCode {
            cylApplyItemSpaceInScrollMode(CGFloat(space.doubleValue))
        }
        if let scrollMode = normalized[cylTabBarControllerScrollMode] as? NSNumber, !cylScrollSettings.modeSetInCode {
            cylApplyScrollMode(CYLTabBarScrollMode(rawValue: scrollMode.intValue) ?? .fixed)
        }
        if let loginRequired = normalized[cylTabBarControllerLoginRequiredTabBarItemIdentifiers] as? [String] {
            cyl_loginRequiredTabBarItemIdentifiers = loginRequired
        }
        if let unloads = normalized[cylTabBarControllerUnloadsUnselectedViewsOnMemoryWarning] as? NSNumber {
            unloadsUnselectedViewsOnMemoryWarning = unloads.boolValue
        }
        if let keepsLoaded = normalized[cylTabBarControllerKeepsLoadedTabBarItemIdentifiers] as? [String] {
            cyl_keepsLoadedTabBarItemIdentifiers = keepsLoaded
        }
        cylApplyConfigurationThemes(normalized)
    }

    /**
     * [EN] The style: on iOS 27, the default style becomes FlatDesign when the app asks for the compatibility design
     *      (`UIDesignRequiresCompatibility`); FlatDesign is the only style that needs it.
     * [CN] 样式：iOS 27 上，App 要求兼容设计（`UIDesignRequiresCompatibility`）时，默认样式变为扁平样式；只有扁平样式需要它。
     */
    func cylSetTabBarStyleType(_ requested: CYLTabBarStyleType) {
        var styleType = requested
        if #available(iOS 27.0, *), styleType == .default,
           (Bundle.main.object(forInfoDictionaryKey: "UIDesignRequiresCompatibility") as? NSNumber)?.boolValue == true {
            styleType = .flatDesign
        }
        noNeedUIDesignCompatibility = styleType != .flatDesign
        tabBarStyleType = styleType
    }

    // MARK: - Adding a tab (system styles)

    /**
     * [EN] Adds the tab of `viewController` in the system styles (classic, Liquid Glass): title, resting images, the per-tab image
     *      insets and offsets (which win over the controller's and are remembered on the item, #475, #95), the animation file, then the
     *      view controller as a child. The FlatDesign counterpart is `-addOneChildViewController:idx:WithTitle:…`.
     * [CN] 在系统样式（经典、液态玻璃）下添加 `viewController` 的 Tab：标题、静止图片、单个 Tab 的图片内边距与偏移（优先于控制器的设置，并记录在 item 上，#475、#95）、
     *      动画文件，最后把控制器作为子控制器添加。扁平样式的对应方法是 `-addOneChildViewController:idx:WithTitle:…`。
     */
    @objc(addOneChildViewController:WithTitle:normalImageInfo:selectedImageInfo:titlePositionAdjustment:imagePositionAdjustment:imageInsets:lottieURL:lottieSizeValue:)
    func cylAddOneChildViewController(_ viewController: UIViewController, withTitle title: String?, normalImageInfo: Any?, selectedImageInfo: Any?,
                                      titlePositionAdjustment: UIOffset, imagePositionAdjustment: UIOffset, imageInsets: UIEdgeInsets,
                                      lottieURL: URL?, lottieSizeValue: NSValue?) {
        guard tabBarStyleType != .flatDesign else {
            return
        }
        let contentTabBarItem = viewController.cylGetViewControllerInsteadOfNavigation().tabBarItem
        viewController.tabBarItem.title = title
        contentTabBarItem?.title = title
        let normalImage = normalImageInfo.flatMap { UIImage.cylImageNamed($0) }
        viewController.tabBarItem.image = Self.cylRestingTabBarItemImage(normalImage, for: viewController.tabBarItem, selected: false)
        let selectedImage = selectedImageInfo.flatMap { UIImage.cylImageNamed($0) }
        viewController.tabBarItem.selectedImage = Self.cylRestingTabBarItemImage(selectedImage, for: viewController.tabBarItem, selected: true)
        viewController.tabBarItem.imageInsets = imageInsets == .zero ? self.imageInsets : imageInsets
        cylRememberItemImageInsets(viewController.tabBarItem, imageInsets)
        let offset = titlePositionAdjustment == .zero ? self.titlePositionAdjustment : titlePositionAdjustment
        cylRememberItemTitlePositionAdjustment(viewController.tabBarItem, titlePositionAdjustment)
        cylApplyTitlePositionAdjustment(offset, to: viewController.tabBarItem)
        viewController.tabBarItem.cyl_imagePositionAdjustment = imagePositionAdjustment == .zero ? self.imagePositionAdjustment : imagePositionAdjustment
        if let lottieURL {
            tabBarItemAnimationURLs.add(lottieURL)
            viewController.tabBarItem.cyl_tabBarItemAnimationURL = lottieURL
            contentTabBarItem?.cyl_tabBarItemAnimationURL = lottieURL
            if let size = CYLConstants.cyl_tabBarItemAnimationSizeValue(lottieSizeValue, fromNormalImage: normalImage) {
                tabBarItemAnimationSizes.add(size)
                viewController.tabBarItem.cyl_tabBarItemAnimationSizeValue = size
                contentTabBarItem?.cyl_tabBarItemAnimationSizeValue = size
            }
        }
        if !cylSetsUpTabItemsOnly {
            addChild(viewController)
        }
    }
}

