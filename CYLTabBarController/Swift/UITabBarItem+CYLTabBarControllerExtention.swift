//
//  UITabBarItem+CYLTabBarControllerExtention.swift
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
internal import CYLDeallocBlockExecutor

/**
 * [EN] The tab button of an item, its animation file and size, its image position and its double tap and layout blocks.
 *      Translated from Objective-C (docs/Swift-Migration.md, branch swift-core); Objective-C callers get the declarations
 *      from `CYLSwiftInterface.h`; the Swift names are the ones Clang imported.
 * [CN] TabBarItem 的 Tab 按钮、动画文件与尺寸、图片位置以及双击与布局 block。已从 Objective-C 翻译（docs/Swift-Migration.md，
 *      swift-core 分支）；Objective-C 调用方从 `CYLSwiftInterface.h` 获得声明；Swift 名称与 Clang 原先导入的名称相同。
 */
extension UITabBarItem {

    private static var animationURLKey: UInt8 = 0
    private static var animationSizeValueKey: UInt8 = 0

    // MARK: - Animation file

    /**
     * [EN] The animation file of the item (Lottie, PAG, Rive or GIF).
     * [CN] TabBarItem 的动画文件（Lottie、PAG、Rive 或 GIF）。
     */
    @objc public var cyl_tabBarItemAnimationURL: URL? {
        @objc(cyl_tabBarItemAnimationURL) get {
            objc_getAssociatedObject(self, &UITabBarItem.animationURLKey) as? URL
        }
        @objc(cyl_setTabBarItemAnimationURL:) set {
            objc_setAssociatedObject(self, &UITabBarItem.animationURLKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }

    /**
     * [EN] The animation size of the item.
     * [CN] TabBarItem 的动画尺寸。
     */
    @objc public var cyl_tabBarItemAnimationSizeValue: NSValue? {
        @objc(cyl_tabBarItemAnimationSizeValue) get {
            objc_getAssociatedObject(self, &UITabBarItem.animationSizeValueKey) as? NSValue
        }
        @objc(cyl_setTabBarItemAnimationSizeValue:) set {
            objc_setAssociatedObject(self, &UITabBarItem.animationSizeValueKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }

    /**
     * [EN] Deprecated: `cyl_tabBarItemAnimationURL`.
     * [CN] 已废弃：请使用 `cyl_tabBarItemAnimationURL`。
     */
    @available(*, deprecated, message: "Use cyl_tabBarItemAnimationURL")
    @objc public var cyl_lottieURL: URL! {
        @objc(cyl_lottieURL) get { cyl_tabBarItemAnimationURL }
        @objc(cyl_setLottieURL:) set { cyl_tabBarItemAnimationURL = newValue }
    }

    /**
     * [EN] Deprecated: `cyl_tabBarItemAnimationSizeValue`.
     * [CN] 已废弃：请使用 `cyl_tabBarItemAnimationSizeValue`。
     */
    @available(*, deprecated, message: "Use cyl_tabBarItemAnimationSizeValue")
    @objc public var cyl_lottieSizeValue: NSValue! {
        @objc(cyl_lottieSizeValue) get { cyl_tabBarItemAnimationSizeValue }
        @objc(cyl_setLottieSizeValue:) set { cyl_tabBarItemAnimationSizeValue = newValue }
    }

    // MARK: - Image

    /**
     * [EN] An extra offset of the item's image.
     * [CN] TabBarItem 图片的额外偏移。
     */
    @objc public var cyl_imagePositionAdjustment: UIOffset {
        @objc(cyl_imagePositionAdjustment) get {
            (objc_getAssociatedObject(self, UITabBarItem.positionKey) as? NSValue)?.uiOffsetValue ?? .zero
        }
        @objc(cyl_setImagePositionAdjustment:) set {
            objc_setAssociatedObject(self, UITabBarItem.positionKey, NSValue(uiOffset: newValue), .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }

    /**
     * [EN] The image view of the item's tab button.
     * [CN] TabBarItem 的 Tab 按钮中的图片视图。
     */
    @objc(cyl_imageView)
    public func cylImageView() -> UIImageView? {
        cylView()?.cylTabImageView()
    }

    /**
     * [EN] Same as `cyl_imageView()`.
     * [CN] 与 `cyl_imageView()` 相同。
     */
    @objc(cyl_imageViewInTabBarButton)
    public func cylImageViewInTabBarButton() -> UIImageView? {
        cylView()?.cylTabImageView()
    }

    // MARK: - Tab buttons

    /**
     * [EN] With Liquid Glass, the item's button in the platter's selected layer; nil otherwise.
     * [CN] 液态玻璃下，TabBarItem 在 platter 选中层中的按钮；否则为 nil。
     */
    @objc public var cyl_selectedTabButton: UIControl? {
        guard CYLConstants.isLiquidGlassActive(), let view = cylView(),
              let index = view.superview?.subviews.firstIndex(of: view),
              let platterView = cylTabBarController?.tabBar.cyl_platterView, platterView.cylIsPlatterView(),
              let selectedContentView = platterView.subviews.first, selectedContentView.cylIsPlatterSelectedContentView(),
              index < selectedContentView.subviews.count else {
            return nil
        }
        return selectedContentView.subviews[index] as? UIControl
    }

    /**
     * [EN] The button the user sees: the selected layer's button with Liquid Glass, else the tab button.
     * [CN] 用户看到的按钮：液态玻璃下为选中层的按钮，否则为 Tab 按钮。
     */
    @objc public var cyl_visiableTabButton: UIControl! {
        CYLConstants.isLiquidGlassActive() ? cyl_selectedTabButton : cyl_tabButton
    }

    // MARK: - Blocks

    /**
     * [EN] Called when the item's tab is tapped twice.
     * [CN] TabBarItem 的 Tab 被双击时调用。
     */
    @objc public var cyl_doubleTapBlock: (@convention(block) (UITabBarItem, Int) -> Void)? {
        @objc(cyl_doubleTapBlock) get {
            objc_getAssociatedObject(self, UITabBarItem.doubleTapKey).map {
                unsafeBitCast($0 as AnyObject, to: (@convention(block) (UITabBarItem, Int) -> Void).self)
            }
        }
        @objc(cyl_setDoubleTapBlock:) set {
            objc_setAssociatedObject(self, UITabBarItem.doubleTapKey, newValue.map { unsafeBitCast($0, to: AnyObject.self) },
                                     .OBJC_ASSOCIATION_COPY_NONATOMIC)
        }
    }

    /**
     * [EN] A per-item tap action: a tap on the item's tab runs this block instead of selecting the tab, and the tab bar controller's
     *      delegate is not called (the item is a custom action tab, see `CYLCustomTabAction`). It wins over the controller's
     *      `cyl_customTabActionHandler` and the delegate for this item. nil (the default): the tab is selected as usual. The same name
     *      as `CYLTabBarItem.cyl_tapBlock` on Android.
     * [CN] 单个 item 的点击操作：点击该 item 的 Tab 时执行此 block，而不是选中该 Tab，也不会调用 TabBarController 的 delegate
     *      （该 item 是自定义点击操作的 Tab，见 `CYLCustomTabAction`）。对此 item 优先于控制器的 `cyl_customTabActionHandler` 与 delegate。
     *      nil（默认）：照常选中 Tab。与 Android 的 `CYLTabBarItem.cyl_tapBlock` 同名。
     */
    @objc public var cyl_tapBlock: (@convention(block) (UITabBarItem) -> Void)? {
        @objc(cyl_tapBlock) get {
            objc_getAssociatedObject(self, UITabBarItem.tapKey).map {
                unsafeBitCast($0 as AnyObject, to: (@convention(block) (UITabBarItem) -> Void).self)
            }
        }
        @objc(cyl_setTapBlock:) set {
            objc_setAssociatedObject(self, UITabBarItem.tapKey, newValue.map { unsafeBitCast($0, to: AnyObject.self) },
                                     .OBJC_ASSOCIATION_COPY_NONATOMIC)
        }
    }

    /**
     * [EN] Called after the item's tab button laid out its subviews.
     * [CN] TabBarItem 的 Tab 按钮布局子视图后调用。
     */
    @objc public var cyl_viewDidLayoutSubviewsBlock: (@convention(block) (UITabBarItem, UIView) -> Void)? {
        @objc(cyl_viewDidLayoutSubviewsBlock) get {
            objc_getAssociatedObject(self, UITabBarItem.layoutKey).map {
                unsafeBitCast($0 as AnyObject, to: (@convention(block) (UITabBarItem, UIView) -> Void).self)
            }
        }
        @objc(cyl_setViewDidLayoutSubviewsBlock:) set {
            objc_setAssociatedObject(self, UITabBarItem.layoutKey, newValue.map { unsafeBitCast($0, to: AnyObject.self) },
                                     .OBJC_ASSOCIATION_COPY_NONATOMIC)
            cylRegisterLayoutBlock()
            cyl_tabButton?.superview?.setNeedsLayout()
        }
    }

    private static let layoutCallbackKey = "cyl.core.itemLayoutBlock"

    /// [EN] The block runs through CYLDeallocBlockExecutor: a keyed `.end` block of `viewDidLayoutSubviews`, dispatched by the
    ///      tab bar after each layout (`cylRunItemLayoutBlocks`); it needs the item's tab button, as before. Replaced on a new
    ///      block, removed on nil.
    /// [CN] block 通过 CYLDeallocBlockExecutor 执行：`viewDidLayoutSubviews` 上带 key 的 `.end` block，由 TabBar 在每次布局后派发
    ///      （`cylRunItemLayoutBlocks`）；与之前一样需要 item 的 Tab 按钮。设置新 block 时替换，设置为 nil 时移除。
    private func cylRegisterLayoutBlock() {
        cylSetManualLifecycleDispatch(true, for: [.viewDidLayoutSubviews], timings: [.end])
        guard cyl_viewDidLayoutSubviewsBlock != nil else {
            _ = cylCancelLifecycleCallback(key: Self.layoutCallbackKey)
            return
        }
        cylAddLifecycleCallback(for: .viewDidLayoutSubviews, timing: .end, key: Self.layoutCallbackKey) { item, _, _ in
            if let block = item.cyl_viewDidLayoutSubviewsBlock, let view = item.cyl_tabButton {
                block(item, view)
            }
        }
    }

    // [EN] The selector keys the Objective-C version used. [CN] 与 Objective-C 版本相同的 selector key。
    private static let positionKey = CYLUtilsKeys.key("cyl_imagePositionAdjustment")
    private static let doubleTapKey = CYLUtilsKeys.key("cyl_doubleTapBlock")
    private static let tapKey = CYLUtilsKeys.key("cyl_tapBlock")
    private static let layoutKey = CYLUtilsKeys.key("cyl_viewDidLayoutSubviewsBlock")
}

/**
 * [EN] Applying one change to every item appearance of a tab bar appearance.
 * [CN] 将同一修改应用到 TabBar 外观的每种 item 外观。
 */
extension UITabBarAppearance {

    /**
     * [EN] Calls `block` with the stacked, inline and compact inline item appearances.
     * [CN] 依次以 stacked、inline 与 compact inline 三种 item 外观调用 `block`。
     */
    @objc(cyl_applyItemAppearanceWithBlock:)
    public func cylApplyItemAppearance(_ block: (UITabBarItemAppearance) -> Void) {
        block(stackedLayoutAppearance)
        block(inlineLayoutAppearance)
        block(compactInlineLayoutAppearance)
    }
}
